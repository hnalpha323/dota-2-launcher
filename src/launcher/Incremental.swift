// The incremental rebuild's decisions (docs/incremental-rebuild.md): the stamp in three parts, the installed list
// and its diff, the thresholds, the spread schedule over a delta, the failure memory, the quarantine search, the
// staleness signal and the single-instance lock. Nothing here knows where the game or the app's data is: every
// function takes its files and values as arguments, so `make test` compiles this file alone with src/tests/
// (no game, no network). Update.swift connects it to the app.
import CryptoKit
import Foundation

/// How the caches are built (spread schedule, replay settings such as compression). Changing it forces a full
/// rebuild (the stamp's `env` part). 1: the 2026-11-25 schedule (v 1..., b 1-9, f 1-3, m 2), LZ4 (3).
let rebuildLayoutVersion = 1

func sha16(data: Data) -> String { SHA256.hash(data: data).prefix(8).map { String(format: "%02x", $0) }.joined() }
func sha16(text: String) -> String { sha16(data: Data(text.utf8)) }

// MARK: - Stamp, version 2

/// `caches/stamp.txt`: one line, "v2 env: k=v ... set: k=v ... hint: k=v ...".
/// - env (a difference: full rebuild): macos, moltenvk, pathlen (bytes of the game executable's real path and of its
///   file name), layout, conventions (the engine table), invoker (the rules). conventions and invoker stay in env
///   (decision 3 of 2026-11-25; moving them to set needs its own delta test, docs/incremental-rebuild.md "V1 result").
/// - set (compared after the export and after the derivation): export (the manifest), quality, list (the installed list).
/// - hint (a difference: the update check is due, never a rebuild by itself): build, dirs (size and modification
///   time of the package directories and map packages), renderer (size and modification time of the two renderer
///   libraries).
/// A version 1 stamp (one line of k=v, before 2026-11-25) is read with `legacy` set; its fields are sorted into the
/// parts by name and the fields it lacks are absent.
struct Stamp: Equatable {
    typealias Fields = [(key: String, value: String)]
    var env: Fields = []
    var set: Fields = []
    var hint: Fields = []
    var legacy = false

    static let envKeys = ["macos", "moltenvk", "pathlen", "layout", "conventions", "invoker"]
    static let setKeys = ["export", "quality", "list"]
    static let hintKeys = ["build", "dirs", "renderer"]

    static func == (a: Stamp, b: Stamp) -> Bool { a.text == b.text && a.legacy == b.legacy }

    var text: String {
        func part(_ name: String, _ fields: Fields) -> String { ([name + ":"] + fields.map { "\($0.key)=\($0.value)" }).joined(separator: " ") }
        return ["v2", part("env", env), part("set", set), part("hint", hint)].joined(separator: " ")
    }

    static func parse(_ raw: String?) -> Stamp? {
        guard let line = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !line.isEmpty else { return nil }
        var stamp = Stamp()
        let tokens = line.split(separator: " ").map(String.init)
        if tokens.first == "v2" {
            var part = ""
            for token in tokens.dropFirst() {
                if token.hasSuffix(":") { part = String(token.dropLast()); continue }
                guard let eq = token.firstIndex(of: "=") else { return nil }
                let field = (key: String(token[..<eq]), value: String(token[token.index(after: eq)...]))
                switch part {
                case "env": stamp.env.append(field)
                case "set": stamp.set.append(field)
                case "hint": stamp.hint.append(field)
                default: return nil
                }
            }
            return stamp
        }
        // version 1
        stamp.legacy = true
        for token in tokens {
            guard let eq = token.firstIndex(of: "=") else { return nil }
            let field = (key: String(token[..<eq]), value: String(token[token.index(after: eq)...]))
            if envKeys.contains(field.key) { stamp.env.append(field) }
            else if setKeys.contains(field.key) { stamp.set.append(field) }
            else if hintKeys.contains(field.key) { stamp.hint.append(field) }
        }
        return stamp
    }

    func env(_ key: String) -> String? { env.first { $0.key == key }?.value }
    func set(_ key: String) -> String? { set.first { $0.key == key }?.value }
    func hint(_ key: String) -> String? { hint.first { $0.key == key }?.value }

    /// A copy with `key` of `part` set to `value` (added when missing).
    func with(_ part: WritableKeyPath<Stamp, Fields>, _ key: String, _ value: String) -> Stamp {
        var copy = self
        if let i = copy[keyPath: part].firstIndex(where: { $0.key == key }) { copy[keyPath: part][i].value = value }
        else { copy[keyPath: part].append((key, value)) }
        return copy
    }

    /// The fields that differ from `other`, as "env.macos 26B131 -> 26C5" (missing: "-"). Only fields both stamps
    /// can name: a legacy stamp has no pathlen, layout, list, dirs or renderer, and those are not compared.
    func changes(from other: Stamp) -> [String] {
        var out: [String] = []
        for (name, mine, theirs) in [("env", env, other.env), ("set", set, other.set), ("hint", hint, other.hint)] {
            var keys: [String] = []
            for f in theirs + mine where !keys.contains(f.key) { keys.append(f.key) }
            for key in keys {
                let a = theirs.first { $0.key == key }?.value, b = mine.first { $0.key == key }?.value
                if (other.legacy && a == nil) || (legacy && b == nil) { continue }
                if a != b { out.append("\(name).\(key) \(a ?? "-") -> \(b ?? "-")") }
            }
        }
        return out
    }

    /// Fields of `env` that differ from `current` (a legacy stamp: only the fields it has).
    func envChanges(_ current: Stamp) -> [String] {
        var stored = self; stored.set = []; stored.hint = []
        var now = current; now.set = []; now.hint = []
        return now.changes(from: stored)
    }
}

// MARK: - The installed list

/// What the installed caches were built from (`caches/installed-set.txt`): sorted "g <hash>" and "c <hash>" lines
/// after two header lines ("# dota-2-launcher installed set 1", "# k=v ...").
struct PipelineSet {
    var graphics: [UInt64] = []   // sorted, unique
    var compute: [UInt64] = []    // sorted, unique
    var header: [String: String] = [:]
    var count: Int { graphics.count + compute.count }

    /// The digest of the hashes alone (header lines left out), for the stamp's `list`.
    var digest: String {
        var data = Data(capacity: count * 9)
        for (tag, list) in [(UInt8(ascii: "g"), graphics), (UInt8(ascii: "c"), compute)] {
            for h in list { data.append(tag); withUnsafeBytes(of: h.bigEndian) { data.append(contentsOf: $0) } }
        }
        return sha16(data: data)
    }

    static func read(_ url: URL) -> PipelineSet? {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return nil }
        return parse(data)
    }

    static func parse(_ data: Data) -> PipelineSet? {
        var set = PipelineSet()
        var sawMagic = false
        var ok = true
        data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            let bytes = raw.bindMemory(to: UInt8.self)
            var start = 0
            let n = bytes.count
            while start < n && ok {
                var end = start
                while end < n && bytes[end] != 10 { end += 1 }
                let length = end - start
                if length > 0 {
                    let first = bytes[start]
                    if first == UInt8(ascii: "#") {
                        let line = String(decoding: UnsafeBufferPointer(rebasing: bytes[start..<end]), as: UTF8.self)
                        if line.hasPrefix("# dota-2-launcher installed set ") { sawMagic = true }
                        else {
                            for token in line.dropFirst().split(separator: " ") {
                                if let eq = token.firstIndex(of: "=") { set.header[String(token[..<eq])] = String(token[token.index(after: eq)...]) }
                            }
                        }
                    } else if length == 18 && (first == UInt8(ascii: "g") || first == UInt8(ascii: "c")) && bytes[start + 1] == 32 {
                        var h: UInt64 = 0
                        for i in (start + 2)..<end {
                            let c = bytes[i]
                            let v: UInt64
                            switch c {
                            case 48...57: v = UInt64(c - 48)
                            case 97...102: v = UInt64(c - 87)
                            case 65...70: v = UInt64(c - 55)
                            default: ok = false; v = 0
                            }
                            h = h << 4 | v
                        }
                        if first == UInt8(ascii: "g") { set.graphics.append(h) } else { set.compute.append(h) }
                    } else { ok = false }
                }
                start = end + 1
            }
        }
        guard ok, sawMagic else { return nil }
        set.graphics.sort(); set.compute.sort()
        set.graphics = uniqueSorted(set.graphics); set.compute = uniqueSorted(set.compute)
        return set
    }

    /// The file: the magic line, the header (sorted keys) and the hashes.
    func serialized() -> Data {
        var text = "# dota-2-launcher installed set 1\n# " + header.keys.sorted().map { "\($0)=\(header[$0]!)" }.joined(separator: " ") + "\n"
        text.reserveCapacity(text.utf8.count + count * 19)
        for h in graphics { text += "g " + hex16(h) + "\n" }
        for h in compute { text += "c " + hex16(h) + "\n" }
        return Data(text.utf8)
    }
}

func hex16(_ h: UInt64) -> String {
    let s = String(h, radix: 16)
    return String(repeating: "0", count: 16 - s.count) + s
}

func uniqueSorted(_ a: [UInt64]) -> [UInt64] {
    var out: [UInt64] = []
    out.reserveCapacity(a.count)
    for x in a where out.last != x { out.append(x) }
    return out
}

/// a minus b, both sorted and unique.
func sortedMinus(_ a: [UInt64], _ b: [UInt64]) -> [UInt64] {
    var out: [UInt64] = []
    var j = 0
    for x in a {
        while j < b.count && b[j] < x { j += 1 }
        if j < b.count && b[j] == x { continue }
        out.append(x)
    }
    return out
}

struct SetDiff: Equatable {
    var newGraphics: [UInt64] = []
    var newCompute: [UInt64] = []
    var goneGraphics: [UInt64] = []
    var goneCompute: [UInt64] = []
    var quarantinedLeftOut = 0
    var newCount: Int { newGraphics.count + newCompute.count }
    var goneCount: Int { goneGraphics.count + goneCompute.count }
}

/// What is in `current` and not in `installed` (minus the quarantined hashes), and what is gone.
func diffSets(installed: PipelineSet, current: PipelineSet, quarantined: Set<UInt64> = []) -> SetDiff {
    var d = SetDiff()
    let newG = sortedMinus(current.graphics, installed.graphics)
    d.newGraphics = newG.filter { !quarantined.contains($0) }
    d.quarantinedLeftOut = newG.count - d.newGraphics.count
    d.newCompute = sortedMinus(current.compute, installed.compute)
    d.goneGraphics = sortedMinus(installed.graphics, current.graphics)
    d.goneCompute = sortedMinus(installed.compute, current.compute)
    return d
}

