// Core of the Dota 2 Launcher: where things are, the state of the two shader caches and the rebuild
// (game closed; Invoker.swift derives every pipeline from the game files). No user interface in this file.
import CryptoKit
import Foundation

let appVersion = "1.4.0"
let appName = "Dota 2 Launcher Intel"
let projectPage = "https://github.com/hnalpha323/dota-2-launcher"

/// Where the About window's "Third-party software and licences" leads: the notices a packaged app carries next to the
/// licence texts (Contents/Resources/licenses/, put there by `make dist`), else the project's copy of the same file.
func thirdPartyNoticesURL(resources: URL? = Bundle.main.resourceURL) -> URL {
    if let bundled = resources?.appendingPathComponent("licenses/THIRD_PARTY_NOTICES.md"), FileManager.default.fileExists(atPath: bundled.path) {
        return bundled
    }
    return URL(string: projectPage + "/blob/main/THIRD_PARTY_NOTICES.md")!
}
let releasesPage = projectPage + "/actions/workflows/build.yml"
let fm = FileManager.default
/// The folder and preview flags of this run (LaunchFlags, Incremental.swift).
let launchFlags = LaunchFlags.parse(Array(CommandLine.arguments.dropFirst()))
/// The folder a flag names, else `standard`.
func folder(_ flag: String, _ standard: String) -> URL { URL(fileURLWithPath: launchFlags[flag] ?? standard) }

// MARK: - Locations

/// Helper programs are bundled inside the app (Contents/Helpers), built by src/Makefile.
func helper(_ name: String) -> URL { Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/\(name)") }
/// fossilize-replay inside a bundle that carries Dota's bundle identifier, which makes Apple's
/// Metal compiler store its results in Dota's cache folder.
let rebuildBinary = helper("RebuildShaders.app/Contents/MacOS/rebuildshaders")
let shaderLister = Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/VcsExport.dll") // reads the game files (make vcsexport)

/// Everything the app writes lives here (the game-file export, cache backups, logs). --data points elsewhere.
let dataDir = folder("--data", NSHomeDirectory() + "/Library/Application Support/Dota2LauncherIntel")
let logFile = dataDir.appendingPathComponent("launcher.log")
let stampFile = dataDir.appendingPathComponent("caches/stamp.txt")
/// SHA-256 (first 8 bytes) of the blob the last rebuild installed, and a copy of it (kept only when the app's
/// data is on the same volume as the game, where APFS makes it a clone that shares the blob's blocks until the
/// next rebuild replaces the live blob). A blob that changed since (Steam's file check, a damaged write) is put
/// back from the copy in seconds; a damaged blob can make MoltenVK abort the game at start (FINDINGS 2026-11-24,
/// "cache robustness"). Revert: delete both files (the check then stays off).
let blobHashFile = dataDir.appendingPathComponent("caches/blob.sha")
let installedBlobCopy = dataDir.appendingPathComponent("caches/installed.blob")
/// The ValveResourceFormat CLI, bundled into the app (top-level Makefile, `vrf`): the rebuild reads the game files
/// with it.
let vrfTool = helper("vrf/Source2Viewer-CLI")
/// The game's original pipeline cache pair from before the app's first rebuild, kept once (installRebuiltCache).
let originalCacheDir = dataDir.appendingPathComponent("caches/original")

let steamDir = folder("--steam-dir", NSHomeDirectory() + "/Library/Application Support/Steam")
let dotaAppID = "570"

/// Finds the Dota 2 install from Steam's own records: every library folder Steam knows
/// (libraryfolders.vdf), the app manifest in it, and the install folder that manifest names.
/// Falls back to the default location. --game-dir (the install's "game" folder) overrides it.
func findGame() -> URL {
    if let forced = launchFlags["--game-dir"] { return URL(fileURLWithPath: forced) }
    func captures(_ pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            Range($0.range(at: 1), in: text).map { String(text[$0]) }
        }
    }
    var libraries = [steamDir]
    for file in ["steamapps/libraryfolders.vdf", "config/libraryfolders.vdf"] {
        let text = (try? String(contentsOf: steamDir.appendingPathComponent(file), encoding: .utf8)) ?? ""
        libraries += captures("\"path\"\\s+\"([^\"]+)\"", in: text).map { URL(fileURLWithPath: $0) }
    }
    for library in libraries {
        let apps = library.appendingPathComponent("steamapps")
        let manifest = (try? String(contentsOf: apps.appendingPathComponent("appmanifest_\(dotaAppID).acf"), encoding: .utf8)) ?? ""
        for folder in captures("\"installdir\"\\s+\"([^\"]+)\"", in: manifest) {
            let candidate = apps.appendingPathComponent("common/\(folder)/game")
            if fm.fileExists(atPath: candidate.appendingPathComponent("bin/osx64/libMoltenVK.dylib").path) { return candidate }
        }
    }
    return steamDir.appendingPathComponent("steamapps/common/dota 2 beta/game")
}
let game = findGame()
let gameBin = game.appendingPathComponent("bin/osx64")
let gameBinary = gameBin.appendingPathComponent("dota2.app/Contents/MacOS/dota2")
let moltenVK = gameBin.appendingPathComponent("libMoltenVK.dylib")
let liveCacheDir = game.appendingPathComponent("dota/shadercache/vulkan")
let liveBlob = liveCacheDir.appendingPathComponent("shaders.cache.blob")
/// Apple's Metal cache folder for Dota (by the game's bundle identifier, under this user's Darwin cache folder).
/// --metal-cache points at another folder (tests of `--clean` with a throw-away data and game folder: the
/// real one is never touched then; TMPDIR does not move it).
let metalCache = launchFlags["--metal-cache"].map { URL(fileURLWithPath: $0) }
    ?? URL(fileURLWithPath: NSTemporaryDirectory()).deletingLastPathComponent().appendingPathComponent("C/com.valvesoftware.dota2/com.apple.metal")

