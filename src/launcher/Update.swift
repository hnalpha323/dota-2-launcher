// The incremental rebuild in the app (docs/incremental-rebuild.md): the stamp of now, the update check after a Dota
// update (level 1: the export's manifest unchanged, stamp only; level 2: the derived list has no new pipeline, list
// and stamp only; level 3: the delta replay, off (`deltaEnabled`); passed test V1, off until a real
// Dota update is checked as test V5), the failure memory,
// the staleness signal and the single-instance lock. The decisions themselves are in Incremental.swift.
import Cocoa
import CryptoKit

let installedSetFile = dataDir.appendingPathComponent("caches/installed-set.txt")
let installedModulesFile = dataDir.appendingPathComponent("caches/installed-modules.txt")
let failuresFile = dataDir.appendingPathComponent("caches/failures.txt")
let quarantineFile = dataDir.appendingPathComponent("caches/quarantine.txt")
let updatesFile = dataDir.appendingPathComponent("caches/updates.tsv")
let stalenessFile = dataDir.appendingPathComponent("caches/staleness.txt")
let rebuildLockFile = dataDir.appendingPathComponent("caches/rebuild.lock")
/// The update check's derivation (level 2), removed when the check ends.
let checkDir = dataDir.appendingPathComponent("caches/check")
/// The engine table's baseline (src/invoker-engine-known.txt).
let engineKnownFile = Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/invoker-engine-known.txt")
/// Level 3, the delta replay. OFF. Test V1 (2026-11-25, docs/incremental-rebuild.md "V1 result") showed that
/// spread passes over the new pipelines file the same Apple Metal cache entries as a full rebuild; it stays off until a
/// real Dota update has been checked as test V5. Until then a list with new pipelines means a full rebuild.
let deltaEnabled = false
let rendererLibraries = ["librendersystemvulkan.dylib", "libscenesystem.dylib"]

// MARK: - The stamp of now