// MARK: - Decisions

/// The starting thresholds (decision 4 of 2026-11-25; `updates.tsv` will show whether they are ever reached).
struct Thresholds {
    var newFraction = 0.20        // new pipelines over the new list: full rebuild above this
    var blobGrowth = 1.25         // the cache file after a delta against the full rebuild's size
    var blobLimit = 2_048_000_000 // bytes
    var addedSinceFull = 0.20     // pipelines added by deltas since the last full rebuild, over the list
    var deadModules = 0.10        // modules the set no longer uses, over the modules
    var staleFamilies = 3         // the staleness warning: new shader families without engine rows
    var staleMaterials = 20       // or their materials
    var staleMaterialFraction = 0.005 // or this share of all materials
    static let standard = Thresholds()
}

/// What the app would do; `--plan` prints `summary`.
enum UpdatePlan: Equatable {
    case nothing
    case stampOnly(String)
    case listOnly(String)
    case delta(Int, String)
    case full(String)

    var summary: String {
        switch self {
        case .nothing: return "nothing"
        case .stampOnly(let why): return "stamp only (\(why))"
        case .listOnly(let why): return "list only (\(why))"
        case .delta(let n, let why): return "delta of \(n) pipelines (\(why))"
        case .full(let why): return "full rebuild (\(why))"
        }
    }
}

/// After the derivation: what to do with `diff` against the installed list (`header` is its header).
/// `deltaEnabled` is the level 3 switch (passed test V1; off by default until a real Dota update is checked as test V5).
func decideAfterDiff(_ diff: SetDiff, newListCount: Int, header: [String: String], newModules: Int, deadModules: Int,
                     modules: Int, deltaEnabled: Bool, thresholds t: Thresholds = .standard) -> UpdatePlan {
    if diff.newCount == 0 {
        return .listOnly(diff.goneCount == 0 ? "the list is unchanged" : "\(diff.goneCount) pipelines gone, none new")
    }
    let fraction = Double(diff.newCount) / Double(max(newListCount, 1))
    if fraction > t.newFraction { return .full(String(format: "%d new pipelines, %.1f%% of the list (over %.0f%%)", diff.newCount, fraction * 100, t.newFraction * 100)) }
    let added = (Int(header["added_since_full"] ?? "0") ?? 0) + diff.newCount
    if Double(added) > t.addedSinceFull * Double(max(newListCount, 1)) { return .full("compaction: \(added) pipelines added since the last full rebuild") }
    if Double(deadModules) > t.deadModules * Double(max(modules, 1)) { return .full("compaction: \(deadModules) of \(modules) modules no longer used") }
    if !diff.newCompute.isEmpty { return .full("\(diff.newCompute.count) new compute pipelines (the delta replays graphics pipelines only)") }
    if !deltaEnabled { return .full("\(diff.newCount) new pipelines; the delta path is off until a real Dota update is checked (test V5)") }
    return .delta(diff.newCount, "\(diff.newCount) new of \(newListCount), \(newModules) new modules")
}

/// The compaction rule on the cache file after a delta replay.
func blobTooLarge(afterDelta bytes: Int, fullBytes: Int, thresholds t: Thresholds = .standard) -> Bool {
    bytes > t.blobLimit || (fullBytes > 0 && Double(bytes) > t.blobGrowth * Double(fullBytes))
}

/// macOS emptied Apple's Metal cache (or most of it): the game only ever adds to it, so a total under 90% of what
/// the last install left means the replay's entries are gone.
func metalCacheEmptied(current: Int, recorded: Int) -> Bool {
    recorded > 0 && Double(current) < 0.9 * Double(recorded)
}

// MARK: - Spread schedule

/// One row of groups.tsv: the hash, the places in the m, f, b, v groups and (since 2026-11-25) the group ids of the
/// four columns and the shader pair. Fixed-size fields, so 1.7 million rows need no allocation each.
struct GroupRow {
    var hash: UInt64
    var place: SIMD4<Int32>   // m f b v
    var gid: SIMD8<Int32>     // m f b v pair in 0...4; gid[7] is 1 when the row has them (an older file has not)
    var hasGroupIds: Bool { gid[7] == 1 }
    var pair: Int { Int(gid[4]) }
}

func parseGroups(_ text: String) -> [GroupRow] {
    var rows: [GroupRow] = []
    rows.reserveCapacity(text.utf8.count / 40)
    for line in text.split(separator: "\n") {
        let f = line.split(separator: "\t")
        guard f.count >= 5, let h = UInt64(f[0], radix: 16) else { continue }
        var row = GroupRow(hash: h, place: .zero, gid: SIMD8(repeating: -1))
        for c in 0..<4 { row.place[c] = Int32(f[c + 1]) ?? 0 }
        if f.count >= 10 { for c in 0..<5 { row.gid[c] = Int32(f[c + 5]) ?? -1 }; row.gid[7] = 1 }
        rows.append(row)
    }
    return rows
}

func readGroups(_ url: URL) -> [GroupRow]? {
    guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
    return parseGroups(text)
}

/// The places of `members` counted among themselves in each group (the delta's places): in each column the members
/// of one group in ascending hash order get 1, 2, ... (the order test V1 uses). Rows without group ids: nil.
func deltaPlaces(_ rows: [GroupRow], members: Set<UInt64>) -> [GroupRow]? {
    let picked = rows.filter { members.contains($0.hash) }
    guard picked.allSatisfy({ $0.hasGroupIds }) else { return nil }
    var out = picked.sorted { $0.hash < $1.hash }
    for col in 0..<4 {
        var next: [Int32: Int32] = [:]
        for i in out.indices { let g = out[i].gid[col]; let k = (next[g] ?? 0) + 1; next[g] = k; out[i].place[col] = k }
    }
    return out
}

/// The spread passes over `rows` (the full set, or a delta with its own places), in the app's order: v 1..., b 1...9,
/// f 1...3, m 2 (FINDINGS 2026-11-25, "Spread schedule"); a pass without members is left out. Within a pass the
/// hashes keep the order of `rows`.
func spreadSchedule(_ rows: [GroupRow]) -> [(name: String, hashes: [UInt64])] {
    // column index in `place`: m 0, f 1, b 2, v 3
    var members: [[Int32: [UInt64]]] = Array(repeating: [:], count: 4)
    for r in rows { for c in 0..<4 where r.place[c] > 0 { members[c][r.place[c], default: []].append(r.hash) } }
    func last(_ c: Int) -> Int { Int(members[c].keys.max() ?? 0) }
    var passes: [(name: String, hashes: [UInt64])] = []
    for (c, name, range) in [(3, "v", 1...max(1, last(3))), (2, "b", 1...9), (1, "f", 1...3), (0, "m", 2...2)] {
        for k in range { if let h = members[c][Int32(k)], !h.isEmpty { passes.append(("\(name)\(k)", h)) } }
    }
    return passes
}

/// The early stop of the v series (FINDINGS 2026-11-27, "The first tier's spread passes"): a pass that adds no entry to
/// Apple's cache leaves it as it was, so leaving it out changes nothing for the passes after it. After `emptyRun` v
/// passes in a row that added nothing, the remaining v passes are skipped; the b, f and m passes always run.
/// Offline on build 6997 the first tier's schedule went from 189 passes (434 s) to 40 (168 s) with the same 17,851
/// Metal entries; the app's `--tier-run` with it: 183 s, the same function entries. Used for the first tier's passes
/// only (tierBuild); the rest, the full set and the delta run every pass (not checked with it).
struct SpreadCutoff {
    static let emptyRun = 8
    private(set) var emptyInARow = 0
    private(set) var stopped = false
    private(set) var skipped = 0

    static func isV(_ name: String) -> Bool { name.hasPrefix("v") }

    /// Whether the pass is left out (and counts it).
    mutating func skips(_ name: String) -> Bool {
        guard stopped && Self.isV(name) else { return false }
        skipped += 1
        return true
    }

    /// After a pass: whether it added to Apple's cache (nil: not known, counts as added).
    mutating func record(_ name: String, added: Bool?) {
        guard Self.isV(name), !stopped else { return }
        emptyInARow = added == false ? emptyInARow + 1 : 0
        if emptyInARow >= Self.emptyRun { stopped = true }
    }
}

// MARK: - Command-line flags for tests

/// The flags that point a run at other folders, and the `--preview` sample states. They are the only switches: the app
/// and its helpers read no environment variable as one. docs/MAINTAINING.md, "Testing without the game".
struct LaunchFlags: Equatable {
    static let folderNames = ["--data", "--game-dir", "--steam-dir", "--metal-cache"]
    /// With a value each, but --preview-option.
    static let previewNames = ["--preview-open", "--preview-work", "--preview-idle", "--preview-firststart", "--preview-option",
                               "--preview-notify", "--preview-help", "--preview-warn", "--preview-screen-height"]
    /// The commands: what follows one is its arguments (and may still hold flags).
    static let commands = ["--info", "--rebuild", "--prepare", "--derive", "--repair", "--merge-after-game", "--undo-merge", "--clean", "--update", "--fingerprint",
                           "--plan", "--diff", "--delta-run", "--tier-run", "--system", "--system-json", "--help"]

    var folders: [String: String] = [:]
    var preview: [String: String] = [:]
    var rest: [String] = []   // the other arguments, in order
    var error: String?

    subscript(_ name: String) -> String? { folders[name] ?? preview[name] }
    var any: Bool { !folders.isEmpty || !preview.isEmpty }

    /// Takes the flags out of `arguments`. Without a command, the first argument that is not a flag begins the game's
    /// command (Steam's %command%), which is left whole.
    static func parse(_ arguments: [String]) -> LaunchFlags {
        var flags = LaunchFlags()
        var i = 0, command = false
        while i < arguments.count {
            let a = arguments[i]
            if folderNames.contains(a) || previewNames.contains(a) {
                if a == "--preview-option" { flags.preview[a] = "1"; i += 1; continue }
                guard i + 1 < arguments.count, !arguments[i + 1].isEmpty, !arguments[i + 1].hasPrefix("--") else {
                    flags.error = "\(a) needs a value"; return flags
                }
                if folderNames.contains(a) { flags.folders[a] = arguments[i + 1] } else { flags.preview[a] = arguments[i + 1] }
                i += 2
                continue
            }
            if !a.hasPrefix("--") && !command { flags.rest += arguments[i...]; break }
            if commands.contains(a) { command = true }
            flags.rest.append(a)
            i += 1
        }
        if !flags.preview.isEmpty && !flags.rest.contains("--preview") { flags.error = "\(flags.preview.keys.sorted()[0]) needs --preview" }
        return flags
    }