// MARK: - Small helpers

/// Appends a line to launcher.log. Called from the main thread and the rebuild's thread, so one at a time (the
/// formatter is used only on the queue).
private let logQueue = DispatchQueue(label: "launcher.log")
private let logDateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
    return formatter
}()
func log(_ text: String) {
    logQueue.sync {
        let line = Data("\(logDateFormatter.string(from: Date())) \(text)\n".utf8)
        try? fm.createDirectory(at: dataDir, withIntermediateDirectories: true)
        if !fm.fileExists(atPath: logFile.path) { fm.createFile(atPath: logFile.path, contents: nil) }
        guard let handle = try? FileHandle(forWritingTo: logFile) else { return }
        defer { try? handle.close() }
        _ = try? handle.seekToEnd()
        try? handle.write(contentsOf: line) // a full disk loses the line, nothing else
    }
}

/// The helper processes of the work that is running (export, derivation, replays, prime). Child processes
/// outlive the app on macOS, so Skip, Quit and an interrupt stop them here (`stop`); after that no new one
/// starts and the rebuild ends at its next step (`stopped`). Its finished steps stay for the next rebuild.
/// The file steps that must not be cut in half (a put-back, keeping a level, an install between the cache file and the
/// stamp) run as `fileStep`; before the app ends, `endFileSteps` waits for the one running and lets no other begin.
enum Work {
    private static let lock = NSLock()
    private static let fileSteps = NSRecursiveLock() // recursive: a put-back keeps the installed level inside its step
    private static var processes: [ObjectIdentifier: Process] = [:]
    private static var isStopped = false

    static var stopped: Bool { lock.lock(); defer { lock.unlock() }; return isStopped }

    /// Before new work in the window (startWork, only while no work runs): a Skip and play stopped the earlier work,
    /// which has ended since; helpers may start again. Not after endFileSteps (the app is ending then).
    static func reset() {
        lock.lock(); isStopped = false; lock.unlock()
    }

    static func stop() {
        lock.lock()
        isStopped = true
        let running = Array(processes.values)
        lock.unlock()
        for process in running where process.isRunning { process.terminate() }
    }

    /// Starts `process` unless the work was stopped, and keeps it until `finished`.
    fileprivate static func start(_ process: Process) throws -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard !isStopped else { return false }
        try process.run()
        processes[ObjectIdentifier(process)] = process
        return true
    }

    fileprivate static func finished(_ process: Process) {
        lock.lock(); processes[ObjectIdentifier(process)] = nil; lock.unlock()
    }

    /// Runs `body` as one file step (seconds on the internal disk: moves, APFS clones, a hash of the cache file; longer
    /// when copies are needed).
    static func fileStep<T>(_ body: () throws -> T) rethrows -> T {
        fileSteps.lock(); defer { fileSteps.unlock() }
        return try body()
    }

    private static let ending = NSCondition()
    private static var endState = 0 // 0: not asked, 1: a caller waits for the running step, 2: ended (the lock is held)

    /// Before the process ends (after `stop`): waits up to `timeout` seconds for a running file step and keeps the
    /// lock, so no new one starts (a step that tries waits until the process is gone). `waiting` is called once when a
    /// step is running (the window's text). Once the lock was taken, later calls return at once; a call while another
    /// one waits waits for that one. False when the wait timed out. Skip and Quit wait long (a put-back on a slow external
    /// disk copies up to two cache files of about 1 GB and hashes them); a signal waits briefly.
    @discardableResult
    static func endFileSteps(timeout: TimeInterval = 600, waiting: (() -> Void)? = nil) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        ending.lock()
        while endState == 1 { if !ending.wait(until: deadline) { break } }
        if endState == 2 { ending.unlock(); return true }
        if endState == 1 { ending.unlock(); log("a file step did not end within \(Int(timeout)) s; ending anyway"); return false }
        endState = 1
        ending.unlock()
        var took = fileSteps.try()
        if !took {
            waiting?()
            took = fileSteps.lock(before: deadline)
        }
        ending.lock()
        endState = took ? 2 : 0 // timed out: a later call may try again
        ending.broadcast()
        ending.unlock()
        if !took { log("a file step did not end within \(Int(timeout)) s; ending anyway") }
        return took
    }
}