/// sha16 over the size and modification time of `files` (missing ones count as missing), and extra names.
func statDigest(_ files: [URL], names: [String] = []) -> String {
    var text = ""
    for f in files {
        let a = try? fm.attributesOfItem(atPath: f.path)
        let size = (a?[.size] as? NSNumber)?.intValue ?? -1
        let time = (a?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? -1
        text += "\(f.lastPathComponent) \(size) \(Int(time))\n"
    }
    return sha16(text: text + names.joined(separator: "\n"))
}

/// The package directories the export reads and the map packages (their names and size/time): the hint that the
/// game files may have changed.
func packageDigest() -> String {
    var files = ["dota", "core"].flatMap { p in ["shaders_vulkan_dir.vpk", "pak01_dir.vpk"].map { game.appendingPathComponent("\(p)/\($0)") } }
    files += mapPackages().split(separator: ";").map { URL(fileURLWithPath: String($0)) }
    return statDigest(files, names: files.map(\.lastPathComponent))
}

func gamePathLengths() -> String {
    let path = realPath(gameBinary)
    return "\(path.utf8.count),\((path as NSString).lastPathComponent.utf8.count)"
}

/// The stamp the caches would have if they were built now from the export on disk. `list` is the installed list's
/// digest to carry (the list is only known after a derivation). `quality`: the level (video.txt's by default; the
/// table digest and the rules version are per level).
func currentStamp(macos: String, list: String?, quality: Int = shaderQuality()) -> Stamp {
    var s = Stamp()
    let table = (try? String(contentsOf: invokerConventions, encoding: .utf8)).map { engineTableDigest($0, quality: quality) } ?? "missing"
    s.env = [("macos", macos), ("moltenvk", sha16(moltenVK)), ("pathlen", gamePathLengths()), ("layout", String(rebuildLayoutVersion)),
             ("conventions", table), ("invoker", String(invokerVersion(quality: quality)))]
    s.set = [("export", sha16(invokerManifest)), ("quality", String(quality)), ("list", list ?? "-")]
    s.hint = [("build", gameBuild()), ("dirs", packageDigest()),
              ("renderer", statDigest(rendererLibraries.map { gameBin.appendingPathComponent($0) }))]
    return s
}

func storedStamp() -> Stamp? { Stamp.parse(try? String(contentsOf: stampFile, encoding: .utf8)) }

/// The failure memory's key: the env part, the app version and the inputs (export manifest, quality, build and package
/// directories). Equal inputs derive the same list, and the inputs are known at launch without a derivation.
func failureKey(_ s: Stamp) -> String {
    sha16(text: "\(s.env.map { "\($0.key)=\($0.value)" }.joined(separator: " ")) app=\(appVersion) export=\(s.set("export") ?? "") " +
          "quality=\(s.set("quality") ?? "") build=\(s.hint("build") ?? "") dirs=\(s.hint("dirs") ?? "")")
}

/// The header of the installed list (its first lines only; the file is about 32 MB at quality 0).
func installedSetHeader(_ file: URL = installedSetFile) -> [String: String] {
    guard let h = FileHandle(forReadingAtPath: file.path) else { return [:] }
    defer { try? h.close() }
    let head = String(decoding: h.readData(ofLength: 4096), as: UTF8.self)
    var out: [String: String] = [:]
    for line in head.split(separator: "\n").prefix(2) where line.hasPrefix("# ") && !line.hasPrefix("# dota-2-launcher") {
        for token in line.dropFirst(2).split(separator: " ") {
            if let eq = token.firstIndex(of: "=") { out[String(token[..<eq])] = String(token[token.index(after: eq)...]) }
        }
    }
    return out
}

// MARK: - Shader quality levels (Incremental.swift, "Shader quality levels")

/// The caches kept for another shader quality: the files of an installed level, under their usual names.
func parkedDir(_ quality: Int) -> URL { dataDir.appendingPathComponent("caches/quality\(quality)") }
let levelFiles: [(name: String, live: URL)] = [("installed.blob", installedBlobCopy), ("blob.sha", blobHashFile),
    ("installed-set.txt", installedSetFile), ("installed-modules.txt", installedModulesFile), ("stamp.txt", stampFile)]

/// The tier state kept with a level (optional: a level built in one step has none), restored at its put-back.
let parkedTierStateName = "tier-state.txt"

func parkedStamp(_ quality: Int) -> Stamp? {
    Stamp.parse(try? String(contentsOf: parkedDir(quality).appendingPathComponent("stamp.txt"), encoding: .utf8))
}

/// The levels whose caches are kept aside, with their size on disk, Apple's Metal folder included ("1 (2712 MB)"; "first
/// part" for a kept first tier; "no copy of Apple's cache" for a level kept by an older version; "-" for none).
func keptLevelsText() -> String {
    let caches = dataDir.appendingPathComponent("caches")
    let names = ((try? fm.contentsOfDirectory(atPath: caches.path)) ?? []).filter { $0.hasPrefix("quality") && Int($0.dropFirst(7)) != nil }.sorted()
    if names.isEmpty { return "-" }
    return names.map { name -> String in
        let dir = caches.appendingPathComponent(name)
        let metal = dir.appendingPathComponent("metal")
        let bytes = levelFiles.reduce(0) { $0 + fileSize(dir.appendingPathComponent($1.name)) } + folderBytes(metal)
        let tier = keptTierState(TierState.parse(try? String(contentsOf: dir.appendingPathComponent(parkedTierStateName), encoding: .utf8)),
                                 stampList: parkedStamp(Int(name.dropFirst(7)) ?? -1)?.set("list"))
        let notes = [tier?.stage == .tier ? "first part" : nil, fm.fileExists(atPath: metal.path) ? nil : "no copy of Apple's cache"].compactMap { $0 }
        return "\(name.dropFirst(7)) (\(bytes / 1_000_000) MB\(notes.isEmpty ? "" : ", " + notes.joined(separator: ", ")))"
    }.joined(separator: ", ")
}

/// What video.txt's level means for the installed caches (costs a hash of the kept cache file only after a change).
func currentLevelPlan(stored: Stamp, now: Stamp) -> LevelPlan {
    guard let want = now.set("quality").flatMap({ Int($0) }), want != stored.set("quality").flatMap({ Int($0) }) else { return .same }
    let dir = parkedDir(want)
    let parked = parkedStamp(want)
    let intact = parked != nil && (try? String(contentsOf: dir.appendingPathComponent("blob.sha"), encoding: .utf8))?
        .trimmingCharacters(in: .whitespacesAndNewlines) == sha16(dir.appendingPathComponent("installed.blob"))
    let metal = Int(installedSetHeader(dir.appendingPathComponent("installed-set.txt"))["metal_bytes"] ?? "") ?? 0
    return levelPlan(stored: stored, now: now, parked: parked, parkedIntact: intact, metalNow: metalLibraryBytes(), parkedMetal: metal,
                     parkedHasMetalCache: fm.fileExists(atPath: dir.appendingPathComponent("metal").path))
}

/// Before caches for another level are installed: keeps the installed level's files in caches/quality<n> (APFS clones
/// of the cache file share its blocks with caches/previous). Only a level with an intact kept cache file and a list
/// can be put back later; otherwise nothing is kept. A first tier is kept too, with its tier state (since 2026-11-26 it is
/// the default install, so refusing it would turn every settings flip into a rebuild). `stagedMetal`: also move in the copy of Apple's Metal cache the
/// rebuild took before its first replay (stageInstalledMetal) when it belongs to these caches, and remove the staged
/// copy in every case (the put-back handles the Metal folder itself). Returns whether the level was kept.
@discardableResult
func parkInstalledLevel(_ stored: Stamp?, stagedMetal: Bool = true) -> Bool {
    Work.fileStep { parkInstalledLevelFiles(stored, stagedMetal: stagedMetal) } // one file step (Work.fileStep)
}

private func parkInstalledLevelFiles(_ stored: Stamp?, stagedMetal: Bool) -> Bool {
    defer { if stagedMetal { removeStagedMetal("used or not needed once the installed level is kept or replaced") } }
    guard let s = stored, !s.legacy, let q = s.set("quality").flatMap({ Int($0) }), let list = s.set("list"), list != "-",
          installedBlobHash() != nil, let blob = deltaBase() else { return false }
    // `blob`: the kept clone, or the game's file itself when it is still what was installed (no clone is kept when the
    // game is on another volume than the app's data, Core.swift installCache)
    let tier = keptTierState(readTierState(), stampList: list) // the state of these caches (a first tier, or the full set)
    let dir = parkedDir(q)
    // these caches were kept already (an install refused after the park and tried again): the Metal folder kept then is
    // theirs and the staged copy is gone (moved into it), so it stays
    let earlierMetal = dataDir.appendingPathComponent("caches/quality-metal-earlier")
    try? fm.removeItem(at: earlierMetal)
    let keepEarlier = parkedStamp(q) == s && (try? fm.moveItem(at: dir.appendingPathComponent("metal"), to: earlierMetal)) != nil
    defer { try? fm.removeItem(at: earlierMetal) }
    try? fm.removeItem(at: dir)
    do {
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        // the tier state before the files (the stamp is the last of them: a level with a stamp is whole)
        if let t = tier { try t.text.write(to: dir.appendingPathComponent(parkedTierStateName), atomically: true, encoding: .utf8) }
        for f in levelFiles { try fm.copyItem(at: f.name == "installed.blob" ? blob : f.live, to: dir.appendingPathComponent(f.name)) }
        log("quality: kept the caches of shader quality \(q) in \(dir.lastPathComponent)" +
            (tier?.stage == .tier ? " (the first part, \(tier!.tier) of \(tier!.full) pipelines)" : ""))
    } catch {
        try? fm.removeItem(at: dir)
        log("quality: could not keep the caches of shader quality \(q): \(error.localizedDescription)")
        return false
    }
    if keepEarlier, (try? fm.moveItem(at: earlierMetal, to: dir.appendingPathComponent("metal"))) != nil {
        log("quality: kept Apple's Metal cache of shader quality \(q) as it was kept before")
    } else if stagedMetal {
        if stagedMetalValid(staged: stagedMetalStamp(), installed: s),
           (try? fm.moveItem(at: stagedMetalDir.appendingPathComponent("metal"), to: dir.appendingPathComponent("metal"))) != nil {
            log("quality: kept Apple's Metal cache of shader quality \(q) as it was before this rebuild")
        } else {
            log("quality: no copy of Apple's Metal cache of shader quality \(q) from before this rebuild; putting the level back later recompiles what Apple's cache lost")
        }
    }
    return true
}

// MARK: - Apple's Metal cache kept with a level (Incremental.swift, "Apple's Metal cache kept with a level")

/// The copy of Apple's Metal cache folder a rebuild for another level takes before it writes into it: metal/ and the
/// installed stamp it belongs to (stamp.txt).
let stagedMetalDir = dataDir.appendingPathComponent("caches/quality-metal")

func stagedMetalStamp() -> Stamp? {
    Stamp.parse(try? String(contentsOf: stagedMetalDir.appendingPathComponent("stamp.txt"), encoding: .utf8))
}

func removeStagedMetal(_ why: String) {
    guard fm.fileExists(atPath: stagedMetalDir.path) else { return }
    try? fm.removeItem(at: stagedMetalDir)
    log("quality: removed the copy of Apple's Metal cache (\(why))")
}

/// Before a rebuild's first replay (Invoker.swift): when it builds another level than the installed one, copies Apple's
/// Metal cache folder of the installed level. Once per installed level: a resumed rebuild keeps the copy it took and
/// never copies a folder its replays already wrote into (the kept steps record "metal-staged" before the first replay).
func stageInstalledMetal(target: Stamp, steps: RebuildSteps) {
    let installed = storedStamp()
    let started = metalWritingSteps.contains { steps.value($0) != nil }
    let plan = metalStagingPlan(installed: installed, target: target, staged: stagedMetalStamp(),
                                stagedExists: fm.fileExists(atPath: stagedMetalDir.path), replayStarted: started)
    if plan.discard { removeStagedMetal("it belongs to other caches than the installed ones") }
    if plan.stage, let s = installed {
        let partial = dataDir.appendingPathComponent("caches/quality-metal.partial")
        try? fm.removeItem(at: partial)
        if !fm.fileExists(atPath: metalCache.path) {
            log("quality: Apple's Metal cache folder is missing; nothing to keep with shader quality \(s.set("quality") ?? "?")")
        } else if cloneFolder(metalCache, to: partial.appendingPathComponent("metal")),
                  (try? s.text.write(to: partial.appendingPathComponent("stamp.txt"), atomically: true, encoding: .utf8)) != nil,
                  (try? fm.moveItem(at: partial, to: stagedMetalDir)) != nil {
            log("quality: copied Apple's Metal cache of shader quality \(s.set("quality") ?? "?") (\(folderBytes(stagedMetalDir) / 1_000_000) MB) " +
                "before building shader quality \(target.set("quality") ?? "?")")
        } else {
            try? fm.removeItem(at: partial)
            log("quality: could not copy Apple's Metal cache; the kept level will not have it")
        }
    }
    if steps.value("metal-staged") == nil { steps.finish("metal-staged") }
}

/// After the stamp was written: removes kept levels that can no longer be put back (another macOS, game build, engine
/// table or rules at that level; or the level now installed). The decision is `keepParkedLevel` (Incremental.swift).
func pruneParkedLevels(installed: Stamp) {
    let caches = dataDir.appendingPathComponent("caches")
    let macos = macOSBuild()
    for name in (try? fm.contentsOfDirectory(atPath: caches.path)) ?? [] where name.hasPrefix("quality") {
        guard let q = Int(name.dropFirst("quality".count)) else { continue }
        let kept = parkedStamp(q)
        let keep = kept != nil && keepParkedLevel(kept: kept, installed: installed,
                                                  keptLevelNow: currentStamp(macos: macos, list: nil, quality: q))
        if !keep { try? fm.removeItem(at: caches.appendingPathComponent(name)); log("quality: removed the kept caches of shader quality \(q)") }
    }
    if !stagedMetalValid(staged: stagedMetalStamp(), installed: installed) { removeStagedMetal("it belongs to other caches than the installed ones") }
}

/// Where a put-back holds the kept level while it swaps the files (inside one file step).
let putBackStaging = dataDir.appendingPathComponent("caches/quality-putback")

/// A put-back that never ended (the app was killed, the power went) left the kept level in `putBackStaging`. Called
/// under the single-instance lock before the state is read (runDueWork), so no put-back of this or another copy of the
/// app is running. The swap moves the level's files out in `levelFiles` order after the cache file is placed, the stamp
/// last, then swaps Apple's Metal folder. So: every file still there: nothing was moved, the level goes back to its
/// folder and the next check puts it back; the last ones still there: the moves are finished here (stamp last); none
/// there: only the Metal folder is left to swap. Anything else is not a state the swap leaves: the stamp is removed, so
/// nothing counts as installed and the next check rebuilds. The level that was being left is not kept with Apple's
/// Metal folder here (its number is gone with its stamp): putting it back later recompiles what Apple's cache lost.
func recoverInterruptedPutBack() {
    let staging = putBackStaging
    guard fm.fileExists(atPath: staging.path) else { return }
    let present = levelFiles.filter { fm.fileExists(atPath: staging.appendingPathComponent($0.name).path) }
    if present.count == levelFiles.count {
        if let q = Stamp.parse(try? String(contentsOf: staging.appendingPathComponent("stamp.txt"), encoding: .utf8))?.set("quality").flatMap({ Int($0) }),
           !fm.fileExists(atPath: parkedDir(q).path), (try? fm.moveItem(at: staging, to: parkedDir(q))) != nil {
            log("quality: a put-back did not end; the kept caches of shader quality \(q) are back in their folder")
        } else {
            try? fm.removeItem(at: staging)
            log("quality: removed what an unfinished put-back left")
        }
        return
    }
    func giveUp(_ why: String) {
        try? fm.removeItem(at: stampFile)
        try? fm.removeItem(at: staging)
        log("quality: an unfinished put-back could not be finished (\(why)); the caches read as not installed")
    }
    guard present.map(\.name) == levelFiles.suffix(present.count).map(\.name) else { return giveUp("unexpected files") }
    for f in present {
        try? fm.removeItem(at: f.live)
        do { try fm.moveItem(at: staging.appendingPathComponent(f.name), to: f.live) } catch { return giveUp(error.localizedDescription) }
    }
    let level = storedStamp()?.set("quality").flatMap { Int($0) } ?? -1
    if !present.isEmpty { log("quality: finished the file moves of a put-back that did not end (shader quality \(level))") }
    guard !isRunning("dota2") else { return } // Apple's folder is not swapped under the game: at the next check
    if fm.fileExists(atPath: staging.appendingPathComponent("metal").path) {
        putBackMetal(level, keptMetal: staging.appendingPathComponent("metal"), leftMetal: nil, staged: nil)
    }
    try? fm.removeItem(at: staging)
    removeStagedMetal("the installed caches changed")
}

/// Puts back the caches kept for `level`: the export at that level first (a material re-read, under a minute), which
/// must give the manifest they were built from ("changed" otherwise: the caller rebuilds); then the installed level is
/// kept in turn, the cache file is placed, the list and stamp follow (stamp last), and Apple's library cache is checked
/// for the game's first start as after a rebuild (primeGameLibraries: compiles whatever macOS dropped meanwhile).
func putBackLevel(_ level: Int, progress: @escaping (RebuildProgress) -> Void) -> String? {
    let dir = parkedDir(level)
    guard let parked = parkedStamp(level) else { return "changed" }
    if let failure = updateInvokerExport() { return failure }
    guard sha16(invokerManifest) == parked.set("export") else {
        log("quality: the export at shader quality \(level) differs from the kept caches'; full rebuild")
        try? fm.removeItem(at: dir)
        return "changed"
    }
    if Work.stopped { return "stopped" }
    guard !isRunning("dota2") else { return "Dota 2 was started; the kept caches were not put back" }
    reportStep(progress, RebuildPlan(kind: .putBack, quality: level), .putBack, nil) // the window's bar (reporting only)
    // the file steps as one (Work.fileStep): Skip and Quit wait for them, so the app never ends between them
    let failure: String? = Work.fileStep {
        let stored = storedStamp()
        let staging = putBackStaging
        try? fm.removeItem(at: staging)
        do { try fm.moveItem(at: dir, to: staging) } catch { return "could not put back the kept caches: \(error.localizedDescription)" }
        // the level being left: its files now, its Metal folder after the swap below (nothing has written into it since it
        // was installed: the live folder, or the copy a stopped rebuild for another level took before its first replay)
        let leaving = stored?.set("quality").flatMap { Int($0) }
        let leftKept = parkInstalledLevel(stored, stagedMetal: false)
        if let failure = placeBlob(staging.appendingPathComponent("installed.blob")) { try? fm.moveItem(at: staging, to: dir); return failure }
        // the kept level's tier state (a first tier, the full set, or none: one step), before the stamp like at an install
        let tier = keptTierState(TierState.parse(try? String(contentsOf: staging.appendingPathComponent(parkedTierStateName), encoding: .utf8)),
                                 stampList: parked.set("list"))
        writeTierState(tier)
        var moved: [URL] = []
        do {
            for f in levelFiles {
                try? fm.removeItem(at: f.live)
                try fm.moveItem(at: staging.appendingPathComponent(f.name), to: f.live) // stamp.txt is last: the commit
                moved.append(f.live)
            }
        } catch {
            // half put back: the kept level goes back whole to its folder, and without a stamp the installed caches read as
            // invalid (the cache file is the kept level's now; the next launch rebuilds)
            for (f, live) in zip(levelFiles, moved) { try? fm.moveItem(at: live, to: staging.appendingPathComponent(f.name)) }
            try? fm.removeItem(at: stampFile)
            if (try? fm.moveItem(at: staging, to: dir)) == nil { log("quality: could not restore the kept caches of shader quality \(level)") }
            return "could not put back the kept caches: \(error.localizedDescription)"
        }
        log("quality: put back the caches of shader quality \(level)" + (tier?.stage == .tier ? " (the first part, \(tier!.tier) of \(tier!.full) pipelines)" : ""))
        putBackMetal(level, keptMetal: staging.appendingPathComponent("metal"),
                     leftMetal: leftKept ? leaving.map { parkedDir($0).appendingPathComponent("metal") } : nil,
                     staged: stagedMetalValid(staged: stagedMetalStamp(), installed: stored) ? stagedMetalDir.appendingPathComponent("metal") : nil)
        try? fm.removeItem(at: staging)
        removeStagedMetal("the installed caches changed")
        return nil
    }
    if let failure = failure { return failure }
    progress(.preparing("Checking the shaders for the game's first start..."))
    let before = metalLibraryBytes()
    if !primeGameLibraries() { log("quality: prime did not run; the game's first start compiles what macOS dropped, if anything") }
    else { log("quality: library cache grew by \(metalLibraryBytes() - before) bytes while checking") }
    return nil
}

/// The put-back's Metal step (putBackMetalFolders, Incremental.swift) on Apple's folder for Dota; Dota is closed (checked
/// by putBackLevel).
func putBackMetal(_ level: Int, keptMetal: URL, leftMetal: URL?, staged: URL?) {
    let notes = putBackMetalFolders(live: metalCache, kept: keptMetal, leftTo: leftMetal, staged: staged,
                                    aside: dataDir.appendingPathComponent("caches/quality-metal-left"))
    for n in notes { log("quality: \(n) (shader quality \(level) put back)") }
}

// MARK: - Results that are not failures

/// Stops (Skip, Quit, the game started), another copy holding the lock and nothing due any more are not failures:
/// nothing is remembered.
func isInterruption(_ failure: String) -> Bool {
    failure == "stopped" || failure == nothingDue || failure == otherWorkDue || failure == "Dota 2 is running" || failure.hasPrefix("Dota 2 was started") || failure.hasPrefix("another copy")
}

/// What the window says about a remembered failure (readState asks only while it holds automatic work back).
func heldBackText(_ entry: FailureMemory.Entry) -> String {
    let libraries = entry.note.range(of: "^[0-9]+ shader libraries", options: .regularExpression).map { String(entry.note[$0].prefix { $0.isNumber }) }
    let what = libraries.map { " (\($0) shaders did not compile)" } ?? ""
    if entry.kind == .deterministic {
        return "The last shader rebuild failed\(what). The earlier caches stay in place. The app will not try again until Dota, macOS or the app changes."
    }
    let when = entry.next.map { DateFormatter.localizedString(from: $0, dateStyle: .medium, timeStyle: .short) } ?? "later"
    return "The last shader rebuild failed: \(entry.note). The earlier caches stay in place. The app tries again after \(when)."
}

// MARK: - Staleness

func rendererSHA256() -> [String: String] {
    var out: [String: String] = [:]
    for name in rendererLibraries {
        guard let data = try? Data(contentsOf: gameBin.appendingPathComponent(name), options: .mappedIfSafe) else { continue }
        out[name] = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
    return out
}

/// `caches/staleness.txt`: what the window says about the engine table. `families` is a derivation's report (nil:
/// keep the families of the last one; only the renderer is checked again).
func writeStaleness(families: URL?) -> Staleness {
    let baseline = EngineBaseline.parse((try? String(contentsOf: engineKnownFile, encoding: .utf8)) ?? "")
    var s: Staleness
    if let file = families, let text = try? String(contentsOf: file, encoding: .utf8) {
        s = staleness(FamilyReport.parse(text), baseline: baseline, renderer: rendererSHA256())
    } else {
        s = readStaleness()?.staleness ?? Staleness()
        s.rendererChanged = staleness(FamilyReport(), baseline: baseline, renderer: rendererSHA256()).rendererChanged
    }
    let text = "build=\(gameBuild()) learned=\(baseline.learnedBuild) new_families=\(s.newFamilies.count) new_materials=\(s.newMaterials) " +
        "materials=\(s.materials) renderer_changed=\(s.rendererChanged ? 1 : 0) families=\(s.newFamilies.isEmpty ? "-" : s.newFamilies.joined(separator: ","))\n"
    try? text.write(to: stalenessFile, atomically: true, encoding: .utf8)
    if s.warns() || s.rendererChanged { log("staleness: \(text.trimmingCharacters(in: .newlines))") }
    return s
}

func readStaleness() -> (staleness: Staleness, build: String, learned: String)? {
    guard let text = try? String(contentsOf: stalenessFile, encoding: .utf8) else { return nil }
    var f: [String: String] = [:]
    for token in text.split(whereSeparator: { $0 == " " || $0 == "\n" }) {
        if let eq = token.firstIndex(of: "=") { f[String(token[..<eq])] = String(token[token.index(after: eq)...]) }
    }
    var s = Staleness()
    s.newFamilies = (f["families"] ?? "-") == "-" ? [] : f["families"]!.split(separator: ",").map(String.init)
    s.newMaterials = Int(f["new_materials"] ?? "") ?? 0
    s.materials = Int(f["materials"] ?? "") ?? 0
    s.rendererChanged = f["renderer_changed"] == "1"
    return (s, f["build"] ?? "?", f["learned"] ?? "?")
}

/// The warning line of the window (text only; decision 6), nil below the thresholds.
func stalenessWarning() -> String? {
    guard let s = readStaleness()?.staleness, s.warns() else { return nil }
    return "This Dota update uses \(s.newFamilies.count) kind\(s.newFamilies.count == 1 ? "" : "s") of shaders that this version of the app does not know " +
        "(\(s.newMaterials) materials). New effects may stutter the first time they appear. The built-in engine table may need updating."
}

/// The "Engine table" line of System Info.
func engineTableText() -> String {
    let baseline = EngineBaseline.parse((try? String(contentsOf: engineKnownFile, encoding: .utf8)) ?? "")
    var text = "learned on Dota \(baseline.learnedBuild); this Dota is \(gameBuild())"
    if let s = readStaleness()?.staleness {
        text += "; \(s.newFamilies.count) new shader famil\(s.newFamilies.count == 1 ? "y" : "ies")"
        if s.rendererChanged { text += "; the renderer changed since" }
    }
    return text
}

final class EngineTableFeature: WindowFeature {
    override class func register() {
        WindowRows.add(.systemInfo, group: "", column: .full, order: 20) { context in
            let row = FlippedView(frame: NSRect(x: 0, y: 0, width: context.width, height: 22))
            let label = NSTextField(labelWithString: "Engine table")
            label.frame = NSRect(x: 0, y: 0, width: 110, height: 18)
            let value = NSTextField(labelWithString: engineTableText())
            value.textColor = .secondaryLabelColor
            value.lineBreakMode = .byTruncatingTail
            value.toolTip = value.stringValue
            value.frame = NSRect(x: 110, y: 0, width: context.width - 110, height: 18)
            row.addSubview(label); row.addSubview(value)
            return [row]
        }
    }
}

// MARK: - The update check

/// What the check found, for applying it (`applyUpdate`) or printing it (`--plan`).
struct UpdateFindings {
    var plan: UpdatePlan
    var stored: Stamp
    var now: Stamp
    var current: PipelineSet?       // the derived list (level 2)
    var diff: SetDiff?
    var record = UpdateRecord()
    var modulesNow: Set<String> = []
    var modulesBefore: Set<String> = []
    var familiesFile: URL?
    /// Only the first tier is installed: `current` is the new derivation's first tier (what is compared and installed),
    /// `fullCount` the size of its full set; the tier state is written with the list.
    var tierOnly: TierState?
    var fullCount = 0
}

func readModules(_ url: URL) -> Set<String> {
    let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    return Set(text.split(separator: "\n").compactMap { $0.split(separator: "\t").first.map(String.init) })
}

/// Levels 1 and 2 without installing anything: compares the export on disk (bring it up to date first) with the
/// stamp, and when it changed derives the list into `work` and diffs it with the installed one.
/// `deriving` is called once when the derivation of the list begins (the window's bar).
func findUpdate(stored: Stamp, oldManifest: String?, work: URL, status: (String) -> Void, deriving: () -> Void = {}) -> UpdateFindings {
    let now = currentStamp(macos: macOSBuild(), list: stored.set("list"))
    var f = UpdateFindings(plan: .nothing, stored: stored, now: now)
    f.record.from = stored.hint("build") ?? "?"; f.record.to = now.hint("build") ?? "?"
    if let old = oldManifest, let new = try? String(contentsOf: invokerManifest, encoding: .utf8) {
        let changes = manifestChanges(old: old, new: new)
        f.record.entriesChanged = "SMPGH".map { "\($0)\(changes[$0] ?? 0)" }.joined(separator: ",")
        f.record.shaderFiles = changes["S"] ?? 0
    }
    let envChanges = stored.envChanges(now)
    if !envChanges.isEmpty { f.plan = .full("changed: \(envChanges.joined(separator: ", "))"); return f }
    let setEqual = now.set("export") == stored.set("export") && now.set("quality") == stored.set("quality")
    let haveList = !stored.legacy && stored.set("list") != nil && stored.set("list") != "-" && fm.fileExists(atPath: installedSetFile.path)
    if setEqual && haveList {
        let hintChanges = now.changes(from: stored)
        f.plan = hintChanges.isEmpty ? .nothing : .stampOnly("nothing the rebuild reads changed")
        return f
    }
    // without a list to compare with (a version 1 stamp of other inputs, or no list) the plan is a full rebuild:
    // nothing to derive for it
    if (stored.legacy || !haveList) && !(stored.legacy && setEqual) { f.plan = .full("no installed list to compare with"); return f }
    // level 2: derive the list (no database)
    try? fm.removeItem(at: work)
    try? fm.createDirectory(at: work, withIntermediateDirectories: true)
    deriving()
    status("Checking what the Dota update changed: deriving the pipelines...")
    let set = work.appendingPathComponent("set.txt"), families = work.appendingPathComponent("families.txt")
    // only the first tier installed: derive the new first tier too and compare with it (updateCompareTier), so that
    // the pipelines of the full set that are simply not installed are not new work on every check
    let tierNow = readTierState()
    let tierOnly = !stored.legacy && tierOnlyInstalled(tierNow, stampList: stored.set("list"))
    var tierArgs: [String] = []
    if tierOnly, fm.fileExists(atPath: tierTable.path) { tierArgs = ["--tier", tierTable.path] }
    let started = Date()
    let r = run(synthTool.path, ["derive", invokerExport.path, invokerConventions.path, work.path, "--quality", String(shaderQuality()),
                                 "--set", set.path, "--families", families.path] + tierArgs, work: true)
    log("update check: derivation exit \(r.status) in \(Int(Date().timeIntervalSince(started))) s")
    guard r.status == 0, var current = PipelineSet.read(set) else {
        f.plan = .full(Work.stopped ? "stopped" : "deriving the pipelines failed"); return f
    }
    if tierOnly {
        if let first = updateCompareTier(installed: tierNow, stampList: stored.set("list"), current: current,
                                         tier: TierList.read(work.appendingPathComponent("tier.txt"))) {
            log("update check: only the first tier is installed; comparing with the new first tier (\(first.count) of \(current.count) pipelines)")
            f.tierOnly = tierNow; f.fullCount = current.count
            current = first
        } else {
            log("update check: only the first tier is installed, but the new derivation has no usable first tier; comparing with the full set")
        }
    }
    f.current = current
    f.familiesFile = families
    f.modulesNow = readModules(work.appendingPathComponent("modules.txt"))
    if stored.legacy || !haveList {
        // a version 1 stamp whose inputs are those of today: the installed caches are this list (written once)
        if stored.legacy && setEqual { f.plan = .listOnly("first list for the installed caches"); f.modulesBefore = f.modulesNow }
        else { f.plan = .full("no installed list to compare with") }
        return f
    }
    guard let installed = PipelineSet.read(installedSetFile) else { f.plan = .full("the installed list is unreadable"); return f }
    let quarantined = readQuarantine(quarantineFile, key: failureKey(now))
    let diff = diffSets(installed: installed, current: current, quarantined: quarantined)
    f.diff = diff
    f.modulesBefore = readModules(installedModulesFile)
    let union = f.modulesBefore.union(f.modulesNow)
    f.record.pipelinesNew = diff.newCount; f.record.pipelinesGone = diff.goneCount; f.record.computeNew = diff.newCompute.count
    f.record.modulesNew = f.modulesNow.subtracting(f.modulesBefore).count; f.record.modulesGone = f.modulesBefore.subtracting(f.modulesNow).count
    f.plan = decideAfterDiff(diff, newListCount: current.count, header: installed.header, newModules: f.record.modulesNew,
                             deadModules: union.subtracting(f.modulesNow).count, modules: union.count, deltaEnabled: deltaEnabled)
    return f
}

/// Writes the installed list (and modules) for `set`, then nothing else. The list goes before the stamp.
func installList(_ set: PipelineSet, header: [String: String], modules: Set<String>) -> String? {
    var s = set
    s.header = header
    s.header["pipelines"] = String(set.count)
    s.header["modules"] = String(modules.count)
    do {
        try fm.createDirectory(at: installedSetFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try s.serialized().write(to: installedSetFile, options: .atomic)
        try (modules.sorted().joined(separator: "\n") + "\n").write(to: installedModulesFile, atomically: true, encoding: .utf8)
    } catch { return "could not write the installed list: \(error.localizedDescription)" }
    return nil
}

/// The update check (window, launch option and `--update` alike): runs on the rebuild's thread, under the lock.
func runUpdateCheck(stored: Stamp, progress: @escaping (RebuildProgress) -> Void) -> String? {
    let started = Date()
    // the window's bar (reporting only): with level 3 on, the check may go on into a delta, so its plan is the delta's
    // from the start (a check that ends earlier jumps to the end; one that needs a full rebuild is rebased by the window)
    let plan = RebuildPlan(kind: deltaEnabled ? .delta : .updateCheck, quality: shaderQuality())
    reportStep(progress, plan, .export, nil)
    progress(.preparing("Checking what the Dota update changed..."))
    let oldManifest = try? String(contentsOf: invokerManifest, encoding: .utf8)
    if let failure = updateInvokerExport() { return failure }
    if Work.stopped { return "stopped" }
    let found = findUpdate(stored: stored, oldManifest: oldManifest, work: checkDir, status: { progress(.preparing($0)) },
                           deriving: { reportStep(progress, plan, .checkDerive, nil) })
    defer { try? fm.removeItem(at: checkDir) } // about 150 MB; a delta derives again with its database
    var record = found.record
    record.blobBefore = fileSize(liveBlob)
    log("update \(record.from) -> \(record.to): \(found.plan.summary)")
    func finish(_ level: String) {
        record.level = level
        record.seconds = Int(Date().timeIntervalSince(started))
        record.blobAfter = fileSize(liveBlob)
        record.append(to: updatesFile)
    }
    switch found.plan {
    case .nothing:
        return nil
    case .stampOnly:
        _ = writeStaleness(families: nil)
        do { try found.now.text.write(to: stampFile, atomically: true, encoding: .utf8) } catch { return "could not write the stamp: \(error.localizedDescription)" }
        log("update \(record.from) -> \(record.to): nothing the rebuild reads changed")
        finish("1")
        return nil
    case .listOnly:
        guard let current = found.current else { return "the derived list is missing" }
        _ = writeStaleness(families: found.familiesFile)
        var header = stored.legacy ? ["full": "?", "full_blob_bytes": String(fileSize(liveBlob)), "added_since_full": "0", "quarantined": "0",
                                      "metal_bytes": String(metalLibraryBytes())] : installedSetHeader()
        let union = found.modulesBefore.union(found.modulesNow)
        header["dead_modules"] = String(union.subtracting(found.modulesNow).count)
        // the install, the tier state and the stamp as one file step (Work.fileStep), as at a full install
        let failure: String? = Work.fileStep {
            if let failure = installList(current, header: header, modules: union) { return failure }
            if let t = found.tierOnly { // still a first tier, now of the new derivation (before the stamp, as at an install)
                writeTierState(tierStateAfterUpdate(t, tierList: current, full: found.fullCount, table: sha16(tierTable),
                                                    date: FailureMemory.iso(Date())))
            }
            do { try found.now.with(\.set, "list", current.digest).text.write(to: stampFile, atomically: true, encoding: .utf8) }
            catch { return "could not write the stamp: \(error.localizedDescription)" }
            return nil
        }
        if let failure = failure { return failure }
        finish("2")
        return nil
    case .delta:
        _ = writeStaleness(families: found.familiesFile)
        let failure = runDelta(found, progress: progress)
        if failure == nil { record.passes = lastDeltaPasses; finish("3") }
        return failure
    case .full(let why):
        if why == "stopped" { return "stopped" }
        log("update check: full rebuild (\(why))")
        lastDueWork = .rebuild
        let failure = rebuildWithInvoker(progress: progress)
        if failure == nil { finish("full") }
        return failure
    }
}

// MARK: - Level 3: the delta (behind `deltaEnabled`)

var lastDeltaPasses = 0

/// The base for a delta: the kept clone if it is the installed file, else the live file if it is.
func deltaBase() -> URL? {
    guard let want = installedBlobHash() else { return nil }
    if fm.fileExists(atPath: installedBlobCopy.path), sha16(installedBlobCopy) == want { return installedBlobCopy }
    if sha16(liveBlob) == want { return liveBlob }
    return nil
}

/// A whitelist database of `hashes` (fozsynth whitelist) at `out`.
func writeWhitelist(_ hashes: [UInt64], list: URL, out: URL) -> Bool {
    guard (try? (hashes.map(hex16).joined(separator: "\n") + "\n").write(to: list, atomically: false, encoding: .utf8)) != nil else { return false }
    try? fm.removeItem(at: out)
    return run(synthTool.path, ["whitelist", out.path, list.path], work: true).status == 0
}

/// Replays the pipelines `hashes` of `database` into `cache` (writable), from `replayer`.
func deltaReplay(_ replayer: URL, database: URL, cache: URL, hashes: [UInt64], work: URL, progress: ((Int) -> Void)? = nil)
    -> (status: Int32, compiled: Int, failedLibraries: Int) {
    let list = work.appendingPathComponent("delta.txt"), wl = work.appendingPathComponent("delta.foz")
    guard writeWhitelist(hashes, list: list, out: wl) else { return (-1, 0, 0) }
    let r = runReplay(replayer, database: database, cache: cache,
                      extra: ["--on-disk-replay-whitelist", wl.path, "--on-disk-replay-whitelist-mask", "pipeline"]) { progress?($0) }
    return (r.status, r.compiled, r.failedLibraries)
}

/// The delta itself, from a base cache file, a database holding the new pipelines and the derive folder's groups:
/// copy the base, replay the new pipelines into the copy, quarantine shader pairs whose libraries fail (rule 5), spread
/// passes over the new pipelines (places among the new members of each group), read-only. Returns nil and the
/// pipelines actually replayed (after the quarantine), or a failure. `quarantine` gets the failing pairs' hashes.
/// Used by the app (runDelta), by `--delta-run` (test V1, any replayer and base) and by the first tier's second step
/// (rebuildInTwoSteps: `stepName` "rest", `searchFailures` false: a failing library fails the step like a full rebuild).
/// `onStep` hears when the replay and the passes begin (the passes with those kept and their count; the window's bar).
func deltaBuild(replayer: URL, base: URL, database: URL, groups: [GroupRow], new: [UInt64], output: URL, work: URL,
                steps: RebuildSteps?, progress: @escaping (RebuildProgress) -> Void,
                quarantine: ([UInt64], [Int]) -> Void, stepName: String = "delta", searchFailures: Bool = true,
                label: String = "new pipelines", onStep: ((RebuildStep, Int, Int) -> Void)? = nil) -> (failure: String?, replayed: [UInt64], passes: Int) {
    var replayed = new
    if steps?.value("\(stepName)-replay") == nil {
        onStep?(.replay, 0, 0)
        try? fm.removeItem(at: output)
        do { try fm.copyItem(at: base, to: output) } catch { return ("could not copy the base cache: \(error.localizedDescription)", [], 0) }
        progress(.replaying(compiled: 0, total: new.count, note: label))
        let r = deltaReplay(replayer, database: database, cache: output, hashes: new, work: work) { progress(.replaying(compiled: $0, total: new.count, note: label)) }
        log("\(stepName) replay: exit \(r.status), \(r.compiled) compiled, \(r.failedLibraries) shader libraries failed")
        if Work.stopped { return ("stopped", [], 0) }
        guard r.status == 0 else { return ("replay failed (exit \(r.status))", [], 0) }
        if r.failedLibraries > 0 && !searchFailures {
            try? fm.removeItem(at: output)
            return ("\(r.failedLibraries) shader libraries failed to compile; caches left as they were", [], 0)
        }
        if r.failedLibraries > 0 {
            // rule 5: never install a file with a library that does not compile; find the pairs and leave them out
            let newSet = Set(new)
            let byPair = Dictionary(grouping: groups.filter { newSet.contains($0.hash) }, by: { $0.pair })
            let scratch = work.appendingPathComponent("probe.blob")
            let failing = findFailingPairs(byPair.keys.sorted(), knownFailing: true) { pairs in
                if Work.stopped { return true }
                try? fm.removeItem(at: scratch)
                guard (try? fm.copyItem(at: base, to: scratch)) != nil else { return false }
                let hashes = pairs.flatMap { byPair[$0]!.map(\.hash) }.sorted()
                let p = deltaReplay(replayer, database: database, cache: scratch, hashes: hashes, work: work)
                return p.status == 0 && p.failedLibraries == 0
            }
            try? fm.removeItem(at: scratch)
            if Work.stopped { return ("stopped", [], 0) }
            let bad = Set(failing.flatMap { byPair[$0]!.map(\.hash) })
            quarantine(bad.sorted(), failing)
            replayed = new.filter { !bad.contains($0) }
            log("delta: \(failing.count) shader pairs (\(bad.count) pipelines) quarantined; replaying the other \(replayed.count)")
            try? fm.removeItem(at: output)
            do { try fm.copyItem(at: base, to: output) } catch { return ("could not copy the base cache: \(error.localizedDescription)", [], 0) }
            let again = deltaReplay(replayer, database: database, cache: output, hashes: replayed, work: work)
            guard again.status == 0, again.failedLibraries == 0 else {
                try? fm.removeItem(at: output)
                return ("\(again.failedLibraries) shader libraries failed to compile after the quarantine; caches left as they were", [], 0)
            }
        }
        steps?.finish("\(stepName)-replay")
    }
    guard let placed = deltaPlaces(groups, members: Set(replayed)) else { return ("the derived set has no group ids (an older fozsynth)", [], 0) }
    let passes = spreadSchedule(placed)
    onStep?(.spreads, steps?.value("\(stepName)-spreads") ?? 0, passes.count)
    if let failure = spreadPasses(replayer: replayer, database: database, cache: output, work: work, passes: passes,
                                  from: steps?.value("\(stepName)-spreads") ?? 0, progress: progress, passDone: { steps?.finish("\(stepName)-spreads", $0) },
                                  label: stepName == "delta" ? "" : label) {
        return (failure, [], 0)
    }
    return (nil, replayed, passes.count)
}

/// Level 3 in the app: the full database (first version, as the design allows), the delta from the installed file,
/// the compaction rule, the install (list before stamp). Off unless `deltaEnabled`.
func runDelta(_ found: UpdateFindings, progress: @escaping (RebuildProgress) -> Void) -> String? {
    guard let current = found.current, let diff = found.diff, let baseHash = installedBlobHash(), let base = deltaBase() else {
        log("delta: no intact base cache; full rebuild")
        return rebuildWithInvoker(progress: progress)
    }
    progress(.preparing("Updating shaders for the Dota update: \(diff.newCount) new of \(current.count)..."))
    let target = found.now.with(\.set, "list", "-")
    let steps = RebuildSteps(stamp: "delta \(target.text) base \(baseHash)")
    let work = steps.folder.appendingPathComponent("invoker")
    try? fm.createDirectory(at: work, withIntermediateDirectories: true)
    let database = work.appendingPathComponent("invoker.foz")
    let plan = RebuildPlan(kind: .delta, quality: shaderQuality()) // the window's bar (reporting only)
    if steps.value("set") == nil || !fm.fileExists(atPath: database.path) {
        reportStep(progress, plan, .derive, steps)
        let set = buildInvokerSet(work: work) { progress(.preparing($0)) }
        guard set.database != nil else { return Work.stopped ? "stopped" : set.note }
        steps.finish("set", set.pipelines)
    }
    guard let groups = readGroups(work.appendingPathComponent("groups.tsv")) else { return "the derived set is incomplete (no groups.tsv)" }
    guard let replayer = gameLengthExecutable(copying: rebuildBinary, tag: "r") else {
        log("delta: no same-length copy; full rebuild"); steps.reset(); return rebuildWithInvoker(progress: progress)
    }
    let output = steps.folder.appendingPathComponent("shaders.cache.blob")
    let key = failureKey(found.now)
    let result = deltaBuild(replayer: replayer, base: base, database: database, groups: groups, new: diff.newGraphics, output: output, work: work,
                            steps: steps, progress: progress, quarantine: { hashes, pairs in
        let pairsText = (try? String(contentsOf: work.appendingPathComponent("pairs.tsv"), encoding: .utf8)) ?? ""
        var shas: [Int: (String, String)] = [:]
        for line in pairsText.split(separator: "\n") { let f = line.split(separator: "\t"); if f.count == 3, let id = Int(f[0]) { shas[id] = (String(f[1]), String(f[2])) } }
        let byHash = Dictionary(groups.map { ($0.hash, $0.pair) }, uniquingKeysWith: { a, _ in a })
        let date = FailureMemory.iso(Date())
        let lines = hashes.map { h -> String in
            let s = shas[byHash[h] ?? -1] ?? ("?", "?")
            return "\(hex16(h)) \(s.0) \(s.1) \(key) \(date)"
        }
        if let handle = (try? FileHandle(forWritingTo: quarantineFile)) ?? { fm.createFile(atPath: quarantineFile.path, contents: nil); return try? FileHandle(forWritingTo: quarantineFile) }() {
            _ = try? handle.seekToEnd(); try? handle.write(contentsOf: Data((lines.joined(separator: "\n") + "\n").utf8)); try? handle.close()
        }
        log("delta: quarantined shader pairs \(pairs.map(String.init).joined(separator: ","))")
    }, onStep: { reportStep(progress, plan, $0 == .replay ? .deltaReplay : .deltaSpreads, steps, passesKept: $1, passes: $2) })
    if let failure = result.failure { if !isInterruption(failure) && !failure.hasPrefix("could not") && !Work.stopped { steps.reset() }; return failure }
    lastDeltaPasses = result.passes
    var header = installedSetHeader()
    let fullBytes = Int(header["full_blob_bytes"] ?? "") ?? 0
    if blobTooLarge(afterDelta: fileSize(output), fullBytes: fullBytes) {
        log("delta: cache file \(fileSize(output)) bytes against \(fullBytes) after the last full rebuild; compaction (full rebuild)")
        steps.reset()
        return rebuildWithInvoker(progress: progress)
    }
    // the list holds what the file holds: quarantined pipelines are not in it (they stay "new" while their key holds,
    // and the quarantine leaves them out of the next diff)
    let quarantined = Set(diff.newGraphics).subtracting(result.replayed)
    var installed = current
    installed.graphics = installed.graphics.filter { !quarantined.contains($0) }
    header["added_since_full"] = String((Int(header["added_since_full"] ?? "0") ?? 0) + result.replayed.count)
    header["quarantined"] = String((Int(header["quarantined"] ?? "0") ?? 0) + quarantined.count)
    header["metal_bytes"] = String(metalLibraryBytes())
    let union = found.modulesBefore.union(found.modulesNow)
    header["dead_modules"] = String(union.subtracting(found.modulesNow).count)
    let stamp = found.now.with(\.set, "list", installed.digest)
    reportStep(progress, plan, .install, steps)
    let failure = installRebuiltCache(output, stamp: stamp.text, librariesBefore: steps.librariesBefore, progress: progress) {
        if let f = installList(installed, header: header, modules: union) { return f }
        if let t = found.tierOnly { // a first-tier install stays one, of the new derivation
            writeTierState(tierStateAfterUpdate(t, tierList: installed, full: found.fullCount, table: sha16(tierTable),
                                                date: FailureMemory.iso(Date())))
        }
        return nil
    }
    if failure == nil || failure?.hasPrefix("could not install") == true { steps.reset() }
    if failure == nil && !quarantined.isEmpty {
        log("delta: installed; \(quarantined.count) new shaders could not be prepared and are left to the game")
        deltaQuarantineNotice = "Shaders are ready. \(quarantined.count) new shaders could not be prepared; the game will compile them the first time they appear."
    }
    return failure
}
var deltaQuarantineNotice: String?

// MARK: - The entry point for work

/// The single-instance lock (RebuildLock), or why it is not held: another copy holds it (an interruption), or the lock
/// file could not be opened (a failure).
func acquireRebuildLock() -> (lock: RebuildLock?, failure: String?) {
    let r = RebuildLock.acquire(rebuildLockFile)
    if let lock = r.lock { return (lock, nil) }
    if let why = r.openFailure { return (nil, "could not open the rebuild lock: \(why)") }
    return (nil, "another copy of the app (process \(r.holder)) is already rebuilding the shaders")
}

/// What kind of work a state has due, in runDueWork's order; nil: nothing.
func dueWorkKind(_ state: CacheState) -> DueWork? {
    if state.levelPlan.isPutBack { return .putBack }
    if state.restoreBlob { return .blob }
    if state.rebuildReason != nil { return .rebuild }
    if state.updateDue != nil { return .update }
    return nil
}

/// What the last runDueWork ran or began (the window's text after it): set by rebuildCaches and runUpdateCheck.
var lastDueWork: DueWork?

/// Runs what is due (put-back, blob restore, update check, full rebuild) under the single-instance lock, and keeps the
/// failure memory: a failure is remembered under its key, a success clears it; stops are not failures. The state is read
/// again under the lock (`forceRebuild` as for the caller's readState): another copy may have done the work meanwhile.
func runDueWork(forceRebuild: Bool = false, afterGame: Bool = false, approved: CacheState? = nil,
                progress: @escaping (RebuildProgress) -> Void) -> String? {
    deltaQuarantineNotice = nil
    mergeNotice = nil
    lastDueWork = nil
    let (lock, lockFailure) = acquireRebuildLock()
    guard let held = lock else { return lockFailure }
    defer { held.release() }
    recoverInterruptedPutBack()
    let state = readState(forceRebuild: forceRebuild)
    guard dueWorkKind(state) != nil else { return nothingDue }
    // the window decided on `approved` (automatic rebuilds on or off, Try again): other work due now is decided anew
    if let approved = approved, dueWorkKind(approved) != dueWorkKind(state) { return otherWorkDue }
    guard !isRunning("dota2") else { return "Quit Dota 2 first." }
    guard radeonIndex(report: true) != nil else {
        return "AMD Radeon Pro 5500M (1002:7340) unavailable. Check the display connection and launcher.log."
    }
    // only a changed hint: the update check; everything else goes through rebuildCaches (put-back, blob, rebuild)
    let update = state.updateDue != nil && state.rebuildReason == nil && !state.restoreBlob && !state.levelPlan.isPutBack
    let key = failureKey(currentStamp(macos: macOSBuild(), list: nil))
    var failure: String?
    if update, let stored = storedStamp() {
        lastDueWork = .update
        failure = runUpdateCheck(stored: stored, progress: progress)
    } else {
        failure = rebuildCaches(state: state, afterGame: afterGame, progress: progress)
    }
    // a helper ended by Skip or Quit (Work.stop) fails with its exit status: a stop, not a failure to remember
    if let f = failure, Work.stopped, !isInterruption(f) { log("work stopped: \(f)"); failure = "stopped" }
    var memory = FailureMemory.read(failuresFile)
    if let failure = failure {
        if !isInterruption(failure) {
            // the key after the work: the export may have been brought up to date meanwhile
            let after = failureKey(currentStamp(macos: macOSBuild(), list: nil))
            memory.record(after, kind: failureKind(failure), note: failure, now: Date())
            try? memory.write(failuresFile)
        }
    } else {
        if let installed = storedStamp() { pruneParkedLevels(installed: installed) }
        memory.clear(key)
        memory.clear(failureKey(currentStamp(macos: macOSBuild(), list: nil)))
        try? memory.write(failuresFile)
    }
    return failure
}