    /// Why the shader caches must not be removed: some folders are redirected and some are not, so a real one would be
    /// touched. nil with none or all four.
    var partialFolders: String? {
        let missing = LaunchFlags.folderNames.filter { folders[$0] == nil }
        guard !folders.isEmpty && !missing.isEmpty else { return nil }
        return "removing the shader caches with a folder flag needs all of \(LaunchFlags.folderNames.joined(separator: ", ")) " +
            "(missing: \(missing.joined(separator: ", ")))"
    }
}

// MARK: - Failure memory

/// The failure when the shader-code extraction could not read some shader files (VcsExport exit 3): derive would
/// stop at the first missing module, so the rebuild stops here and says why. (The export step's exit 3 is accepted:
/// there a smaller set is derived.)
let shaderCodeUnreadable = "extracting the shader code failed: some shader files of the game could not be read (exit 3)"

/// Free disk space a rebuild needs for its work folder (caches/resume), below which a failed write is put down to the
/// disk. Level 0: about 2 GB (the database 1.6 GB, groups.tsv and the cache file; FINDINGS 2026-11-25). Level 1:
/// 8 GB, an estimate, not measured: about 4.1 times the pipelines of level 0 (7.22 M against 1.74 M).
func rebuildDiskNeed(quality: Int) -> Int { quality > 0 ? 8_000_000_000 : 2_000_000_000 }

private let diskNearlyFull = "the disk is nearly full"

/// `failure` of a step that writes files (the shader-code extraction, the database), with a note when the free space
/// is below what the rebuild needs: that makes it transient (failureKind). `freeBytes`: nil when unknown.
func writeFailureText(_ failure: String, freeBytes: Int?, quality: Int) -> String {
    let need = rebuildDiskNeed(quality: quality)
    guard let free = freeBytes, free < need else { return failure }
    return "\(failure): \(diskNearlyFull) (\(byteText(free)) free, a rebuild needs about \(byteText(need)))"
}

/// Failed shader libraries, a failed derivation, unreadable shader files and a failed database write repeat with the
/// same inputs; everything else may not, and neither does any of these when the disk was nearly full.
func failureKind(_ failure: String) -> FailureMemory.Kind {
    if failure.contains(diskNearlyFull) { return .transient }
    return ["shader libraries failed", "deriving the pipelines failed", shaderCodeUnreadable, "writing the database failed"]
        .contains(where: failure.contains) ? .deterministic : .transient
}

/// `caches/failures.txt`: "<key> <kind> <count> <first> <last> <next> <note>", one line per key. Times are UTC
/// (ISO 8601); `next` is "never" for a deterministic failure. Safe to delete (everything is tried again).
struct FailureMemory {
    enum Kind: String { case deterministic, transient }
    struct Entry: Equatable {
        var key: String
        var kind: Kind
        var count: Int
        var first: Date
        var last: Date
        var next: Date?   // nil: not automatically while the key holds
        var note: String
    }
    var entries: [Entry] = []

    static let day: TimeInterval = 86_400