/// Runs a program to completion. `onOutput` gets its combined output in chunks as it arrives (decoded leniently,
/// so a chunk that splits a character is not lost). `work: true` marks a helper of the rebuild: it is stopped
/// with the work (Work.stop) and does not start after that. `keepOutput: false` returns no output, for the
/// replays, whose activity log runs to hundreds of MB (count in `onOutput` instead).
@discardableResult
func run(_ tool: String, _ arguments: [String], environment extra: [String: String] = [:], work: Bool = false,
         keepOutput: Bool = true, onOutput: ((String) -> Void)? = nil) -> (status: Int32, output: String) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: tool)
    process.arguments = arguments
    process.environment = ProcessInfo.processInfo.environment.merging(extra) { $1 } // handed on, never read here
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = pipe
    var collected = Data()
    let lock = NSLock()
    pipe.fileHandleForReading.readabilityHandler = { handle in
        let data = handle.availableData
        guard !data.isEmpty else { return }
        if keepOutput { lock.lock(); collected.append(data); lock.unlock() }
        onOutput?(String(decoding: data, as: UTF8.self))
    }
    do {
        if work {
            guard try Work.start(process) else { pipe.fileHandleForReading.readabilityHandler = nil; return (-1, "stopped") }
        } else { try process.run() }
    } catch { pipe.fileHandleForReading.readabilityHandler = nil; return (-1, "\(error)") }
    process.waitUntilExit()
    if work { Work.finished(process) }
    pipe.fileHandleForReading.readabilityHandler = nil
    let rest = pipe.fileHandleForReading.availableData
    if keepOutput { lock.lock(); collected.append(rest); lock.unlock() }
    if !rest.isEmpty { onOutput?(String(decoding: rest, as: UTF8.self)) }
    return (process.terminationStatus, String(decoding: collected, as: UTF8.self))
}

/// Counts marker strings in streamed output, also when one is split across two chunks.
final class MarkerCounter {
    let markers: [String]
    private(set) var counts: [Int]
    private var tail = ""
    private let keep: Int
    init(_ markers: [String]) {
        self.markers = markers
        counts = Array(repeating: 0, count: markers.count)
        keep = max(0, (markers.map(\.count).max() ?? 1) - 1)
    }
    func feed(_ text: String) {
        let joined = tail + text // the tail is shorter than any marker, so nothing is counted twice
        for (i, marker) in markers.enumerated() { counts[i] += joined.components(separatedBy: marker).count - 1 }
        tail = String(joined.suffix(keep))
    }
}

/// The macOS build (sw_vers), part of the stamp.
func macOSBuild() -> String { run("/usr/bin/sw_vers", ["-buildVersion"]).output.trimmingCharacters(in: .whitespacesAndNewlines) }

func sha16(_ url: URL) -> String {
    guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return "missing" }
    return SHA256.hash(data: data).prefix(8).map { String(format: "%02x", $0) }.joined()
}

/// The real path with every symlink resolved. (Foundation's own resolver drops the "/private"
/// prefix of temporary folders, which the sandbox profile below would then not match.)
func realPath(_ url: URL) -> String {
    guard let resolved = realpath(url.path, nil) else { return url.path }
    defer { free(resolved) }
    return String(cString: resolved)
}

func fileSize(_ url: URL) -> Int { ((try? fm.attributesOfItem(atPath: url.path))?[.size] as? NSNumber)?.intValue ?? 0 }
func isRunning(_ processName: String) -> Bool { run("/usr/bin/pgrep", ["-x", processName]).status == 0 }

func gameBuild() -> String {
    guard let inf = try? String(contentsOf: game.appendingPathComponent("dota/steam.inf"), encoding: .utf8) else { return "?" }
    for line in inf.split(whereSeparator: \.isNewline) where line.hasPrefix("ClientVersion=") {
        return line.dropFirst("ClientVersion=".count).trimmingCharacters(in: .whitespaces)
    }
    return "?"
}

// MARK: - Video settings