    static func iso(_ d: Date) -> String {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime]; f.timeZone = TimeZone(identifier: "UTC")
        return f.string(from: d)
    }
    static func date(_ s: String) -> Date? {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime]
        return f.date(from: s)
    }

    static func read(_ url: URL) -> FailureMemory {
        var m = FailureMemory()
        let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        for line in text.split(whereSeparator: \.isNewline) {
            let f = line.split(separator: " ", maxSplits: 6, omittingEmptySubsequences: true).map(String.init)
            guard f.count >= 6, let kind = Kind(rawValue: f[1]), let count = Int(f[2]), let first = date(f[3]), let last = date(f[4]) else { continue }
            m.entries.append(Entry(key: f[0], kind: kind, count: count, first: first, last: last, next: f[5] == "never" ? nil : date(f[5]),
                                   note: f.count > 6 ? f[6] : ""))
        }
        return m
    }

    func write(_ url: URL) throws {
        let text = entries.map { e in
            [e.key, e.kind.rawValue, String(e.count), FailureMemory.iso(e.first), FailureMemory.iso(e.last),
             e.next.map(FailureMemory.iso) ?? "never", e.note.replacingOccurrences(of: "\n", with: " ")].joined(separator: " ")
        }.joined(separator: "\n")
        if entries.isEmpty { try? FileManager.default.removeItem(at: url); return }
        try (text + "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    func entry(_ key: String) -> Entry? { entries.first { $0.key == key } }

    /// Whether automatic work for `key` may start at `now` (a "Try again" ignores this once).
    func allowsAutomaticTry(_ key: String, now: Date) -> Bool {
        guard let e = entry(key) else { return true }
        guard let next = e.next else { return false }
        return now >= next
    }

    /// Records a failure: deterministic ones are not tried again automatically while the key holds; other ones
    /// once more at the next launch, then not before 1 day, then not before 7 days.
    mutating func record(_ key: String, kind: Kind, note: String, now: Date) {
        var e = entry(key) ?? Entry(key: key, kind: kind, count: 0, first: now, last: now, next: now, note: note)
        e.count += 1
        e.kind = kind == .deterministic ? .deterministic : e.kind
        e.last = now
        e.note = note
        switch e.kind {
        case .deterministic: e.next = nil
        case .transient: e.next = e.count <= 1 ? now : now.addingTimeInterval(e.count == 2 ? FailureMemory.day : 7 * FailureMemory.day)
        }
        entries.removeAll { $0.key == key }
        entries.append(e)
    }

    mutating func clear(_ key: String) { entries.removeAll { $0.key == key } }
}

// MARK: - Quarantine

/// Finds the shader pairs whose pipelines make a replay fail: `isClean(pairs)` replays the new pipelines of those
/// pairs into a fresh copy of the base and says whether no library failed. Halves the suspects each round, at most
/// `rounds` rounds; a group whose halves are both clean but which failed whole is kept whole (the failure needs both
/// halves). Returns the pairs to quarantine (empty when `all` is clean). `knownFailing`: the caller's replay of `all`
/// just failed, so the first probe (a replay of everything again) is skipped.
func findFailingPairs(_ all: [Int], rounds: Int = 6, knownFailing: Bool = false, isClean: ([Int]) -> Bool) -> [Int] {
    if all.isEmpty || (!knownFailing && isClean(all)) { return [] }
    var suspects = [all]
    for _ in 0..<rounds {
        var next: [[Int]] = []
        var split = false
        for group in suspects {
            guard group.count > 1 else { next.append(group); continue }
            split = true
            let halves = [Array(group[..<(group.count / 2)]), Array(group[(group.count / 2)...])]
            let failing = halves.filter { !isClean($0) }
            next += failing.isEmpty ? [group] : failing
        }
        suspects = next
        if !split { break }
    }
    return suspects.flatMap { $0 }.sorted()
}

/// `caches/quarantine.txt`: "<pipeline hash> <vertex sha256> <pixel sha256> <key> <date>". Only lines of `key` count.
func readQuarantine(_ url: URL, key: String) -> Set<UInt64> {
    let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    var out = Set<UInt64>()
    for line in text.split(whereSeparator: \.isNewline) {
        let f = line.split(separator: " ")
        if f.count >= 4, f[3] == key, let h = UInt64(f[0], radix: 16) { out.insert(h) }
    }
    return out
}

// MARK: - Staleness signal

/// The engine table's baseline (`src/invoker-engine-known.txt`): the build it was learned on, the SHA-256 of the
/// renderer libraries of that build, and the shader families that had materials but no rows then.
struct EngineBaseline {
    var learnedBuild = "?"
    var renderer: [String: String] = [:] // library file name -> sha256
    var known: Set<String> = []

    static func parse(_ text: String) -> EngineBaseline {
        var b = EngineBaseline()
        for line in text.split(whereSeparator: \.isNewline) {
            let f = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
            if f.count >= 3, f[0] == "#", f[1].hasPrefix("learned"), let eq = f[2].firstIndex(of: "=") { b.learnedBuild = String(f[2][f[2].index(after: eq)...]) }
            else if f.count >= 3, f[0] == "renderer" { b.renderer[f[1]] = f[2] }
            else if f.count >= 2, f[0] == "known" { b.known.insert(f[1]) }
        }
        return b
    }
}

/// The derivation's families without engine rows (`fozsynth derive --families`): "family <tab> materials" lines and a
/// "# ...; materials <n>" header with the count of all materials.
struct FamilyReport {
    var missing: [String: Int] = [:]
    var materials = 0
    static func parse(_ text: String) -> FamilyReport {
        var r = FamilyReport()
        for line in text.split(whereSeparator: \.isNewline) {
            if line.hasPrefix("#") { if let n = line.split(separator: " ").last.flatMap({ Int($0) }) { r.materials = n }; continue }
            let f = line.split(separator: "\t")
            if f.count == 2, let n = Int(f[1]) { r.missing[String(f[0])] = n }
        }
        return r
    }
}

struct Staleness: Equatable {
    var newFamilies: [String] = []
    var newMaterials = 0
    var materials = 0
    var rendererChanged = false
    /// Past the thresholds: the window warns.
    func warns(_ t: Thresholds = .standard) -> Bool {
        newFamilies.count >= t.staleFamilies || newMaterials >= t.staleMaterials ||
            (materials > 0 && Double(newMaterials) >= t.staleMaterialFraction * Double(materials))
    }
}

func staleness(_ report: FamilyReport, baseline: EngineBaseline, renderer: [String: String]) -> Staleness {
    var s = Staleness()
    let new = report.missing.filter { !baseline.known.contains($0.key) }
    s.newFamilies = new.keys.sorted()
    s.newMaterials = new.values.reduce(0, +)
    s.materials = report.materials
    s.rendererChanged = !baseline.renderer.isEmpty && baseline.renderer.contains { renderer[$0.key] != $0.value }
    return s
}

// MARK: - Single instance

/// Only one rebuild or update check at a time across every copy of the app (the window, a launch-option start,
/// `--rebuild`): an exclusive flock(2) on `caches/rebuild.lock`. The kernel drops the lock when the process ends,
/// however it ends, so a crash leaves no stale lock; the pid in the file is only for the message. The descriptor
/// is close-on-exec, so the game started by execv (launch option) does not inherit it.
final class RebuildLock {
    private var fd: Int32
    private init(fd: Int32) { self.fd = fd }

    /// The lock, or nil and the pid of the process holding it (0 if unknown); `openFailure` when the lock file itself
    /// could not be opened (no other copy is known to hold it then).
    static func acquire(_ url: URL) -> (lock: RebuildLock?, holder: Int32, openFailure: String?) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let fd = open(url.path, O_RDWR | O_CREAT | O_CLOEXEC, 0o644)
        guard fd >= 0 else { return (nil, 0, String(cString: strerror(errno))) }
        if flock(fd, LOCK_EX | LOCK_NB) != 0 {
            var buf = [UInt8](repeating: 0, count: 32)
            let n = pread(fd, &buf, 31, 0)
            close(fd)
            let pid = n > 0 ? Int32(String(decoding: buf[0..<n], as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0 : 0
            return (nil, pid, nil)
        }
        let text = Array("\(getpid())\n".utf8)
        _ = ftruncate(fd, 0)
        _ = pwrite(fd, text, text.count, 0)
        return (RebuildLock(fd: fd), 0, nil)
    }

    func release() {
        guard fd >= 0 else { return }
        _ = ftruncate(fd, 0)
        flock(fd, LOCK_UN)
        close(fd)
        fd = -1
    }
    deinit { release() }
}

// MARK: - Evidence over time

/// One line of `caches/updates.tsv` (decision 5: builds, counts, seconds and bytes only; no paths).
struct UpdateRecord {
    static let columns = ["date", "from", "to", "level", "entries_changed", "shader_files_changed", "pipelines_new",
                          "pipelines_gone", "compute_new", "modules_new", "modules_gone", "passes", "seconds", "blob_before", "blob_after"]
    var date = Date(), from = "?", to = "?", level = "1"
    var entriesChanged = "-"   // per kind, "S0,M3,P0,G1,H0"
    var shaderFiles = 0, pipelinesNew = 0, pipelinesGone = 0, computeNew = 0, modulesNew = 0, modulesGone = 0, passes = 0
    var seconds = 0, blobBefore = 0, blobAfter = 0

    var line: String {
        [FailureMemory.iso(date), from, to, level, entriesChanged, String(shaderFiles), String(pipelinesNew), String(pipelinesGone),
         String(computeNew), String(modulesNew), String(modulesGone), String(passes), String(seconds), String(blobBefore), String(blobAfter)].joined(separator: "\t")
    }

    func append(to url: URL) {
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) { try? (UpdateRecord.columns.joined(separator: "\t") + "\n").write(to: url, atomically: true, encoding: .utf8) }
        guard let h = try? FileHandle(forWritingTo: url) else { return }
        defer { try? h.close() }
        _ = try? h.seekToEnd()
        try? h.write(contentsOf: Data((line + "\n").utf8))
    }
}

/// The entries of two export manifests ("kind <tab> key <tab> version") that are new or changed, per kind.
func manifestChanges(old: String, new: String) -> [Character: Int] {
    var before: [Substring: Substring] = [:]
    for line in old.split(separator: "\n") {
        guard let t = line.lastIndex(of: "\t") else { continue }
        before[line[..<t]] = line[line.index(after: t)...]
    }
    var out: [Character: Int] = [:]
    for line in new.split(separator: "\n") {
        guard let t = line.lastIndex(of: "\t"), let kind = line.first else { continue }
        if before[line[..<t]] != line[line.index(after: t)...] { out[kind, default: 0] += 1 }
    }
    return out
}

// MARK: - Shader quality levels

/// The game draws with the shader variants of one quality level, stored in video.txt as `setting.shaderquality`: 0
/// with the defaults, 1 as soon as shadows, SSAO, deferred lights / specular or high-quality water is on (FINDINGS
/// 2026-11-25). The caches hold one level (one set per level: a set for both would double the blob and the start time
/// for every level-0 player); the stamp's `set.quality` names it. When video.txt names another level (the player
/// changed settings), the caches built for the other level are kept aside in `caches/quality<n>/` and put back in
/// seconds when the player returns to that level and nothing else changed meanwhile (docs/shader-cache.md, "Shader
/// quality levels"); otherwise a full rebuild for the new level is due.

/// The level an export manifest was made at: a material's version ends in ":q<n>" above 0 (VcsExport.cs,
/// VCS_QUALITY). nil for a manifest without materials (an empty or unreadable one).
func exportQuality(manifest: String) -> Int? {
    for line in manifest.split(separator: "\n") where line.hasPrefix("M\t") {
        guard let t = line.lastIndex(of: "\t") else { continue }
        let version = line[line.index(after: t)...]
        if version.hasSuffix(":failed") { continue }
        if let colon = version.lastIndex(of: ":"), version[version.index(after: colon)...].hasPrefix("q"),
           let n = Int(version[version.index(colon, offsetBy: 2)...]) { return n }
        return 0
    }
    return nil
}

/// The engine table as one level reads it, for the stamp's `conventions`: lines with "q<N>:" in front apply only at
/// quality N or higher (fozsynth derive skips them below), so they are left out of the digest below N, line end
/// included. A table without such lines gives the digest of the whole file; so does the level-0 view of a table whose
/// "q1:" lines were appended to it (the quality-0 stamps of before stay valid).
func engineTableDigest(_ text: String, quality: Int) -> String {
    func level(_ line: Substring) -> Int? {
        guard line.first == "q", let colon = line.firstIndex(of: ":") else { return nil }
        return Int(line[line.index(after: line.startIndex)..<colon])
    }
    let kept = text.split(separator: "\n", omittingEmptySubsequences: false).filter { level($0).map { $0 <= quality } ?? true }
    return sha16(text: kept.joined(separator: "\n"))
}

/// What a different level in video.txt means for the installed caches.
enum LevelPlan: Equatable {
    case same                     // the caches are for the level video.txt names (or the stamp names none)
    case putBack(Int)             // the level's earlier caches are kept and still valid: put them back
    case rebuild(from: Int, to: Int)

    var isPutBack: Bool { if case .putBack = self { return true }; return false }

    var summary: String {
        switch self {
        case .same: return "same shader quality"
        case .putBack(let q): return "put back the caches built earlier for shader quality \(q)"
        case .rebuild(let from, let to): return "full rebuild for shader quality \(to) (the caches are for \(from))"
        }
    }
}

/// `stored`: the installed caches' stamp; `now`: the stamp of now (its quality from video.txt); `parked`: the stamp of
/// the caches kept for `now`'s level, if any; `parkedIntact`: their cache file has the hash recorded with them;
/// `metalNow` / `parkedMetal`: Apple's library cache now and when they were installed; `parkedHasMetalCache`: a copy of
/// Apple's Metal cache folder is kept with them (it is put back too, so the live folder's size does not matter). Kept
/// caches are put back only when nothing they depend on changed since (env, and the game files by the hint part:
/// build, package directories and renderer) and, without a kept Metal folder, Apple's cache was not emptied since.
func levelPlan(stored: Stamp, now: Stamp, parked: Stamp?, parkedIntact: Bool, metalNow: Int, parkedMetal: Int,
               parkedHasMetalCache: Bool = false) -> LevelPlan {
    guard let want = now.set("quality").flatMap({ Int($0) }), let have = stored.set("quality").flatMap({ Int($0) }), want != have else { return .same }
    if let p = parked, !p.legacy, p.set("quality") == String(want), p.envChanges(now).isEmpty,
       Stamp.hintKeys.allSatisfy({ p.hint($0) != nil && p.hint($0) == now.hint($0) }),
       let list = p.set("list"), list != "-", parkedIntact,
       parkedHasMetalCache || !metalCacheEmptied(current: metalNow, recorded: parkedMetal) {
        return .putBack(want)
    }
    return .rebuild(from: have, to: want)
}

/// After a successful run: whether the caches kept for another level stay. `kept`: their stamp; `installed`: the stamp
/// of the caches now installed; `keptLevelNow`: the stamp of now at the kept level (`conventions`, the table digest, and
/// `invoker`, the rules version, are per level, so the kept level is compared with its own level, never with the
/// installed one). Kept when it is another level than the installed one, nothing in env changed for that level, and
/// the game files (hint) are those of the installed caches.
func keepParkedLevel(kept: Stamp?, installed: Stamp, keptLevelNow: Stamp) -> Bool {
    guard let p = kept else { return false }
    return p.set("quality") != installed.set("quality") && p.envChanges(keptLevelNow).isEmpty
        && Stamp.hintKeys.allSatisfy { p.hint($0) == installed.hint($0) }
}

// MARK: - Apple's Metal cache kept with a level

// Building one level on top of the other makes Apple's Metal cache drop entries of the first (measured 2026-11-26:
// 10,980 of 69,851 level-0 function entries), and priming brings none back. So each kept level also keeps a copy (an
// APFS clone) of Apple's Metal cache folder (caches/quality<n>/metal), put back with it. The copy must be taken before
// the rebuild for the other level writes into the folder: the rebuild clones it into caches/quality-metal (with the
// installed stamp next to it) before its first replay, and the install moves it in when the level is kept.

/// What a rebuild does with the staged copy before its first replay. `installed`: the installed caches' stamp;
/// `target`: the stamp being built; `staged`: the stamp kept with the staged copy (nil: none, or no stamp);
/// `replayStarted`: the kept steps show that a replay of this rebuild already ran (then the live folder holds the new
/// level's entries and is not copied). A copy is kept only while it belongs to the caches that are installed.
struct MetalStagingPlan: Equatable { var discard: Bool; var stage: Bool }
func metalStagingPlan(installed: Stamp?, target: Stamp, staged: Stamp?, stagedExists: Bool, replayStarted: Bool) -> MetalStagingPlan {
    let otherLevel = installed.map { !$0.legacy && $0.set("quality") != nil && $0.set("quality") != target.set("quality") } ?? false
    let valid = stagedMetalValid(staged: staged, installed: installed)
    if !otherLevel { return MetalStagingPlan(discard: stagedExists, stage: false) }
    if valid { return MetalStagingPlan(discard: false, stage: false) }
    return MetalStagingPlan(discard: stagedExists, stage: !replayStarted)
}

/// The staged copy belongs to the installed caches (same stamp, so the same level and nothing installed since).
func stagedMetalValid(staged: Stamp?, installed: Stamp?) -> Bool { staged != nil && staged == installed }

/// The steps of RebuildSteps after which a rebuild has written into Apple's cache ("metal-staged" is recorded just
/// before the first replay, whether or not the copy was taken).
let metalWritingSteps = ["metal-staged", "invoker", "spreads", "tier-replay", "tier-spreads", "tier-installed", "rest-replay", "rest-spreads"]

/// Copies the folder `from` to `to` through "<to>.partial", so that `to` exists only complete. FileManager's copy
/// clones on APFS (the blocks are shared until one side changes) and copies elsewhere.
func cloneFolder(_ from: URL, to: URL) -> Bool {
    let fm = FileManager.default
    let partial = to.deletingLastPathComponent().appendingPathComponent(to.lastPathComponent + ".partial")
    try? fm.removeItem(at: partial)
    do {
        try fm.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fm.copyItem(at: from, to: partial)
        try? fm.removeItem(at: to)
        try fm.moveItem(at: partial, to: to)
        return true
    } catch {
        try? fm.removeItem(at: partial)
        return false
    }
}

/// Replaces the folder `live` with `kept`: `live` (if there) is moved to `aside` first and left there for the caller,
/// then `kept` is moved in; if that fails, `live` is moved back and the error thrown.
func swapFolder(live: URL, kept: URL, aside: URL) throws {
    let fm = FileManager.default
    try? fm.removeItem(at: aside)
    let hadLive = fm.fileExists(atPath: live.path)
    if hadLive { try fm.moveItem(at: live, to: aside) }
    do {
        try fm.createDirectory(at: live.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fm.moveItem(at: kept, to: live)
    } catch {
        if hadLive { try? fm.moveItem(at: aside, to: live) }
        throw error
    }
}

/// The put-back's step for Apple's Metal cache, on folders only. `live`: Apple's folder for Dota; `kept`: the copy kept
/// with the level being put back (absent for a level kept by an older version); `leftTo`: where the copy of the level
/// being left goes (nil: that level was not kept); `staged`: a copy of the level being left that a stopped rebuild took
/// before its first replay (preferred: the live folder may hold that rebuild's entries); `aside`: a scratch folder.
/// Returns what happened, for the log.
func putBackMetalFolders(live: URL, kept: URL, leftTo: URL?, staged: URL?, aside: URL) -> [String] {
    let fm = FileManager.default
    var notes: [String] = []
    var leftSource = staged
    var swapped = false // the live folder is the put-back level's now (the left level's, if it had one, is in `aside`)
    if fm.fileExists(atPath: kept.path) {
        do {
            try swapFolder(live: live, kept: kept, aside: aside)
            swapped = true
            notes.append("put back Apple's Metal cache kept with the level")
            if leftSource == nil && fm.fileExists(atPath: aside.path) { leftSource = aside }
        } catch {
            notes.append("could not put back Apple's Metal cache (\(error.localizedDescription)); the prime compiles what it misses")
        }
    } else {
        notes.append("the kept level has no copy of Apple's Metal cache (kept by an older version); Apple's entries may be incomplete")
    }
    if let to = leftTo {
        try? fm.removeItem(at: to)
        try? fm.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        let done: Bool?
        if let source = leftSource { done = (try? fm.moveItem(at: source, to: to)) != nil }
        else if !swapped && fm.fileExists(atPath: live.path) { done = cloneFolder(live, to: to) } // nothing swapped: the live folder is still the left level's
        else { done = nil } // Apple's folder was missing before the put-back: the level left had none
        notes.append(done == nil ? "Apple's Metal cache folder was missing; the level left is kept without it"
                     : done! ? "kept Apple's Metal cache of the level left" : "could not keep Apple's Metal cache of the level left")
    }
    try? fm.removeItem(at: aside)
    return notes
}

/// Bytes of the files under `folder` (their logical size: clones count in full).
func folderBytes(_ folder: URL) -> Int {
    guard let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey]) else { return 0 }
    var total = 0
    for case let file as URL in files {
        let v = try? file.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        if v?.isRegularFile == true { total += v?.fileSize ?? 0 }
    }
    return total
}

/// How a rebuild builds the set: the first tier only (the default since 2026-11-26: in the game it was as good as the full
/// set at first sight at both levels, FINDINGS 2026-11-26; the rest only through the window's "Build the full set"), or
/// the whole set in one step (no usable tier table).
enum RebuildMode: Equatable { case firstTier, oneStep }

/// The rebuild's name for --info and the log, by how it builds the set (lengths from the step weights, `stepWeight`).
func rebuildWayText(mode: RebuildMode) -> String {
    let way = "the pipelines derived from the game files (Invoker), "
    let kind = RebuildPlanKind(mode)
    let lengths = "\(aboutDuration(RebuildPlan(kind: kind, quality: 0).total)), \(aboutDuration(RebuildPlan(kind: kind, quality: 1).total)) at shader quality 1 on the upstream M4 Pro"
    switch mode {
    case .firstTier:
        return way + "the first tier (\(lengths); the full set when asked for)"
    case .oneStep:
        return way + "the whole set in one step (no tier table; \(lengths))"
    }
}

// MARK: - The work's steps and its overall progress in percent (the window and the Dock)

/// A step of the work as the window counts it. A rebuild: the export of the game files, the derivation of the pipeline
/// list, the replay, the spread passes and the install (the first tier's, or in a one-step rebuild the whole set's); the
/// rest of a first tier (Update.swift, deltaBuild) has its own replay, passes and install. The update check
/// (Update.swift, runUpdateCheck): the export and the derivation of the list alone (`checkDerive`, always run again);
/// its level-3 delta then derives the database (`derive`), replays the new pipelines, runs their passes and installs
/// (`install`). A put-back of a kept level or of the kept cache file: its file steps and the first-start check
/// (`putBack`), after the export at that level for a kept level.
enum RebuildStep: String, CaseIterable {
    case export, derive, replay, spreads, install
    case restReplay = "rest-replay", restSpreads = "rest-spreads", restInstall = "rest-install"
    case checkDerive = "check-derive", deltaReplay = "delta-replay", deltaSpreads = "delta-spreads"
    case putBack = "putback"

    /// A step that compiles (a replay or spread passes): it reports counts (`RebuildTracker.measured`).
    var compiles: Bool { [.replay, .spreads, .restReplay, .restSpreads, .deltaReplay, .deltaSpreads].contains(self) }
    /// Spread passes: an earlier run's finished passes are kept, and the step goes on after them.
    var isPasses: Bool { self == .spreads || self == .restSpreads || self == .deltaSpreads }
    /// A step without counts of its own: it moves by time (elapsed / weight, at most 0.9 until it ends).
    var timed: Bool { [.export, .derive, .checkDerive, .putBack].contains(self) }
    /// One of the rest's steps (on top of an installed first tier).
    var isRest: Bool { self == .restReplay || self == .restSpreads || self == .restInstall }
}

/// What the work that runs covers. A rebuild: the first tier (the default), the first tier and then the rest
/// (a wanted rest), the rest alone on top of an installed first tier ("Build the full set", or a resumed rest), or
/// the whole set in one step. The update check after a Dota update (levels 1 and 2), and with level 3 on
/// (`deltaEnabled`, Update.swift) the update check with its delta. A put-back of the caches kept for a shader quality level, or
/// of the cache file the last rebuild installed (`blob`).
enum RebuildPlanKind: Equatable {
    case firstTier, tierThenRest, rest, oneStep
    case updateCheck, delta
    case putBack, blob

    init(_ mode: RebuildMode) {
        switch mode {
        case .firstTier: self = .firstTier
        case .oneStep: self = .oneStep
        }
    }

    /// One of the rebuild's kinds (the steps of Invoker.swift's rebuild).
    var isRebuild: Bool { [.firstTier, .tierThenRest, .rest, .oneStep].contains(self) }
}

/// Seconds a step takes on the reference Mac (an M4 Pro, build 6988, Dota closed; FINDINGS 2026-11-26 and 2026-11-25):
/// - level 0, first tier ("The app's own two-step rebuild at level 0"): export 32 s (none reused), derivation 84 s, tier
///   replay 148 s, 189 passes 459 s, install and first-start check 3 s: 726 s, the tier installed after 12.1 min.
/// - level 0, the rest (same entry, second run): rest replay 690 s, 199 passes 1,551 s, 2,249 s in all (install 8 s).
/// - level 0, one step ("Spread schedule", the app rebuild): replay 872 s, 199 passes 1,630 s, install and prime 6 s.
/// - level 1, first tier ("The app's own rebuild at shader quality 1"): export at the level 6 s (most entries reused),
///   derivation 187 s, tier replay 6.4 min (384 s), 157 passes 1,337 s: installed after 32.0 min (install 6 s).
/// - level 1, the rest (same entry): rest replay 19.2 min (1,152 s), 189 passes 5,124 s, 104.9 min in all (install 18 s).
/// - level 1, one step: not measured; an estimate: the two replays together (1,536 s) and the two steps' passes times
///   level 0's ratio of one-step to two-step passes (1,630 / 2,010: 5,240 s).
/// The same export and derivation weights stand for every rebuild kind at a level (a rest alone derives again: the kept
/// steps were removed with the tier install).
/// - the update check and the delta, ESTIMATES from one test (FINDINGS 2026-11-25, "Incremental rebuild, test V1", level
///   0, 8,992 new pipelines; docs/incremental-rebuild.md, "V1 result"): the export as a rebuild's; the derivation of the
///   list alone 39 s at normal priority (38.8 s measured; level 1 not measured: 39 × 187 / 84, about 87 s); the delta's
///   database derivation as a rebuild's derivation; its replay 14 s and its 35 passes 203 s (the app's own
///   `--delta-run`, 217 s in all; the test scripts took 6 s and 179 s, 185 s); its install as a first tier's. The same
///   weights at level 1 (not measured). A delta's size changes its replay and passes; one fixed weight is all a percent
///   needs before the counts arrive.
/// - a put-back of a kept level (FINDINGS 2026-11-26, "The first tier as the default build and Apple's cache folder kept
///   per level": 21 s to level 1 with the export 5 s and the first-start check 13 s, 8 s to level 0; the earlier flips
///   10.7 s and 16.4 s): the export 5 s, the file steps and the check 5 s at level 0, 16 s at level 1. The put-back of
///   the kept cache file alone (one copy and a rename): 5 s, an estimate (not timed).
func stepWeight(_ step: RebuildStep, kind: RebuildPlanKind, quality: Int) -> Double {
    let q1 = quality > 0, one = kind == .oneStep
    switch step {
    case .export: return kind == .putBack ? 5 : q1 ? 6 : 32
    case .derive: return q1 ? 187 : 84
    case .replay: return one ? (q1 ? 1_536 : 872) : (q1 ? 384 : 148)
    case .spreads: return one ? (q1 ? 5_240 : 1_630) : (q1 ? 1_337 : 459)
    case .install: return one ? (q1 ? 18 : 6) : (q1 ? 6 : 3)
    case .restReplay: return q1 ? 1_152 : 690
    case .restSpreads: return q1 ? 5_124 : 1_551
    case .restInstall: return q1 ? 18 : 8
    case .checkDerive: return q1 ? 87 : 39
    case .deltaReplay: return 14
    case .deltaSpreads: return 203
    case .putBack: return kind == .blob ? 5 : q1 ? 16 : 5
    }
}