/// The game's video settings file of the Steam account that used it last.
func videoSettingsFile() -> URL? {
    func modified(_ url: URL) -> Date { ((try? fm.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date) ?? .distantPast }
    return ((try? fm.contentsOfDirectory(at: steamDir.appendingPathComponent("userdata"), includingPropertiesForKeys: nil)) ?? [])
        .map { $0.appendingPathComponent("\(dotaAppID)/local/cfg/video.txt") }
        .filter { fm.fileExists(atPath: $0.path) }.max { modified($0) < modified($1) }
}

// MARK: - State of the caches

struct CacheState {
    var build = "?"
    var gameFound = false
    var unavailable: String?        // why the rebuild cannot run here (invokerUnavailable), if it cannot
    var rebuildReason: String?      // a full rebuild is due (nil: none); names the stamp fields that changed
    var updateDue: String?          // the update check is due (the stamp's hint changed): levels 1-3, Update.swift
    var heldBack: String?           // a remembered failure holds automatic work back (the window's text)
    var blobBytes = 0
    var metalPresent = false
    var restoreBlob = false         // the blob changed since the rebuild and the kept clone is intact
    var levelPlan = LevelPlan.same  // video.txt names another shader quality than the caches (Incremental.swift)
    var levelText: String?          // the window's plain-words line about it
    var restDue = false             // only the first tier is installed and its rest is wanted, still to build (Invoker.swift)
    var tierText: String?           // the window's plain-words line about that
    var tierOnly: TierState?        // only the first tier is installed, a finished install (the full set is optional)
    var duePlan: RebuildPlan?       // the rebuild that is due, for the window's estimate before it starts (not a put-back)
    var resume: ResumePoint?        // where a stopped rebuild goes on, when its kept steps will count (read only; the window)
}

/// The state at launch; costs about a second: sw_vers and cachetool check run, and the live cache file (about 1 GB) is
/// hashed against the one the app installed (SHA-256), as is the kept copy when they differ. The stamp
/// (Incremental.swift, `Stamp`) decides: env changed, full rebuild; hint changed, the update check (which runs the
/// export and, if needed, the derivation, on the rebuild's thread).
func readState(forceRebuild: Bool = false) -> CacheState {
    var state = CacheState()
    state.gameFound = fm.fileExists(atPath: moltenVK.path)
    state.build = gameBuild()
    state.blobBytes = fileSize(liveBlob)
    state.metalPresent = fm.fileExists(atPath: metalCache.path)
    state.unavailable = invokerUnavailable()
    guard state.gameFound else { return state }
    let stored = storedStamp()
    let now = currentStamp(macos: macOSBuild(), list: stored?.set("list"))
    let recordedMetal = Int(installedSetHeader()["metal_bytes"] ?? "") ?? 0
    if mergeStore.pending {
        state.restoreBlob = true
        state.rebuildReason = "interrupted Vulkan cache merge"
    } else if forceRebuild {
        state.rebuildReason = "rebuild requested"
    } else if stored == nil {
        state.rebuildReason = "no shader caches built by this app yet"
    } else if case let plan = currentLevelPlan(stored: stored!, now: now), plan != .same {
        // the player changed video settings: the caches hold the other level's shader variants (before the env check:
        // the table digest and the rules version are per level, so they differ too)
        state.levelPlan = plan
        state.levelText = levelChangeText(plan, mode: currentRebuildMode())
        if case .rebuild(let from, let to) = plan { state.rebuildReason = "video settings changed the shader quality from \(from) to \(to)" }
    } else if let changes = Optional(stored!.envChanges(now)), !changes.isEmpty {
        state.rebuildReason = "new macOS, MoltenVK, game location, engine table or rules (\(changes.joined(separator: ", ")))"
    } else if state.blobBytes < 1_000_000 && !(installedBlobHash() != nil && fm.fileExists(atPath: installedBlobCopy.path)) {
        state.rebuildReason = "shader cache missing or nearly empty"
    } else if let want = installedBlobHash(), state.blobBytes < 1_000_000 || sha16(liveBlob) != want {
        state.rebuildReason = "shader cache changed since the rebuild"
        state.restoreBlob = fm.fileExists(atPath: installedBlobCopy.path) && sha16(installedBlobCopy) == want
    } else if let mismatch = blobMismatch() {
        state.rebuildReason = mismatch
    } else if !state.metalPresent {
        state.rebuildReason = "Apple's Metal cache for Dota is empty"
    } else if case let metalNow = metalLibraryBytes(), metalCacheEmptied(current: metalNow, recorded: recordedMetal) {
        state.rebuildReason = "macOS emptied Apple's Metal cache for Dota (\(metalNow) of \(recordedMetal) bytes left)"
    } else if let tier = readTierState(), restDue(tier, stampList: stored!.set("list")) {
        // the first tier is installed and its rest is wanted (the window's "Build the full set"): the rest comes before
        // any update check (it re-derives the set anyway, so a Dota update since is taken in by it)
        state.restDue = true
        state.rebuildReason = "the first part of the shaders is installed; the rest (\(max(0, tier.full - tier.tier)) pipelines) is wanted and still to build"
        state.tierText = tierText(tier, quality: Int(stored!.set("quality") ?? "") ?? 0)
    } else {
        let changes = now.changes(from: stored!)
        if stored!.legacy || !changes.isEmpty {
            state.updateDue = stored!.legacy ? "first check with this version of the app" : "Dota update (\(changes.joined(separator: ", ")))"
        }
    }
    // a finished first-tier install (the default): valid, the full set is optional (FullSet.swift); the update check
    // compares it with the new derivation's first tier (Update.swift, findUpdate)
    if let stored = stored, !state.restDue, let tier = readTierState(), tierOnlyInstalled(tier, stampList: stored.set("list")) { state.tierOnly = tier }
    if state.rebuildReason != nil && !state.restoreBlob && !state.levelPlan.isPutBack {
        state.duePlan = RebuildPlan(kind: currentRebuildMode() == .oneStep ? .oneStep : state.restDue ? .rest : RebuildPlanKind(currentRebuildMode()),
                                    quality: shaderQuality())
        state.resume = readResumePoint(plan: state.duePlan!, now: now, stored: stored)
    }
    if !forceRebuild && !state.restoreBlob && !state.levelPlan.isPutBack && (state.rebuildReason != nil || state.updateDue != nil),
       case let memory = FailureMemory.read(failuresFile), case let key = failureKey(now),
       let entry = memory.entry(key), !memory.allowsAutomaticTry(key, now: Date()) {
        state.heldBack = heldBackText(entry)
    }
    return state
}

/// Where a stopped rebuild of `plan` will go on (resumePoint, Incremental.swift), read without changing anything: the
/// text of caches/resume/steps.txt, file sizes and existence in that folder, the Metal library size, the tier state.
/// Never RebuildSteps.init here: it logs and removes a folder of another stamp. The rebuild's stamp is the stamp of now
/// with the list "-" (what the rebuild writes after its export, unless the export finds changed game files: then the
/// kept steps are dropped and the window's fraction is rebased, MonotonicFraction).
func readResumePoint(plan: RebuildPlan, now: Stamp, stored: Stamp?) -> ResumePoint? {
    guard let kept = KeptSteps.parse(try? String(contentsOf: resumeFolder.appendingPathComponent("steps.txt"), encoding: .utf8)) else { return nil }
    let work = resumeFolder.appendingPathComponent("invoker")
    let checks = ResumeChecks(
        wantRest: rebuildWantsRest(installed: readTierState(), stampList: stored?.set("list"), sameLevel: stored?.set("quality") == String(plan.quality)),
        derived: ["invoker.foz", "groups.tsv", "set.txt"].allSatisfy { fm.fileExists(atPath: work.appendingPathComponent($0).path) },
        replayCache: fileSize(resumeFolder.appendingPathComponent("shaders.cache.blob")) > 0,
        tierCache: fileSize(resumeFolder.appendingPathComponent("tier.blob")) > 0)
    return resumePoint(kept, stamp: now.with(\.set, "list", "-").text, metalNow: metalLibraryBytes(), plan: plan, checks: checks)
}

/// cachetool check: exit 0 the blob matches this GPU and MoltenVK, 1 it does not; anything else is an error of
/// the check itself (logged; not a reason to rebuild for 45 minutes).
func blobMismatch() -> String? {
    let check = run(helper("cachetool").path, ["check", liveBlob.path], environment: ["DYLD_LIBRARY_PATH": gameBin.path])
    if check.status == 1 { return "shader cache does not match this GPU / macOS" }
    if check.status != 0 { log("cachetool check failed: " + check.output.suffix(300)); return "Radeon cache check failed (see launcher.log)" }
    return nil
}

// MARK: - First start after a rebuild

/// When the game opens a pipeline cache it has not loaded before, MoltenVK compiles every MSL
/// entry into a Metal library, one after another (about 35 ms each). The game reuses only
/// libraries it compiled itself, so no helper can do this for it (docs/FINDINGS.md, "First start
/// after a rebuild"). It stores them in Apple's cache file libraries.data, which grows during that
/// first start by about as much as the rebuild made it grow (measured: 180.5 against 180.6 MB, and
/// the growth follows the compile count within 6 %). That growth is the progress shown meanwhile.
let firstStartFile = dataDir.appendingPathComponent("caches/first-start.txt")

/// Total size of Apple's Metal library cache files for Dota.
func metalLibraryBytes() -> Int {
    guard let files = fm.enumerator(at: metalCache, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
    var total = 0
    for case let file as URL in files where file.lastPathComponent == "libraries.data" { total += fileSize(file) }
    return total
}

/// Bytes the game's next start is expected to add to the library cache, if a first start is pending.
func pendingFirstStart() -> Int? {
    guard let text = try? String(contentsOf: firstStartFile, encoding: .utf8),
          let value = text.split(separator: "=").last.flatMap({ Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }),
          value > 0 else { return nil }
    return value
}

func setPendingFirstStart(_ bytes: Int?) {
    if let bytes = bytes, bytes > 0 {
        try? fm.createDirectory(at: firstStartFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? "expected_library_bytes=\(bytes)\n".write(to: firstStartFile, atomically: true, encoding: .utf8)
    } else {
        try? fm.removeItem(at: firstStartFile)
    }
}

// MARK: - Rebuild (game closed)

/// What a rebuild is doing, for the window and the command line.
enum RebuildProgress {
    /// a step without measurable progress
    case preparing(String)
    /// the replay: pipelines compiled so far, of about `total`
    case replaying(compiled: Int, total: Int, note: String)
    /// a step of the work begins, with what an earlier run kept (Invoker.swift, Update.swift, rebuildCaches; the window's
    /// overall bar, percent and Dock bar, and the note of what a resumed rebuild goes on from: RebuildTracker,
    /// Incremental.swift)
    case step(RebuildStepStart)
}

/// Puts back the caches kept for the shader quality video.txt names (putBackLevel, Update.swift), or the kept blob
/// when only that changed, or rebuilds both caches from the game files (Invoker.swift) and installs them. The replay runs from a helper with Dota's bundle identifier, which also fills
/// Apple's Metal cache for Dota. Returns nil on success, otherwise what went wrong; `lastDueWork` says what ran.
func rebuildCaches(state: CacheState, afterGame: Bool = false, progress: @escaping (RebuildProgress) -> Void) -> String? {
    guard state.gameFound else { return "Dota 2 was not found" }
    if mergeStore.pending { return undoCacheMerge() }
    if case .putBack(let level) = state.levelPlan, !isRunning("dota2") {
        lastDueWork = .putBack
        reportStep(progress, RebuildPlan(kind: .putBack, quality: level), .export, nil) // the window's bar (reporting only)
        progress(.preparing("Putting back the shader caches built earlier for these video settings..."))
        if let failure = putBackLevel(level, progress: progress) {
            if failure != "changed" { return failure }
            // something they depend on changed after all (the export at this level differs): rebuild
            lastDueWork = .rebuild
            if let reason = invokerUnavailable() { return "cannot rebuild: \(reason)" }
            return rebuildWithInvoker(progress: progress)
        }
        return nil
    }
    guard !isRunning("dota2") else { return "Quit Dota 2 first." }
    let blob = state.restoreBlob
    lastDueWork = blob ? .blob : .rebuild
    if blob {
        reportStep(progress, RebuildPlan(kind: .blob, quality: shaderQuality()), .putBack, nil) // the window's bar (reporting only)
        if afterGame { return mergeAfterGame(progress: progress) }
        progress(.preparing("Putting back the shader cache the last rebuild installed..."))
        if let failure = placeBlob(installedBlobCopy) { return failure }
        log("rebuild: the blob had changed since the rebuild; put back from the kept copy")
        return nil
    }
    if let reason = invokerUnavailable() { return "cannot rebuild: \(reason)" }
    return rebuildWithInvoker(progress: progress)
}

// Enumerate using the exact game library. The replayer also validates IDs in its own process,
// so a change in device order between processes fails closed.
func radeonIndex(report: Bool = false) -> Int? {
    let probe = run(helper("cachetool").path, ["device"], environment: ["DYLD_LIBRARY_PATH": gameBin.path])
    let lines = probe.output.split(whereSeparator: \.isNewline)
    guard probe.status == 0, let row = lines.first(where: { $0.hasPrefix("device-index=") }),
          let index = Int(row.dropFirst("device-index=".count)), index >= 0 else {
        log("Radeon detection failed: " + probe.output.suffix(400))
        return nil
    }
    if report {
        for line in lines where line.hasPrefix("GPU[") || line.hasPrefix("device:") || line == row {
            log(String(line))
        }
    }
    return index
}

/// One run of the replay helper (Fossilize) over `database` into the pipeline cache `cache`, with the game's
/// MoltenVK. MoltenVK's activity log prints one "Compile MTLFunctions into a pipeline" line per compiled
/// pipeline; `compiled` gets the running count. The game compresses cached shaders with LZ4 (3), so the
/// replay does the same and the file has the same form. `extra` adds arguments (a pass's whitelist) and
/// `readOnly` keeps the cache file as it is (FOSSILIZE_PIPELINE_CACHE_READONLY, patches/).
func runReplay(_ replayer: URL, database: URL, cache: URL, extra: [String] = [], readOnly: Bool = false,
               compiled: @escaping (Int) -> Void) -> (status: Int32, compiled: Int, failedPipelines: Int, failedLibraries: Int) {
    var env = ["DYLD_LIBRARY_PATH": gameBin.path, "MVK_CONFIG_SHADER_COMPRESSION_ALGORITHM": "3",
               "MVK_CONFIG_PERFORMANCE_TRACKING": "1", "MVK_CONFIG_ACTIVITY_PERFORMANCE_LOGGING_STYLE": "1"]
    if readOnly { env["FOSSILIZE_PIPELINE_CACHE_READONLY"] = "1" }
    let counter = MarkerCounter(["Compile MTLFunctions into a pipeline", "Failed to create graphics pipeline", "Shader library compile failed"])
    guard let index = radeonIndex() else { return (3, 0, 0, 0) }
    let lock = NSLock()
    let result = run(replayer.path, [database.path, "--device-index", String(index), "--on-disk-pipeline-cache", cache.path] + extra + ["--num-threads", "8"],
                     environment: env, work: true, keepOutput: false) { text in
        lock.lock(); counter.feed(text); let count = counter.counts[0]; lock.unlock()
        compiled(count)
    }
    lock.lock(); defer { lock.unlock() }
    return (result.status, counter.counts[0], counter.counts[1], counter.counts[2])
}

/// Puts `source` in place of the live blob atomically: a copy next to it, then rename(2), so the game never
/// sees a half-written blob (a truncated blob fails MoltenVK's cache load; damaged bytes can abort it).
func placeBlob(_ source: URL) -> String? {
    let checked = run(helper("cachetool").path, ["check", source.path], environment: ["DYLD_LIBRARY_PATH": gameBin.path])
    guard checked.status == 0 else {
        log("install rejected: " + checked.output.suffix(400))
        return "Cache does not match the Radeon Pro 5500M and the game's MoltenVK."
    }
    guard !isRunning("dota2") else { return "Dota 2 was started during the cache check" }
    let staging = liveCacheDir.appendingPathComponent("shaders.cache.blob.new")
    try? fm.removeItem(at: staging)
    do { try fm.copyItem(at: source, to: staging) } catch { return "could not install the shader cache: \(error.localizedDescription)" }
    guard fileSize(staging) == fileSize(source), !isRunning("dota2"), rename(staging.path, liveBlob.path) == 0 else {
        try? fm.removeItem(at: staging)
        return "could not install the shader cache (copy or rename failed)"
    }
    return nil
}

func installedBlobHash() -> String? {
    (try? String(contentsOf: blobHashFile, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
}

func sameVolume(_ a: URL, _ b: URL) -> Bool {
    let va = try? a.resourceValues(forKeys: [.volumeIdentifierKey]).volumeIdentifier as? NSObject
    let vb = try? b.resourceValues(forKeys: [.volumeIdentifierKey]).volumeIdentifier as? NSObject
    return va != nil && va == vb
}

/// Installs a rebuilt pipeline cache and writes `stamp`, then compiles the game's first-start libraries
/// (primeGameLibraries). Only when that fails do the new libraries make the game's next start compile
/// them once (recorded for the first-start progress). Refuses while the game runs or the work was stopped.
/// `beforeStamp` writes the installed list (Update.swift): after the cache file, before the stamp, which is the commit.
func installRebuiltCache(_ output: URL, stamp: String, librariesBefore: Int, progress: ((RebuildProgress) -> Void)? = nil,
                         beforeStamp: (() -> String?)? = nil) -> String? {
    guard !Work.stopped else { return "stopped" }
    guard !isRunning("dota2") else { return "Dota 2 was started; the new caches were not installed (they are kept for the next rebuild)" }
    // Keep the pair that was installed (if any) in caches/previous, and once the game's own pair from before the
    // app's first rebuild in caches/original (a blob that is not the one the app installed); then replace the blob.
    // The index file next to it (shaders.cache) is the game's own and stays as it is.
    let previous = dataDir.appendingPathComponent("caches/previous")
    // the file steps as one, from the copies to the stamp (Work.fileStep)
    let failure: String? = Work.fileStep {
        // the old blob is hashed only while the game's original pair is not kept yet (once; the new one is hashed below)
        let keepOriginal = !fm.fileExists(atPath: originalCacheDir.appendingPathComponent("shaders.cache.blob").path)
            && fm.fileExists(atPath: liveBlob.path) && sha16(liveBlob) != installedBlobHash()
        do {
            for folder in keepOriginal ? [previous, originalCacheDir] : [previous] {
                try fm.createDirectory(at: folder, withIntermediateDirectories: true)
                for name in ["shaders.cache", "shaders.cache.blob"] {
                    let source = liveCacheDir.appendingPathComponent(name)
                    guard fm.fileExists(atPath: source.path) else { continue }
                    try? fm.removeItem(at: folder.appendingPathComponent(name))
                    try fm.copyItem(at: source, to: folder.appendingPathComponent(name))
                }
            }
            try fm.createDirectory(at: liveCacheDir, withIntermediateDirectories: true)
        } catch { return "could not install the rebuilt cache: \(error.localizedDescription)" }
        if let failure = placeBlob(output) { return failure }
        // the hash and a clone of what was installed (Core.swift, blobHashFile), then the stamp
        try? fm.removeItem(at: installedBlobCopy)
        if sameVolume(liveBlob, installedBlobCopy.deletingLastPathComponent()) { try? fm.copyItem(at: liveBlob, to: installedBlobCopy) }
        do {
            try sha16(liveBlob).write(to: blobHashFile, atomically: true, encoding: .utf8)
            if let failure = beforeStamp?() { return failure }
            try stamp.write(to: stampFile, atomically: true, encoding: .utf8)
        } catch { return "could not install the rebuilt cache: \(error.localizedDescription)" }
        return nil
    }
    if let failure = failure { return failure }
    // Do the game's first-start compile now, with the game closed (see primeGameLibraries).
    progress?(.preparing("Checking the shaders for the game's first start..."))
    if primeGameLibraries() {
        setPendingFirstStart(nil)
        log("rebuild: library cache grew by \(metalLibraryBytes() - librariesBefore) bytes; game's first start primed")
        return nil
    }
    // New shaders reached Apple's cache: the game's next start compiles them once (see above).
    // A rebuild of unchanged shaders adds nothing and leaves an earlier pending value as it is.
    let grown = metalLibraryBytes() - librariesBefore
    if grown > 1_000_000 { setPendingFirstStart(grown + (pendingFirstStart() ?? 0)) }
    log("rebuild: library cache grew by \(grown) bytes; first start pending: \(pendingFirstStart().map { "\($0) bytes" } ?? "no")")
    return nil
}

// MARK: - The game's first start, done by the rebuild

/// Apple's Metal library cache (in the folder of the requester's bundle identifier) keys each entry by
/// the request and by two lengths of the requesting executable: its whole path and its file name, not
/// their content or the code signature (docs/FINDINGS.md, 2026-11-24: a tool outside the install with
/// both lengths equal to the game's filled the entries the game's next start read; that start took
/// 15 s instead of about 470 s; the replay helper and a cache load share entries when both lengths
/// match). This copies `source` into a bundle with Dota's identifier whose executable has a file name
/// as long as the game's ("dota2") and a path exactly as long as the game's, under the app's data
/// folder (or, when that folder's path is too long, in a folder of this user's only, mode 0700, under
/// /private/tmp), and returns the executable.
/// `tag` keeps copies of different tools apart. Lengths are counted in bytes of the real paths (UTF-8;
/// whether the key counts bytes or characters is not checked for non-ASCII paths).
func gameLengthExecutable(copying source: URL, tag: String) -> URL? {
    let gamePath = realPath(gameBinary)
    let target = gamePath.utf8.count
    let nameLength = (gamePath as NSString).lastPathComponent.utf8.count
    // a name of the game's length that is not "dota2" (pgrep -x dota2 must not see the helpers)
    let name = String(String(repeating: tag, count: nameLength).prefix(nameLength))
    let tail = "/x.app/Contents/MacOS/" + name
    for base in [dataDir.appendingPathComponent("samelength-\(tag)"), privateTempFolder()?.appendingPathComponent(tag)].compactMap({ $0 }) {
        try? fm.removeItem(at: base)  // a folder left from another length
        guard (try? fm.createDirectory(at: base, withIntermediateDirectories: true)) != nil else { continue }
        let root = realPath(base)
        var pad = target - root.utf8.count - 1 - tail.utf8.count
        guard pad >= 1 else { continue }
        // the padding as folder names of at most 200 bytes, joined by "/" (each "/" counts too)
        var parts: [String] = []
        while pad > 201 { parts.append(String(repeating: "p", count: 200)); pad -= 201 }
        parts.append(String(repeating: "p", count: pad))
        let bundle = URL(fileURLWithPath: root + "/" + parts.joined(separator: "/") + "/x.app")
        let exe = bundle.appendingPathComponent("Contents/MacOS/" + name)
        let plist = """
            <?xml version="1.0" encoding="UTF-8"?>
            <plist version="1.0"><dict><key>CFBundleExecutable</key><string>\(name)</string>\
            <key>CFBundleIdentifier</key><string>com.valvesoftware.dota2</string>\
            <key>CFBundlePackageType</key><string>APPL</string></dict></plist>
            """
        do {
            try fm.createDirectory(at: exe.deletingLastPathComponent(), withIntermediateDirectories: true)
            try plist.write(to: bundle.appendingPathComponent("Contents/Info.plist"), atomically: true, encoding: .utf8)
            try fm.copyItem(at: source, to: exe)
        } catch { log("same-length copy: \(error.localizedDescription)"); continue }
        guard realPath(exe).utf8.count == target else { log("same-length copy: path length \(realPath(exe).utf8.count), game \(target)"); continue }
        return exe
    }
    return nil
}

/// /private/tmp/dota-2-launcher-intel-<uid>, created with mode 0700 and used only when it is a real folder of this user's
/// (not a link, no one else's), so no other account can swap the executables placed in it.
func privateTempFolder() -> URL? {
    let path = "/private/tmp/dota-2-launcher-intel-\(getuid())"
    _ = mkdir(path, 0o700)
    var info = stat()
    guard lstat(path, &info) == 0, (info.st_mode & S_IFMT) == S_IFDIR, info.st_uid == getuid(), (info.st_mode & 0o077) == 0 else {
        log("same-length copy: \(path) is not a private folder of this user; not used")
        return nil
    }
    return URL(fileURLWithPath: path)
}

/// Loads the installed blob from a same-length copy of cachetool, so every MSL entry the replay did not
/// already file under the game's key is compiled into it. After a same-length replay this finds them
/// all and takes seconds (a check); otherwise it does the compile. True when it ran to the end.
func primeGameLibraries() -> Bool {
    guard !isRunning("dota2") else { log("prime: Dota 2 is running"); return false }
    guard let exe = gameLengthExecutable(copying: helper("cachetool"), tag: "c") else { log("prime: no path of the game's length could be made"); return false }
    let start = Date()
    let result = run(exe.path, ["prime", liveBlob.path], environment: [
        "DYLD_LIBRARY_PATH": gameBin.path, "MVK_CONFIG_SHADER_COMPRESSION_ALGORITHM": "3",
    ], work: true)
    log("prime: exit \(result.status) in \(Int(Date().timeIntervalSince(start))) s (path length \(realPath(exe).utf8.count))")
    return result.status == 0
}

// MARK: - The ValveResourceFormat CLI (reads the game files)

/// Runs the bundled ValveResourceFormat CLI sandboxed: no network, writes only into `out` (a new
/// temporary folder; its "home" subfolder is the tool's home). `variables` are extra environment
/// entries, for example the VcsExport.dll startup hook and its settings. Returns the exit status and what it printed.
func runVRF(out: URL, _ variables: [String], _ arguments: [String]) -> (status: Int32, output: String) {
    try? fm.createDirectory(at: out.appendingPathComponent("home"), withIntermediateDirectories: true)
    let outPath = realPath(out), home = outPath + "/home"
    let profile = "(version 1) (allow default) (deny network-outbound) (deny file-write*) (allow file-write* (subpath (param \"OUTPUT\"))) (allow file-write* (literal \"/dev/null\"))"
    let base = ["PATH=/usr/bin:/bin", "LANG=C", "HOME=\(home)", "TMPDIR=\(home)", "DOTNET_BUNDLE_EXTRACT_BASE_DIR=\(home)", "DOTNET_EnableDiagnostics=0"]
    return run("/usr/bin/sandbox-exec", ["-D", "OUTPUT=\(outPath)", "-p", profile, "/usr/bin/env", "-i"] + base + variables + [vrfTool.path] + arguments,
               work: true)
}

/// The game's shader packages, read in place by VcsExport.dll (VCS_PACKAGES).
func shaderPackages() -> String {
    ["dota", "core"].map { game.appendingPathComponent("\($0)/shaders_vulkan_dir.vpk").path }.joined(separator: ";")
}