/// The steps a plan of `kind` runs, in order, with their weights (`stepWeight`) at shader quality `quality`.
struct RebuildPlan: Equatable {
    var kind: RebuildPlanKind
    var quality: Int

    var steps: [RebuildStep] {
        switch kind {
        case .firstTier, .oneStep: return [.export, .derive, .replay, .spreads, .install]
        case .tierThenRest: return [.export, .derive, .replay, .spreads, .install, .restReplay, .restSpreads, .restInstall]
        case .rest: return [.export, .derive, .restReplay, .restSpreads, .restInstall]
        case .updateCheck: return [.export, .checkDerive]
        case .delta: return [.export, .checkDerive, .derive, .deltaReplay, .deltaSpreads, .install]
        case .putBack: return [.export, .putBack]
        case .blob: return [.putBack]
        }
    }
    func weight(_ step: RebuildStep) -> Double { stepWeight(step, kind: kind, quality: quality) }
    /// Seconds of the whole plan on the reference Mac.
    var total: Double { steps.reduce(0) { $0 + weight($1) } }
    /// Seconds of the plan's steps before `step` (all of them done when `step` runs: the steps run in this order).
    func before(_ step: RebuildStep) -> Double {
        guard let i = steps.firstIndex(of: step) else { return 0 }
        return steps.prefix(i).reduce(0) { $0 + weight($1) }
    }
}

/// A rough length in words for estimates given before work starts ("about 12 minutes", "about half an hour", "about
/// 1 h 45 min", "about 2 hours"): minutes under 25, half an hour up to 35, 5 minutes up to 55, then quarter hours.
func aboutDuration(_ seconds: Double) -> String {
    let minutes = seconds / 60
    if minutes < 1.5 { return "about a minute" }
    if minutes < 25 { return "about \(Int(minutes.rounded())) minutes" }
    if minutes < 35 { return "about half an hour" }
    if minutes < 55 { return "about \(Int((minutes / 5).rounded()) * 5) minutes" }
    let quarters = Int((minutes / 15).rounded()) * 15
    let hours = quarters / 60, rest = quarters % 60
    if rest == 0 { return hours == 1 ? "about an hour" : "about \(hours) hours" }
    return "about \(hours) h \(rest) min"
}

/// A step of the work begins (sent by Invoker.swift and Update.swift at each step boundary, after the steps kept from an
/// earlier run were skipped): the plan as known now (a first tier can turn out to be one step once the set is derived,
/// an update check a full rebuild), the step, the plan's steps before it that an earlier, stopped run had finished (kept
/// in caches/resume), and for spread passes how many of them an earlier run finished, of how many.
struct RebuildStepStart: Equatable {
    var plan: RebuildPlan
    var step: RebuildStep
    var kept: [RebuildStep] = []
    var passesKept = 0
    var passes = 0
}

/// The name in caches/resume/steps.txt (RebuildSteps, Invoker.swift) that says `step` of a plan of `kind` was finished
/// by an earlier run: "set" the derivation, "invoker" or "tier-replay" the replay, "spreads" or "tier-spreads" the passes
/// (some or all), "tier-installed" the first tier's install (kept only when the rest is wanted), "rest-replay" and
/// "rest-spreads" the rest's, "delta-replay" and "delta-spreads" a delta's. nil for a step that is never kept: the
/// export (it re-reads only what changed, in seconds), the update check's list derivation, the installs at the end and
/// a put-back.
func resumeMarker(_ step: RebuildStep, kind: RebuildPlanKind) -> String? {
    switch step {
    case .export, .restInstall, .checkDerive, .putBack: return nil
    case .derive: return "set"
    case .replay: return kind == .oneStep ? "invoker" : "tier-replay"
    case .spreads: return kind == .oneStep ? "spreads" : "tier-spreads"
    case .install: return kind == .firstTier || kind == .tierThenRest ? "tier-installed" : nil
    case .restReplay: return "rest-replay"
    case .restSpreads: return "rest-spreads"
    case .deltaReplay: return "delta-replay"
    case .deltaSpreads: return "delta-spreads"
    }
}

/// The plan's steps before `step` that the resume folder held when this run began (`resumed`: the step names of
/// caches/resume/steps.txt, RebuildSteps; `resumeMarker`).
func keptSteps(_ plan: RebuildPlan, before step: RebuildStep, resumed: Set<String>) -> [RebuildStep] {
    guard let i = plan.steps.firstIndex(of: step) else { return [] }
    return plan.steps.prefix(i).filter { resumeMarker($0, kind: plan.kind).map(resumed.contains) ?? false }
}

/// The rebuild's shape once the kept steps are read, before the derivation (rebuildWithInvoker reports it from the
/// derivation on; the window's idle line uses it too): one step when the rebuild is one step or a one-step replay was kept ("invoker"); the rest alone when a first tier an earlier
/// run installed is kept and the rest is wanted, or a rest alone was planned and the rest is still wanted; otherwise the
/// first tier, with the rest when it is wanted. Still unknown then (the window rebases its fraction if they change the
/// plan, `MonotonicFraction`): whether the tier table gives a usable first tier for the derived set, whether the
/// same-length copy can be made, and whether an installed first tier is still valid for a rest alone. Other kinds are
/// returned as they are.
func knownPlanKind(_ kind: RebuildPlanKind, resumed: Set<String>, wantRest: Bool) -> RebuildPlanKind {
    guard kind.isRebuild else { return kind }
    if kind == .oneStep || resumed.contains("invoker") { return .oneStep }
    if wantRest && (resumed.contains("tier-installed") || kind == .rest) { return .rest }
    return wantRest ? .tierThenRest : .firstTier
}

/// The fraction the window shows (the bar, the percent, the Dock bar): it never goes down, and it reaches 1 when the
/// raw fraction does. While the raw fraction of the plan is at or above it, it is the raw fraction. When a step begins
/// below it (`rebase`: the plan changed, a first tier that turned out to be one step, an update check that became a
/// rebuild, or kept steps that did not count after all), the shown value is kept as a floor and the rest of the new
/// plan (from its raw fraction at that moment to 1) is mapped onto the rest of the bar (from the floor to 1).
struct MonotonicFraction: Equatable {
    private(set) var value: Double
    private var floor = 0.0, base = 0.0 // raw `base`...1 is shown as `floor`...1; 0 and 0: the raw fraction itself

    /// `start`: the shown value before any step (a stopped rebuild's kept part, when it will count: ResumePoint).
    init(_ start: Double = 0) { value = min(max(start, 0), 1) }

    /// A step begins with the plan's raw fraction `raw`.
    mutating func rebase(_ raw: Double) {
        let r = min(max(raw, 0), 1)
        if r < value { floor = value; base = r } else { floor = 0; base = 0 }
    }

    /// The shown value for the raw fraction `raw` of the current mapping.
    @discardableResult
    mutating func update(_ raw: Double) -> Double {
        let r = min(max(raw, 0), 1)
        let mapped = base >= 1 ? 1 : floor + (1 - floor) * max(0, r - base) / (1 - base)
        value = max(value, min(mapped, 1))
        return value
    }
}

/// The overall progress of one run of the work, for the window's bar, its percent and the Dock bar. Fed with the step
/// starts and the running step's own fraction; computed for a given `now`.
/// - raw fraction: (the plan's steps before the running one, done or kept, + the running step's weight × its own
///   fraction) / the plan's total. Own fraction: a replay compiled / total; spread passes the counter over all passes
///   (starting at the passes kept); a step without counts (`timed`: the export, the derivations, a put-back) elapsed /
///   weight, at most 0.9 until it ends; an install 0.
/// - shown fraction: the raw fraction through `MonotonicFraction` (rebased at every step start), so it never goes down.
struct RebuildTracker {
    private(set) var plan: RebuildPlan?
    private(set) var step: RebuildStep?
    private(set) var stepStarted: Date?
    private(set) var kept: [RebuildStep] = []
    private(set) var passesKept = 0, passes = 0
    /// The running step's own fraction (compile steps: the last measure; spread passes start at the passes kept).
    private(set) var stepFraction = 0.0
    private(set) var shown: MonotonicFraction

    /// `start`: the shown fraction before the first step (MonotonicFraction).
    init(startingAt start: Double = 0) { shown = MonotonicFraction(start) }

    mutating func begin(_ start: RebuildStepStart, at now: Date) {
        if let raw = fraction(at: now) { shown.update(raw) } // the ending step's last value counts
        plan = start.plan
        step = start.step
        stepStarted = now
        kept = start.kept
        passesKept = start.passesKept
        passes = start.passes
        stepFraction = start.passes > 0 ? min(Double(start.passesKept) / Double(start.passes), 1) : 0
        if let raw = fraction(at: now) { shown.rebase(raw) }
    }

    /// The running compile step's own fraction (a replay's compiled / total; spread passes, base + compiled / total).
    mutating func measured(_ fraction: Double) {
        guard step?.compiles == true else { return }
        stepFraction = max(stepFraction, min(max(fraction, 0), 1)) // never back (spread passes start at the passes kept)
    }

    /// The running step's own fraction at `now`.
    func ownFraction(at now: Date) -> Double {
        guard let plan = plan, let step = step else { return 0 }
        if step.timed {
            let elapsed = stepStarted.map { now.timeIntervalSince($0) } ?? 0
            return min(max(elapsed, 0) / max(plan.weight(step), 1), 0.9)
        }
        return step == .install || step == .restInstall ? 0 : stepFraction
    }

    /// The plan's raw fraction at `now` (nil before the first step start).
    func fraction(at now: Date) -> Double? {
        guard let plan = plan, let step = step, plan.total > 0 else { return nil }
        return min((plan.before(step) + plan.weight(step) * ownFraction(at: now)) / plan.total, 1)
    }

    /// The fraction to show at `now` (nil before the first step start): never lower than the last one shown.
    mutating func shownFraction(at now: Date) -> Double? {
        guard let raw = fraction(at: now) else { return nil }
        return shown.update(raw)
    }
}

/// The percent the window shows while work runs, whole and rounded down: "0%" ... "99%"; never "100%" while it runs (the
/// window shows the work's result instead when it ends).
func percentText(_ fraction: Double) -> String {
    "\(min(max(Int((fraction * 100 + 1e-9).rounded(.down)), 0), 99))%"
}

/// The small line under the step text while work runs: the percent first (the line is cut at its end, so the percent
/// always shows), then for a few seconds the note of a resumed rebuild (resumeNotice, Help.swift).
func progressLineText(_ fraction: Double, note: String?) -> String {
    note.map { "\(percentText(fraction)) · \($0)" } ?? percentText(fraction)
}

// MARK: - A stopped rebuild, read before it goes on (the window's idle line)

/// caches/resume/steps.txt as RebuildSteps reads it (Invoker.swift), parsed from its text only: the stamp it belongs to,
/// Apple's library size after its last step ("metal"), whether it has its "before" line, and the kept steps with their
/// numbers ("set 1333961", "tier-spreads 57"; 0 for one without a number): the lines after the first three, as
/// RebuildSteps' `resumed`. nil for an empty text or one without a stamp line.
struct KeptSteps: Equatable {
    var stamp: String
    var metal = 0
    var hasBefore = false
    var steps: [String: Int] = [:]

    var names: Set<String> { Set(steps.keys) }

    static func parse(_ text: String?) -> KeptSteps? {
        let lines = (text ?? "").split(whereSeparator: \.isNewline).map(String.init)
        guard let first = lines.first, first.hasPrefix("stamp ") else { return nil }
        // RebuildSteps.value: the last line that is the name or starts with it and a space
        func value(_ name: String) -> Int? {
            guard let line = lines.last(where: { $0 == name || $0.hasPrefix(name + " ") }) else { return nil }
            return Int(line.dropFirst(name.count).trimmingCharacters(in: .whitespaces)) ?? 0
        }
        var kept = KeptSteps(stamp: String(first.dropFirst("stamp ".count)), metal: value("metal") ?? 0, hasBefore: value("before") != nil)
        for line in lines.dropFirst(3) {
            let parts = line.split(separator: " ", maxSplits: 1)
            guard let name = parts.first.map(String.init) else { continue }
            kept.steps[name] = parts.count > 1 ? Int(parts[1].trimmingCharacters(in: .whitespaces)) ?? 0 : 0
        }
        return kept
    }
}

/// What a resumed rebuild checks besides the stamp before it uses its kept steps (rebuildWithInvoker), as readState
/// reads it without running anything: whether the rest is wanted (rebuildWantsRest; a kept installed first tier is
/// dropped otherwise), whether the kept derivation's files are there (invoker.foz,
/// groups.tsv, set.txt; derived again otherwise), and whether the kept one-step replay's and first tier's cache files
/// are there (otherwise every kept step is dropped).
struct ResumeChecks: Equatable {
    var wantRest = false
    var derived = true
    var replayCache = true
    var tierCache = true
}

/// Where a stopped rebuild stands before it goes on: the plan as it will run, the step it goes on at, the steps before it
/// that are kept, the passes of that step that are kept, and the fraction done (as the running window counts it: the
/// steps before the one it goes on at count as done, the export too, which takes seconds then).
struct ResumePoint: Equatable {
    var plan: RebuildPlan
    var step: RebuildStep
    var kept: [RebuildStep]
    var passesKept = 0
    var fraction: Double
}

/// The passes' total the idle percent assumes for kept passes: the total is not in steps.txt (it comes from the derived
/// groups, too large to read at launch), so this is the reference build's count (stepWeight's runs: 189 and 157 for a
/// first tier at levels 0 and 1, 199 for one step, 199 and 189 for the rest, 35 for test V1's delta) plus 10 %, so that
/// the idle percent stays at or below what the run shows once it knows the count (unless a game update adds more than
/// 10 % of passes; the window's fraction never goes down even then, MonotonicFraction).
func assumedPasses(_ step: RebuildStep, kind: RebuildPlanKind, quality: Int) -> Int {
    let reference: Double
    switch step {
    case .spreads: reference = kind == .oneStep ? 199 : quality > 0 ? 157 : 189
    case .restSpreads: reference = quality > 0 ? 189 : 199
    case .deltaSpreads: reference = 35
    default: return 0
    }
    return Int((reference * 1.1).rounded(.up))
}

/// Where a stopped rebuild will go on (nil: nothing will be kept, as far as can be told before it runs). The same
/// conditions as RebuildSteps.init and rebuildWithInvoker: the steps' stamp is the rebuild's (`stamp`: the stamp of now
/// with list "-", which is what the rebuild writes unless its export finds changed game files), Apple's library cache
/// has not shrunk (`metalNow`), the "before" line is there, and `checks`. When one of them fails the window says how long
/// a rebuild takes instead: it must not promise kept work that the run then throws away. `plan` is the due rebuild.
func resumePoint(_ kept: KeptSteps?, stamp: String, metalNow: Int, plan: RebuildPlan, checks: ResumeChecks) -> ResumePoint? {
    guard plan.kind.isRebuild, let k = kept, k.stamp == stamp, k.hasBefore, k.metal <= metalNow else { return nil }
    var names = k.names
    if names.contains("invoker") && !checks.replayCache { return nil }
    if names.contains("tier-installed") && (!checks.tierCache || !checks.wantRest) { return nil }
    if !checks.derived || (k.steps["set"] ?? 0) == 0 { names.remove("set") }
    let p = RebuildPlan(kind: knownPlanKind(plan.kind, resumed: names, wantRest: checks.wantRest), quality: plan.quality)
    // the step it goes on at: the first after the export that is not kept; spread passes go on after the passes kept
    var at = p.steps.last ?? .install
    for s in p.steps.dropFirst() {
        if s.isPasses { at = s; break }
        guard let marker = resumeMarker(s, kind: p.kind), names.contains(marker) else { at = s; break }
    }
    let passesKept = at.isPasses ? resumeMarker(at, kind: p.kind).flatMap { k.steps[$0] } ?? 0 : 0
    let list = keptSteps(p, before: at, resumed: names)
    guard !list.isEmpty || passesKept > 0, p.total > 0 else { return nil }
    let assumed = assumedPasses(at, kind: p.kind, quality: p.quality)
    let passFraction = at.isPasses && assumed > 0 ? min(Double(passesKept) / Double(assumed), 1) : 0
    return ResumePoint(plan: p, step: at, kept: list, passesKept: passesKept,
                       fraction: min((p.before(at) + p.weight(at) * passFraction) / p.total, 1))
}

/// The window's line before a rebuild starts (due, the window idle): how long it takes on the reference Mac. Short
/// enough for the window's small line (520 points at 11 points: about 440 for the longest).
func dueEstimateText(_ plan: RebuildPlan) -> String {
    let all = aboutDuration(plan.total)
    switch plan.kind {
    case .tierThenRest:
        return "A rebuild takes \(all) on an M4 Pro, the first part after \(aboutDuration(RebuildPlan(kind: .firstTier, quality: plan.quality).total))."
    case .rest: return "Building the rest takes \(all) on an M4 Pro, with Dota closed."
    case .firstTier, .oneStep, .updateCheck, .delta, .putBack, .blob: return "A rebuild takes \(all) on an M4 Pro, with Dota closed."
    }
}

/// The window's small line while no work runs: where a stopped rebuild stands (stoppedText, Help.swift) or how long the
/// due rebuild takes (dueEstimateText); nil (an empty line) when no rebuild is due, Dota runs, or the game is not found
/// or this copy cannot rebuild (`canRebuild` false).
func idleLineText(duePlan: RebuildPlan?, resume: ResumePoint?, canRebuild: Bool, gameRunning: Bool) -> String? {
    guard canRebuild, !gameRunning, let plan = duePlan else { return nil }
    return resume.map(stoppedText) ?? dueEstimateText(plan)
}

// MARK: - The due work's result in the window

/// What the due work ran (or began): the caches kept for a shader quality level put back, the cache file the last
/// rebuild installed put back, a rebuild (also a put-back whose inputs changed, or an update check that needed one), or
/// the update check.
enum DueWork: Equatable { case putBack, blob, rebuild, update }

/// The due work's result when the state read under the lock has nothing due (another copy did the work meanwhile).
let nothingDue = "nothing due"
/// Its result when other work than the window approved is due now (decided anew; not a failure, not started).
let otherWorkDue = "other work is due now; not started"

/// The window's text line after the due work: from its result and what ran (`ran`), not from what was planned (a put-back
/// can turn into a rebuild). `interruption`: a stop, not a failure (isInterruption, Update.swift).
func dueWorkNotice(failure: String?, ran: DueWork?, seconds: Int, interruption: Bool) -> String {
    let putBack = ran == .putBack || ran == .blob
    guard let failure = failure else {
        return putBack ? "Shader caches put back in \(seconds) s."
            : ran == .update ? "Shaders checked for the Dota update in \(seconds) s." : "Shaders rebuilt in \(seconds) s."
    }
    if failure == nothingDue { return "Nothing to do: the shader caches are up to date." }
    if failure == gameStartedDuringWork { return "Dota 2 was started: the shader work stopped; finished steps are kept." }
    if failure == otherWorkDue { return "Not started: other shader work became due meanwhile; the status above shows it." }
    if failure.hasPrefix("another copy") { return "Not started: \(failure)." }
    if interruption { return "Stopped (\(failure)). The finished steps are kept; the work goes on from them next time." }
    if putBack { return "Put-back failed (\(failure)); it is tried again at the next start." }
    return "Rebuild failed (\(failure)); the old caches stay in place."
}

/// Rough length of a rebuild at `quality`, for the window and `--plan` (the reference Mac, an M4 Pro, build 6988;
/// FINDINGS 2026-11-26): from the step weights (`stepWeight`), the same numbers as the window's percent. The
/// first tier was installed 12.1 and 11.6 min after the start at level 0, 32 and 29 min at level 1; the full set in one
/// step took 43 min (level 0; level 1 is not measured). "about 12 minutes", "about half an hour", "about 45 minutes",
/// "about 2 hours".
func rebuildEstimate(quality: Int, mode: RebuildMode = .firstTier) -> String {
    aboutDuration(RebuildPlan(kind: RebuildPlanKind(mode), quality: quality).total)
}

/// The window's plain-words line after a settings change.
func levelChangeText(_ plan: LevelPlan, mode: RebuildMode = .firstTier) -> String? {
    switch plan {
    case .same: return nil
    case .putBack(let q):
        return "Your Dota video settings changed back to shader quality \(q). The shader caches built for it earlier are " +
            "still valid and are put back in a few seconds."
    case .rebuild(let from, let to):
        let why = to > from
            ? "Your Dota video settings now use the higher shader quality (shadows, ambient occlusion, deferred lighting or high-quality water)."
            : "Your Dota video settings no longer use the higher shader quality (shadows, ambient occlusion, deferred lighting and high-quality water are off)."
        return "\(why) Dota then draws with other shader variants than the caches hold, so a shader rebuild for these settings is due " +
            "(\(rebuildEstimate(quality: to, mode: mode)) on an M4 Pro, with Dota closed). Until it has run, effects stutter the first time they appear."
    }
}

// MARK: - The first tier (docs/shader-cache.md, "The first tier"; FINDINGS 2026-11-26)

/// The first tier of a derived set: `fozsynth derive --tier` writes the graphics hashes the tier table selects
/// (`tier.txt`: "# dota-2-launcher tier 1", a "# k=v ..." line, one hash per line). A rebuild builds and installs them
/// (with every compute pipeline) and stops there; the rest follows in the same run only when it is wanted
/// ("rest=wanted": the window's "Build the full set"). The table decides the order only: the full set
/// is the same with or without it, and neither the table nor this list is part of the stamp.
struct TierList {
    var graphics: [UInt64] = []   // sorted, unique
    var header: [String: String] = [:]

    static func read(_ url: URL) -> TierList? {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        return parse(text)
    }

    static func parse(_ text: String) -> TierList? {
        var t = TierList()
        var magic = false
        for line in text.split(separator: "\n") {
            if line.hasPrefix("# dota-2-launcher tier 1") { magic = true; continue }
            if line.hasPrefix("#") {
                for token in line.dropFirst().split(separator: " ") {
                    if let eq = token.firstIndex(of: "=") { t.header[String(token[..<eq])] = String(token[token.index(after: eq)...]) }
                }
                continue
            }
            guard line.count == 16, let h = UInt64(line, radix: 16) else { return nil }
            t.graphics.append(h)
        }
        guard magic else { return nil }
        t.graphics = uniqueSorted(t.graphics.sorted())
        return t
    }
}

/// The two steps of a tiered rebuild: the first tier's installed list (its graphics hashes and every compute
/// pipeline of the set) and the graphics hashes left for the second step. nil when the set is built in one step: no
/// tier, a tier with a hash the set does not have (another derivation), an empty tier, nothing left for the second
/// step, or a tier larger than half the set (the stale-table rule of src/invoker-rules.h, checked again here).
func tierSplit(set: PipelineSet, tier: TierList?) -> (first: PipelineSet, rest: [UInt64])? {
    guard let tier = tier, !tier.graphics.isEmpty, tier.graphics.count * 2 <= set.graphics.count else { return nil }
    guard sortedMinus(tier.graphics, set.graphics).isEmpty else { return nil }
    let rest = sortedMinus(set.graphics, tier.graphics)
    guard !rest.isEmpty else { return nil }
    var first = PipelineSet()
    first.graphics = tier.graphics
    first.compute = set.compute
    return (first, rest)
}

/// `caches/tier-state.txt`: what the installed caches are, apart from the stamp (so a new tier table never makes them
/// invalid). "stage=tier": only the first tier is installed (the stamp's list is the tier's, `list`); since 2026-11-26
/// that is a finished install, and the rest is built only when `restWanted` ("rest=wanted": the window's "Build the full
/// set"). "stage=full": the whole set; no file is the same as full (caches built
/// before the first tier existed, or in one step). `table` is the digest of the tier table the first tier was chosen
/// with ("-" for none).
struct TierState: Equatable {
    enum Stage: String { case tier, full }
    var stage: Stage = .full
    var table = "-"
    var list = "-"
    var tier = 0       // pipelines of the first tier (with the compute pipelines)
    var full = 0       // pipelines of the whole set
    var date = "-"
    var restWanted = false

    var text: String {
        "stage=\(stage.rawValue) table=\(table) list=\(list) tier=\(tier) full=\(full) date=\(date) rest=\(restWanted ? "wanted" : "-")\n"
    }

    static func parse(_ text: String?) -> TierState? {
        guard let text = text else { return nil }
        var f: [String: String] = [:]
        for token in text.split(whereSeparator: { $0 == " " || $0 == "\n" }) {
            if let eq = token.firstIndex(of: "=") { f[String(token[..<eq])] = String(token[token.index(after: eq)...]) }
        }
        guard let stage = f["stage"].flatMap(Stage.init(rawValue:)) else { return nil }
        return TierState(stage: stage, table: f["table"] ?? "-", list: f["list"] ?? "-", tier: Int(f["tier"] ?? "") ?? 0,
                         full: Int(f["full"] ?? "") ?? 0, date: f["date"] ?? "-", restWanted: f["rest"] == "wanted")
    }
}

/// Only the first tier is installed: the state says so and the stamp still names the tier's list (a stamp of another
/// list means the caches were replaced since).
func tierOnlyInstalled(_ state: TierState?, stampList: String?) -> Bool {
    guard let s = state, s.stage == .tier, s.list != "-" else { return false }
    return s.list == stampList
}

/// The rest is due when only the first tier is installed and the rest is wanted: asked for in the window (the state's
/// `restWanted`). Without that a first tier is a finished install.
/// Anything else that changed since goes through the usual checks first; a full rebuild replaces both steps.
func restDue(_ state: TierState?, stampList: String?) -> Bool {
    tierOnlyInstalled(state, stampList: stampList) && state!.restWanted
}

/// The tier state to write when the rest failed in a way that repeats (failureKind: failed shader libraries): the rest
/// is no longer wanted, so the installed first tier is a finished install and "Build the full set" can be pressed again;
/// the failure stays in failures.txt. nil: leave the state as it is.
func tierStateAfterFailedRest(_ state: TierState?, failure: String) -> TierState? {
    guard var s = state, s.stage == .tier, s.restWanted, failureKind(failure) == .deterministic else { return nil }
    s.restWanted = false
    return s
}

/// Whether a rebuild that starts now wants the rest: only because the installed first
/// tier's rest was asked for and the rebuild is for the same shader quality level (a rest asked for at one level is not
/// carried into a rebuild for the other). Only then may it go on from an installed first tier; otherwise a rebuild (a
/// forced one, say) builds the first tier anew.
func rebuildWantsRest(installed: TierState?, stampList: String?, sameLevel: Bool) -> Bool {
    sameLevel && restDue(installed, stampList: stampList)
}

/// The tier state kept with a level set aside (caches/quality<n>/tier-state.txt) and restored at its put-back: the
/// state when it describes these caches (its list is the stamp's), nil otherwise (one step, or a state of other caches:
/// the same as the full set).
func keptTierState(_ state: TierState?, stampList: String?) -> TierState? {
    guard let s = state, s.list != "-", s.list == stampList else { return nil }
    return s
}

/// The update check with only the first tier installed (docs/incremental-rebuild.md, "The first tier in the incremental
/// state"): the derivation's first tier is what the installed list is compared with, so the pipelines of the full set
/// that are simply not installed are not new work. nil when the full derived set is compared (the full set installed,
/// or no usable tier in the derivation: then the next rebuild is in one step anyway).
func updateCompareTier(installed: TierState?, stampList: String?, current: PipelineSet, tier: TierList?) -> PipelineSet? {
    guard tierOnlyInstalled(installed, stampList: stampList), let split = tierSplit(set: current, tier: tier) else { return nil }
    return split.first
}

/// The tier state after the update check wrote a new list for a first-tier install (level 2, or level 3's delta):
/// still a first tier, of the new derivation, chosen with `table`.
func tierStateAfterUpdate(_ old: TierState, tierList: PipelineSet, full: Int, table: String, date: String) -> TierState {
    TierState(stage: .tier, table: table, list: tierList.digest, tier: tierList.count, full: full, date: date, restWanted: old.restWanted)
}

/// Rough lengths of the two steps on the reference Mac (an M4 Pro), for the window and `--plan` (FINDINGS 2026-11-26),
/// from the step weights (`stepWeight`): the first tier was installed 12.1 and 11.6 min after the start at level 0, 32 and
/// 29 min at level 1; the rest took 37.5 min at level 0 and 105 min at level 1 in the app's own rebuild (built later on
/// its own, it derives the set again first). "about 12 minutes" / "about 40 minutes", "about half an hour" / "about 1 h 45 min".
func tierEstimate(quality: Int) -> (first: String, rest: String) {
    (aboutDuration(RebuildPlan(kind: .firstTier, quality: quality).total), aboutDuration(RebuildPlan(kind: .rest, quality: quality).total))
}

/// The window's and `--plan`'s words for a first tier whose rest is wanted and still to build.
func tierText(_ s: TierState, quality: Int) -> String {
    let rest = max(0, s.full - s.tier)
    return "The first part of the shaders is installed (\(s.tier) of \(s.full) pipelines, the ones Dota draws most), so Dota can be " +
        "played. The full set was asked for: the other \(rest) are still to build (\(tierEstimate(quality: quality).rest) on an M4 Pro, " +
        "with Dota closed)."
}

/// `--info`'s and the window's words for a finished first-tier install.
func tierOnlyText(_ s: TierState) -> String {
    "first part installed (\(s.tier) of \(s.full) pipelines); the full set is optional"
}

/// The words of the window's "Build the full set" row (Advanced settings).
func fullSetNote() -> String {
    "The rebuild installs the shaders Dota draws most (about a fifth of all it may draw). On the upstream M4 Pro this was as smooth " +
        "as the full set. M4 Pro timings for the rest are about \(tierEstimate(quality: 0).rest.dropFirst(6)) " +
        "more at shader quality 0, about \(tierEstimate(quality: 1).rest.dropFirst(6)) at shader quality 1, with Dota closed."
}
