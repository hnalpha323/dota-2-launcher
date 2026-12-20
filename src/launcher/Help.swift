// The window's instructions, shown in the app instead of a pointer to the README. Each one comes with its condition
// as a pure function: the instruction is returned (and shown as a sheet on the window, Sections.swift `showHelp`) only
// when that condition is true; when it returns nil the button does its work directly. The steps are taken from the
// README ("Install") and docs/MAINTAINING.md ("Troubleshooting"); change them there first. Foundation only, so
// `make -C src test` compiles this file with src/tests/main.swift.
import Foundation

/// One instruction: a title, an optional first line, short steps and optionally one link button (a web page; the
/// README only where the full text would be too long for a sheet).
struct HelpText: Equatable {
    let title: String
    var intro: String? = nil
    let steps: [String]
    var linkTitle: String? = nil
    var linkURL: String? = nil
    /// A line the sheet shows by itself with a Copy button next to it (the launch option's text), for pasting elsewhere.
    var copyText: String? = nil
    /// The first button's title, and a second one that only closes the sheet (nil: OK alone, or OK and the link). With
    /// `laterTitle` the first button is an answer (showHelp's `done`), e.g. the launch option's "Done, it's set".
    var okTitle = "OK"
    var laterTitle: String? = nil

    /// The sheet's text: the first line, then the steps, numbered when there are several.
    var body: String {
        let list = steps.count == 1 ? steps : steps.enumerated().map { "\($0.offset + 1). \($0.element)" }
        return ([intro].compactMap { $0 } + list).joined(separator: "\n")
    }
}

/// "Rebuild shaders" in a copy of the app that lacks one of its pieces (`unavailable`, from invokerUnavailable: a build
/// made without `make vrf` or `make vcsexport`, or a bundle with a helper missing). nil when the rebuild can run: the
/// button then rebuilds.
func rebuildHelp(unavailable: String?, releasesPage: String) -> HelpText? {
    guard let reason = unavailable else { return nil }
    return HelpText(title: "This copy of the app cannot build the shader caches",
                    intro: "Missing: \(reason). Get a complete copy:",
                    steps: ["Download the zip from the Actions page, unpack it and move Dota 2 Launcher Intel.app to Applications.",
                            "Open it. The first time, allow it under System Settings > Privacy & Security > Open Anyway.",
                            "Or build it from a git clone: make install (needs Xcode, cmake, ninja and the .NET 11 SDK)."],
                    linkTitle: "Open the Actions page", linkURL: releasesPage)
}

/// "Build the full set" while Dota runs or other work of the app is running: the rest is built with Dota closed and
/// nothing else running. nil when neither holds: the button starts the work.
func fullSetHelp(busy: Bool, gameRunning: Bool, quality: Int) -> HelpText? {
    guard busy || gameRunning else { return nil }
    var steps: [String] = []
    if gameRunning { steps.append("Quit Dota 2.") }
    if busy { steps.append("Wait until the work shown in the window has finished.") }
    steps.append("Press Build the full set again (\(tierEstimate(quality: quality).rest) on an M4 Pro, with Dota closed).")
    return HelpText(title: gameRunning ? "Quit Dota 2 first" : "Other work is running", steps: steps)
}

// MARK: - Stopping work that would start over (Quit, Skip and play)

/// A confirmation sheet: a title, the text, the button that goes ahead (destructive) and the one that keeps working
/// (the default: Return).
struct ConfirmText: Equatable {
    let title: String
    let body: String
    let confirm: String
    var cancel = "Keep working"
    /// A third answer between the default (`cancel`) and the destructive `confirm` (Sections.swift, showChoice).
    var alternative: String? = nil
}

enum StopAction { case quit, skip }

/// A running step must have run this long before stopping it asks first: below that, what starts over is seconds (the
/// step had just begun, or the work is between steps). docs/MAINTAINING.md, "Adding a row to the window".
let startOverThreshold: TimeInterval = 15

/// What runs when Quit or Skip and play is pressed: the step and how long it has run in this run.
struct RunningStep: Equatable {
    var step: RebuildStep
    var seconds: TimeInterval
}

/// The warning before Quit or Skip and play stop the work, or nil when nothing noticeable is lost: no work with known
/// steps running, an export (it re-reads only what changed next time), spread passes (finished passes are kept),
/// installs and put-backs (seconds, and a file step is never cut: Work.fileStep), or a step that has run less than
/// `startOverThreshold` in this run (it had just begun). What starts over is a derivation of the pipeline list (the
/// rebuild's, the update check's list and a delta's) and a replay (the rebuild's, the rest's and a delta's): "Quit while
/// compiling?" / "This step starts over next time." / "Keep working" (the default) and "Quit anyway"; the same with Skip.
func startOverConfirmation(_ running: RunningStep?, action: StopAction) -> ConfirmText? {
    guard let r = running, r.seconds >= startOverThreshold else { return nil }
    let what: String
    switch r.step {
    case .derive, .checkDerive: what = "making the pipeline list"
    case .replay, .restReplay, .deltaReplay: what = "compiling"
    default: return nil
    }
    let verb = action == .quit ? "Quit" : "Skip"
    return ConfirmText(title: "\(verb) while \(what)?", body: "This step starts over next time.", confirm: "\(verb) anyway")
}

/// How long Quit waits for a running file step (Work.endFileSteps) before the app ends: long for a Quit of the user's (a
/// put-back on a slow external disk copies up to two cache files of about 1 GB), as briefly as for a signal at logout,
/// restart and shutdown, which must not be held up.
func quitWait(bySystem: Bool) -> TimeInterval { bySystem ? 20 : 600 }

// MARK: - A stopped rebuild that goes on (the window's lines)

/// The window's plain words for steps that are kept: the game files (the export), the pipeline list (a derivation),
/// the compiled first part or shaders (the replay), its passes, the installed first part (which covers its replay and
/// passes), the compiled rest and the rest's passes, a delta's compiled new pipelines and passes.
func keptWords(_ kept: [RebuildStep], plan: RebuildPlanKind) -> [String] {
    let tierInstalled = kept.contains(.install) && (plan == .firstTier || plan == .tierThenRest)
    return kept.compactMap { step -> String? in
        switch step {
        case .export: return "the game files"
        case .derive: return "the pipeline list"
        case .replay: return tierInstalled ? nil : plan == .oneStep ? "the compiled shaders" : "the compiled first part"
        case .spreads: return tierInstalled ? nil : plan == .oneStep ? "the passes" : "the first part's passes"
        case .install: return tierInstalled ? "the installed first part" : nil
        case .restReplay: return "the compiled rest"
        case .restSpreads: return "the rest's passes"
        case .deltaReplay: return "the compiled new pipelines"
        case .deltaSpreads: return "the passes"
        case .restInstall, .checkDerive, .putBack: return nil
        }
    }
}

/// "a", "a and b", "a, b and c".
func wordList(_ words: [String]) -> String {
    guard words.count > 1 else { return words.first ?? "" }
    return words.dropLast().joined(separator: ", ") + " and " + words.last!
}

/// What is kept when `step` of a plan of `kind` goes on after the steps `kept`, and whether the step itself starts over:
/// "the game files and the pipeline list are kept; compiling starts over". A rest names only the rest's own steps (the
/// line is short): "the pipeline list is kept; compiling starts over", or "compiling starts over" alone. nil: nothing
/// to say.
func keptClause(kind: RebuildPlanKind, step: RebuildStep, kept: [RebuildStep]) -> String? {
    let over = step == .replay || step == .restReplay || step == .deltaReplay ? "compiling starts over" : nil
    let words = step.isRest ? keptWords(kept.filter { [.derive, .restReplay, .restSpreads].contains($0) }, plan: kind)
        : keptWords([.export] + kept.filter { $0 != .export }, plan: kind)
    guard let firstWord = words.first else { return over }
    let plural = words.count > 1 || firstWord.hasSuffix("s")
    return "\(wordList(words)) \(plural ? "are" : "is") kept" + (over.map { "; \($0)" } ?? "")
}

/// The window's note when a stopped rebuild goes on (once, as its first step after the kept ones begins), or nil when
/// nothing was kept: "Going on after pass 57 of 189." or "Going on: the game files and the pipeline list are kept;
/// compiling starts over." A rest on top of an installed first tier names only the rest's own steps, so the note fits
/// on the window's line: "Going on with the rest: the pipeline list is kept; compiling starts over."
func resumeNotice(_ start: RebuildStepStart) -> String? {
    guard !start.kept.isEmpty || start.passesKept > 0 else { return nil }
    let rest = start.step.isRest
    if start.step.isPasses && start.passesKept > 0 && start.passes > 0 {
        return "Going on\(rest ? " with the rest" : "") after pass \(start.passesKept) of \(start.passes)."
    }
    let clause = keptClause(kind: start.plan.kind, step: start.step, kept: start.kept)
    if rest { return clause.map { "Going on with the rest: \($0)." } ?? "Going on with the rest." }
    return clause.map { "Going on: \($0)." }
}

/// The window's idle line for a stopped rebuild whose kept steps will count (ResumePoint, Incremental.swift): where it
/// stands in percent (the kept part, as the bar will show it when the work goes on; of the rest alone when the rest is
/// what is left) and what it goes on from. Short enough for the small line (520 points at 11 points; about 445 for the
/// longest): "Stopped at 53%; going on after pass 57." (the passes' total is not known before the run), "Stopped at 15%:
/// the game files and the pipeline list are kept; compiling starts over.", "Stopped at 4% of the rest: the pipeline list
/// is kept; compiling starts over."
func stoppedText(_ point: ResumePoint) -> String {
    let at = "Stopped at \(percentText(point.fraction))" + (point.step.isRest ? " of the rest" : "")
    if point.step.isPasses && point.passesKept > 0 { return "\(at); going on after pass \(point.passesKept)." }
    guard let clause = keptClause(kind: point.plan.kind, step: point.step, kept: point.kept) else { return "\(at); it goes on from there." }
    return "\(at): \(clause)."
}

// MARK: - Removing the shader caches (Advanced settings, CleanCache.swift)

/// What exists before the shader caches are removed, read by CleanCache.swift (`readCleanInputs`); nothing here touches
/// a file.
struct CleanInputs: Equatable {
    var stamp = false           // caches/stamp.txt: the app reads its caches as valid only with it
    var liveBlob = false        // the game's shadercache/vulkan/shaders.cache.blob
    var liveBlobStaging = false // shaders.cache.blob.new, left by an install cut half-way (placeBlob)
    var originalBlob = false    // caches/original/shaders.cache.blob: the game's own file from before the app's first rebuild
    var metalCache = false      // Apple's Metal cache folder for Dota (Core.swift, metalCache)
    var cacheEntries: [String] = [] // the names in caches/ (stamp.txt and rebuild.lock included; both are handled apart)
}

/// One step of the removal, in the order `cleanPlan` gives.
enum CleanStep: Equatable {
    case removeStamp            // first: from here on the app reads its caches as missing ("no shader caches built yet")
    case putBackOriginalBlob    // the game's own cache file from before the app's first rebuild, atomically (placeBlob)
    case removeLiveBlob         // no original kept: the game had no cache file before, so none is left
    case removeBlobStaging
    case removeMetalCache
    case removeEntry(String)    // caches/<name>, last (blob.sha among them: the evidence that the game's file is the app's)
}

/// The lock file stays: another copy may wait on it, and removing a held lock file would let a second copy lock a new one.
let cleanKeptEntries: Set<String> = ["rebuild.lock"]

/// Whether the app ever installed into this game: a stamp, the hash of an installed file, the kept pairs. Without any of
/// them the game's cache file and Apple's Metal cache are the game's own (a stock Mac) and are left alone.
func cleanInstalledByApp(_ i: CleanInputs) -> Bool {
    i.stamp || i.originalBlob || i.cacheEntries.contains("blob.sha") || i.cacheEntries.contains("previous") || i.cacheEntries.contains("original")
}

/// What happens to the game's cache file when the app kept the game's own one from before its first rebuild
/// (caches/original/): put back (the default of `--clean`, and the way until 2026-12-02), or removed with the app's file,
/// so no file is left (the kept one goes with caches/). Without a kept one the app's file is removed in either case.
enum CleanChoice: Equatable { case restoreGameFile, removeAll }

/// What "Remove the shader caches" removes, in an order that is safe against a crash half-way: the stamp first (the app
/// then reads its caches as missing, never as valid; the rest of a half-finished removal is what a second one removes),
/// then the game's cache file (the game's own from before put back, else the app's removed), Apple's Metal cache for
/// Dota, and the app's caches/ folder last, so blob.sha (which marks the game's file as the app's) goes only after that
/// file was dealt with. The index file next to the cache file (shaders.cache) is the game's own: the install never
/// writes it and the game rewrites it itself and it holds only the pipeline-layout table (FINDINGS 2026-11-20 "Small facts found on the
/// way", 2026-11-25 "Cache invalidation"), so it stays. The export
/// (invoker/), the same-length helper copies (samelength-*) and launcher.log are not in caches/ and stay too.
func cleanPlan(_ i: CleanInputs, choice: CleanChoice = .restoreGameFile) -> [CleanStep] {
    var steps: [CleanStep] = []
    if i.stamp { steps.append(.removeStamp) }
    let ours = cleanInstalledByApp(i)
    if i.originalBlob && choice == .restoreGameFile { steps.append(.putBackOriginalBlob) }
    else if ours && i.liveBlob { steps.append(.removeLiveBlob) }
    if i.liveBlobStaging { steps.append(.removeBlobStaging) }
    if ours && i.metalCache { steps.append(.removeMetalCache) }
    steps += i.cacheEntries.filter { $0 != "stamp.txt" && !cleanKeptEntries.contains($0) }.sorted().map { .removeEntry($0) }
    return steps
}

/// The words of a step, for `--clean` and launcher.log.
func cleanStepText(_ step: CleanStep) -> String {
    switch step {
    case .removeStamp: return "the stamp (the app now reads its caches as missing)"
    case .putBackOriginalBlob: return "the game's own shader cache file from before the app's first rebuild, put back"
    case .removeLiveBlob: return "the shader cache file the app installed in the game"
    case .removeBlobStaging: return "a half-written copy of the shader cache file in the game"
    case .removeMetalCache: return "Apple's Metal cache for Dota"
    case .removeEntry(let name): return "caches/\(name)"
    }
}

/// The row's status line and whether the button is enabled (it stays enabled while Dota or other work runs: the click
/// then says what to do first, cleanCacheHelp).
func cleanCacheStatus(gameFound: Bool, plan: [CleanStep]) -> (String, Bool) {
    guard gameFound else { return ("Available once Dota 2 is found.", false) }
    if plan.isEmpty { return ("Nothing to remove: no shader caches of the app's are in place.", false) }
    if plan.contains(.removeStamp) { return ("In place: the shader caches the app built.", true) }
    return ("Left from an earlier removal or rebuild: some of the app's cache files.", true)
}

/// A row job's overall fraction (0...1) from its phases' expected lengths in seconds: the phases before `phase` count
/// whole, the running one by its own fraction `own` (0...1). Phases expected to take 0 s count for nothing.
func phasedFraction(_ seconds: [Double], phase: Int, own: Double) -> Double {
    let total = seconds.reduce(0) { $0 + max($1, 0) }
    guard total > 0, !seconds.isEmpty else { return min(max(own, 0), 1) }
    let p = min(max(phase, 0), seconds.count - 1)
    let before = seconds.prefix(p).reduce(0) { $0 + max($1, 0) }
    return min(max((before + max(seconds[p], 0) * min(max(own, 0), 1)) / total, 0), 1)
}

/// A phase without a count of its own, by time: elapsed against expected, held at 95% while it runs longer.
func timedOwn(elapsed: Double, expected: Double) -> Double {
    guard expected > 0 else { return 0 }
    return min(max(elapsed / expected, 0), 0.95)
}

/// "Remove the shader caches" while Dota runs, other work of the app runs (a rebuild, a put-back, the update check), or
/// another copy of the app holds the rebuild lock: what to do first. nil: the confirmation comes next.
func cleanCacheHelp(busy: Bool, gameRunning: Bool, otherCopy: String? = nil) -> HelpText? {
    guard busy || gameRunning || otherCopy != nil else { return nil }
    var steps: [String] = []
    if gameRunning { steps.append("Quit Dota 2.") }
    if busy { steps.append("Wait until the work shown in the window has finished, or press Skip and play and quit Dota 2 afterwards.") }
    if let other = otherCopy, !busy { steps.append("Wait until the other copy has finished (\(other)).") }
    steps.append("Press Remove the shader caches again.")
    let title = gameRunning ? "Quit Dota 2 first" : busy ? "Other work is running" : "Another copy of the app is working"
    return HelpText(title: title, intro: "The shader caches are removed only while Dota 2 is closed and no shader work runs.", steps: steps)
}

/// "1.2 GB", "340 MB" (decimal units, as Finder shows them).
func byteText(_ bytes: Int) -> String {
    bytes >= 1_000_000_000 ? String(format: "%.1f GB", Double(bytes) / 1e9) : "\(max(bytes, 0) / 1_000_000) MB"
}

/// The confirmation before the removal (`plan`: the default one, cleanPlan with .restoreGameFile): what goes, that Dota is
/// back to stock until the next rebuild, and how long that rebuild takes at the shader quality video.txt names
/// (`estimate`: rebuildEstimate). "Keep the caches" is the default. When the game's own file from before is kept, a third
/// answer: "Restore the game's file" (that file goes back) next to "Remove" (no file is left; CleanChoice). Until
/// 2026-12-02 the row had these words as its note.
func cleanCacheConfirmation(plan: [CleanStep], bytes: Int, quality: Int, estimate: String, autoRebuild: Bool) -> ConfirmText {
    var what: [String] = []
    let restorable = plan.contains(.putBackOriginalBlob)
    if restorable || plan.contains(.removeLiveBlob) { what.append("the shader cache file the app installed in Dota 2") }
    if plan.contains(.removeMetalCache) { what.append("Apple's Metal cache for Dota") }
    if plan.contains(where: { if case .removeEntry = $0 { return true }; return false }) || plan.contains(.removeStamp) {
        what.append("the copies the app keeps (other shader quality levels, a stopped rebuild)")
    }
    let size = bytes >= 1_000_000 ? " Up to \(byteText(bytes)) are freed." : "" // below 1 MB: not worth a number
    let next = autoRebuild ? "It starts by itself the next time the app opens (building automatically is on), or press Rebuild shaders."
        : "Press Rebuild shaders when you want it (building automatically is off)."
    let choice = restorable ? "\n\nThe app kept Dota's own shader cache file from before its first rebuild. Restore the game's " +
        "file puts it back; Remove leaves no cache file there, and the kept one goes too." : ""
    let body = "This removes \(wordList(what)).\(size) The game files the app read are kept.\(choice)\n\n" +
        "Dota is then back to stock: its first start takes minutes and fights hitch the first time effects appear, until the " +
        "shaders are rebuilt. A rebuild at shader quality \(quality) takes \(estimate) on an M4 Pro, with Dota closed. \(next)"
    return ConfirmText(title: "Remove the shader caches?", body: body, confirm: "Remove", cancel: "Keep the caches",
                       alternative: restorable ? "Restore the game's file" : nil)
}

/// The window's text line after the removal (`failure`: why a step failed; the steps before it are done; `stampGone`:
/// the first step was done, so the app reads its caches as missing).
func cleanCacheNotice(removed: Int, failure: String?, stampGone: Bool) -> String {
    if let failure = failure {
        return "Removing the shader caches stopped: \(failure). " +
            (stampGone ? "The app reads its caches as missing; press Remove the shader caches again to finish." : "Nothing was removed.")
    }
    return removed == 0 ? "Nothing to remove: no shader caches of the app's are in place."
        : "Shader caches removed. Dota is back to stock until the next rebuild."
}

// MARK: - The window's status rows (main.swift, refresh): Game, Shader Cache, Metal Cache

/// The row labels, top to bottom (the window's top line with the build and About went on 2026-12-02: the build is the
/// Game row's value, About is in the app menu).
let statusRowLabels = ["Game", "Shader Cache", "Metal Cache"]

/// A row's value and its dot: true green, false orange, nil grey.
struct StatusRow: Equatable {
    let text: String
    let ok: Bool?
}

/// What the Game and Shader Cache rows show for MoltenVK's caches (main.swift reads it from CacheState).
struct StatusInputs: Equatable {
    var gameFound = false
    var build = "?"
    var unavailable: String?    // why this copy cannot rebuild
    var blobBytes = 0
    var heldBack = false
    var rebuildReason: String?
    var updateDue = false
    var putBack = false
    var restDue = false
    var tierOnly = false
    var metalPresent = false
}

/// The Game row: the build, or why the app cannot work with it.
func gameStatusRow(_ i: StatusInputs) -> StatusRow {
    guard i.gameFound else { return StatusRow(text: "Dota 2 not found", ok: false) }
    if let reason = i.unavailable { return StatusRow(text: "Dota 2 build \(i.build); app incomplete: \(reason)", ok: false) }
    return StatusRow(text: "Dota 2 build \(i.build)", ok: true)
}

func shaderCacheStatusRow(_ i: StatusInputs) -> StatusRow {
    guard i.gameFound else { return StatusRow(text: "-", ok: nil) }
    let megabytes = String(format: "%.1f MB", Double(i.blobBytes) / 1_000_000)
    if i.heldBack { return StatusRow(text: "last rebuild failed; the earlier caches stay in place (\(megabytes))", ok: false) }
    if i.rebuildReason == nil && i.updateDue { return StatusRow(text: "valid, \(megabytes); an update check is due", ok: true) }
    if i.putBack { return StatusRow(text: "caches kept for these video settings; put back before the next start", ok: true) }
    if i.restDue { return StatusRow(text: "first part installed, \(megabytes); the rest is still to build", ok: true) }
    if i.rebuildReason == nil && i.tierOnly { return StatusRow(text: "valid, \(megabytes) (the first part; the full set is optional)", ok: true) }
    if let reason = i.rebuildReason { return StatusRow(text: "rebuild due: \(reason)", ok: false) }
    return StatusRow(text: "valid, \(megabytes)", ok: true)
}

func metalStatusRow(_ i: StatusInputs) -> StatusRow {
    StatusRow(text: i.metalPresent ? "present" : "empty", ok: i.metalPresent)
}

// MARK: - The window's buttons, the Dock menu and the automatic start (main.swift)

/// What decides the window's buttons and the Dock menu's item (main.swift reads it from the window's state).
struct WindowActionInputs: Equatable {
    var gameFound = false, viaSteamOption = false, gameRunning = false, busy = false
    var stopping = false        // Skip or Quit waits for a file step, or the shader caches are being removed
    var launched = false        // the game was asked to start and has not appeared yet (or the first start is watched)
    var heldBack = false        // a remembered failure holds automatic work back: Rebuild reads "Try again"
}

/// The window's two buttons (since 2026-12-02 the Dock menu has Play only; Show Window, Rebuild shaders and the rows'
/// items went).
enum WindowAction: String, Equatable, CaseIterable {
    case play, rebuild
}

struct ActionItem: Equatable {
    let action: WindowAction
    let title: String
    let enabled: Bool
}

/// Whether the work must stop because Dota 2 appeared while it runs (the game watcher, main.swift): at once, so Dota
/// does not compete with the replays for Apple's cache; finished steps are kept. Not the app's own start on its way
/// (`launched`: the first-start watch), and not while a stop or a removal is ending.
func gameStopsWork(running: Bool, busy: Bool, launched: Bool, stopping: Bool) -> Bool {
    running && busy && !launched && !stopping
}

/// The failure of work stopped that way: an interruption (isInterruption), never remembered, no notification, no badge.
let gameStartedDuringWork = "Dota 2 was started during the work"

/// Play, or Skip and play while work runs; off while Dota runs, while a stop or a removal ends, and while a start is on
/// its way.
func playItem(_ i: WindowActionInputs) -> ActionItem {
    ActionItem(action: .play, title: i.busy && !i.launched ? "Skip and play" : "Play",
               enabled: (i.gameFound || i.viaSteamOption) && !i.gameRunning && !i.stopping && !i.launched)
}

/// Rebuild shaders ("Try again" after a remembered failure); also on in a copy that cannot rebuild (the click explains).
func rebuildItem(_ i: WindowActionInputs) -> ActionItem {
    ActionItem(action: .rebuild, title: i.heldBack && !i.busy ? "Try again" : "Rebuild shaders",
               enabled: !i.busy && !i.stopping && i.gameFound && !i.gameRunning)
}

/// The Dock icon's menu (owner, 2026-12-02): Play only, "Skip and play" while work runs, with the Play button's title and
/// conditions (the item clicks the button). The Dock icon itself shows the window.
func dockMenuItems(_ i: WindowActionInputs) -> [ActionItem] { [playItem(i)] }

/// Whether the game starts by itself now. Since 2026-11-27 there is no countdown: with "Start Dota 2 automatically" on
/// it starts at once at the two moments the app asks this, the check at the app's start finding nothing due and the end
/// of work (a rebuild, put-back, update check; also one the user started) that succeeded or found nothing due any more.
/// Never in the preview, while Dota runs, while a stop or a removal ends, while a start is on its way, when the game
/// cannot be found, and not after work that failed or was stopped (the window then shows why; Play starts it).
/// `optionHeld`: Option was held as the app opened (`NSEvent.modifierFlags` at launch): no automatic start in this
/// run of the app; Play still starts the game, and the next opening of the app starts it again.
func autoStartNow(setting: Bool, preview: Bool, gameRunning: Bool, stopping: Bool, launched: Bool, canStart: Bool, workFailed: Bool,
                  optionHeld: Bool = false) -> Bool {
    setting && !preview && !gameRunning && !stopping && !launched && canStart && !workFailed && !optionHeld
}

/// The line when Option held at the app's opening kept the automatic start from starting the game: after the work's
/// result when there is one (the text line is cut at its end; its tooltip has all of it).
/// Whether a copy of the app that Steam started as the game's launch option starts the game at once, without a window.
/// The user has already pressed Play (in Steam, or in an open window of the app, which asked Steam), so a window that
/// waits for another Play is only in the way. It starts at once when nothing is due, and also when another copy of the
/// app is open (that copy did the checks and chose to start). Only Steam's own Play with work due and no copy open
/// shows the window, so the work can be run or skipped there.
func launchOptionStartsAtOnce(viaSteamOption: Bool, otherCopyOpen: Bool, workDue: Bool) -> Bool {
    viaSteamOption && (otherCopyOpen || !workDue)
}

func autoStartSkippedNotice(after previous: String?) -> String {
    let line = "Automatic start skipped this time (Option held); press Play to start Dota 2."
    return previous.map { "\($0) \(line)" } ?? line
}

/// The tooltip of "Start Dota 2 automatically".
let autoStartTip = "Starts Dota 2 at once when the check finds nothing to do or the work has finished (not after a " +
    "failed or stopped rebuild). Hold Option while opening the app to skip it once."

/// "Close the app after Dota starts" (main.swift: the checkbox under "Start Dota 2 automatically"; off by default,
/// 2026-12-02).
let quitAfterStartKey = "quitAfterStart"
let quitAfterStartTip = "Quits the app once Dota 2 is running after the app started it (after the game's first start " +
    "is watched, when one is). Leave this off to merge Vulkan shaders when you quit Dota. A normal startup check only repairs the cache."

/// Whether the app quits now: the setting is on, the game the app asked to start is seen running (not at the request to
/// Steam, and not when the game was started elsewhere), the first start's watch is over, and no work or stop runs. Never
/// in the preview.
func quitAfterStartNow(setting: Bool, preview: Bool, startedByApp: Bool, gameRunning: Bool, watchingFirstStart: Bool,
                       busy: Bool, stopping: Bool) -> Bool {
    setting && !preview && startedByApp && gameRunning && !watchingFirstStart && !busy && !stopping
}

// MARK: - Building the shader caches automatically (main.swift: the checkbox above "Start Dota 2 automatically")

/// The setting "Build the shader caches automatically", the main window's checkbox above "Start Dota 2 automatically"
/// (UserDefaults; the key of the checkbox "Rebuild shader caches automatically when needed" it replaced on 2026-11-29 in
/// the same place, so a choice made there is kept). Off by default since
/// 2026-11-29 (owner's decision): opening the app, the check after the game quits and --quiet then
/// start no build, rebuild, rest of a build or update check; the window says what is due and Rebuild shaders starts it.
let autoBuildKey = "autoRebuild"
let autoBuildDefault = false

/// The tooltip of "Build the shader caches automatically" (it has no note line: the main window has no room for one).
let autoBuildTip = "Starts the shader work that is due (the first build, a rebuild after a Dota or macOS update, the rest " +
    "of the full set, the update check) by itself when the app opens and when the game quits. Off: the window says what " +
    "is due and how long it takes; press Rebuild shaders to start it. Putting back caches the app kept takes seconds and " +
    "always runs."

/// What is due, as the decision below needs it (main.swift fills it from CacheState).
struct DueWorkInputs: Equatable {
    var putBack = false         // the caches kept for this shader quality level go back (seconds; levelPlan.isPutBack)
    var restoreBlob = false     // the cache file the last rebuild installed goes back (seconds)
    var rebuild = false         // a rebuildReason: the first build, a rebuild, or the rest of a first tier (restDue)
    var updateDue = false       // the update check after a Dota update
    var unavailable = false     // this copy of the app cannot build (invokerUnavailable)
    var heldBack = false        // a remembered failure holds automatic work back
}

/// Whether the due work runs now (at the app's start, the check after the game quits, and the work the window starts).
/// The two put-backs always run: they take seconds and make the installed caches match the game again, and they need
/// no build. The rest runs when "Build the shader caches automatically" is on, or when the user asked for it
/// (`requested`: Rebuild shaders, Try again, Build the full set); a remembered failure holds it back unless asked for.
func dueWorkStartsNow(_ due: DueWorkInputs, autoBuild: Bool, requested: Bool) -> Bool {
    if due.restoreBlob || (due.putBack && !due.unavailable) { return true }
    guard !due.unavailable, due.rebuild || due.updateDue else { return false }
    return (autoBuild || requested) && (!due.heldBack || requested)
}

/// What Rebuild shaders asks for: the work that is due (also after a remembered failure: "Try again"), so a due update
/// check stays an update check and a wanted rest stays the rest, or, with nothing due, a rebuild from scratch.
enum RebuildRequest: Equatable { case dueWork, fromScratch }
func rebuildRequest(_ due: DueWorkInputs) -> RebuildRequest {
    due.heldBack || due.rebuild || due.updateDue ? .dueWork : .fromScratch
}

/// How long the window waits for the game to appear after Steam was asked to start it before Play is on again (Steam may
/// show a dialog, an update or a sign-in first; the first-start watcher gives up after 180 s the same way).
let launchWaitSeconds: TimeInterval = 120

// MARK: - The notification when work ends (WorkAlert.swift posts it)

/// Work shorter than this ends without a notification (a put-back, an update check that found little): the window was
/// just looked at, or nothing worth telling happened. The permission is asked for when work first runs this long.
let notifyThreshold: TimeInterval = 15

/// How the work ended, for the notification.
struct WorkEnd: Equatable {
    var failure: String?        // nil: done
    var ran: DueWork?           // what ran (nil: nothing ran: nothing due, another copy, check only)
    var rest = false            // the rest of a first tier ("Build the full set")
    var seconds: TimeInterval = 0
    var interruption = false    // a stop (Skip, Quit, the game started), not a failure (isInterruption, Update.swift)
}

/// The one-line text of the notification when work ends, or nil for none: none for work that did not run, ran under
/// `notifyThreshold`, was stopped by the user, or while the window is in front (`windowInFront`: visible, key, the app
/// active). Done: "Shader caches are ready." (a put-back, an update check, the full set have their own words; " Dota 2 is
/// starting." when the automatic start follows). Failed (also by failed shader libraries): "The rebuild failed: <reason>."
func workEndNotification(_ end: WorkEnd, windowInFront: Bool, gameStarting: Bool = false) -> String? {
    guard let ran = end.ran, !end.interruption, end.seconds >= notifyThreshold, !windowInFront else { return nil }
    let putBack = ran == .putBack || ran == .blob
    guard let failure = end.failure else {
        let done = putBack ? "Shader caches are put back and ready."
            : ran == .update ? "Shader caches are checked for the Dota update and ready."
            : end.rest ? "The full set of shader caches is ready." : "Shader caches are ready."
        return gameStarting ? "\(done) Dota 2 is starting." : done
    }
    let what = putBack ? "The put-back" : ran == .update ? "The update check" : end.rest ? "Building the full set" : "The rebuild"
    let reason = failure.count > 120 ? String(failure.prefix(119)) + "…" : failure
    return "\(what) failed: \(reason)."
}

/// Whether to ask for the permission to notify now: once per run of the app, when work has run `notifyThreshold` (the
/// first long work), never in the preview, with --quiet or without the window.
func askNotifyPermissionNow(workSeconds: TimeInterval, asked: Bool, windowMode: Bool) -> Bool {
    windowMode && !asked && workSeconds >= notifyThreshold
}

// MARK: - The game's first start after a rebuild (main.swift, watchFirstStart)

/// The first-start watcher's two lines: the text line and the small line. Its fraction is the growth of Apple's library
/// cache over the growth the rebuild measured (Core.swift, firstStartFile: within 6 % of the compile count), through
/// MonotonicFraction, shown as a whole percent like the work's; no time estimate (until 2026-11-27 "about 3 min left",
/// from one measured rate). nil: no growth yet (the game is still starting), so no number.
func firstStartLines(_ fraction: Double?) -> (text: String, small: String) {
    guard let f = fraction else { return ("Dota 2 is starting; it compiles its new shaders once, before the menu appears.", "") }
    return ("First start: Dota 2 compiles its new shaders once; later starts skip that.", percentText(f))
}

// MARK: - Pre-flight warnings (main.swift: the lines under the small line; SystemInfo.swift reads the facts)

/// What the warnings look at, from one SystemSampler sample and the main display (SystemInfo.swift, preflightInputs).
/// nil is not known and gives no warning. The levels are the rawValues of MemoryPressure and ThermalLevel.
struct PreflightInputs: Equatable {
    var lowPowerMode: Bool? = nil
    var memoryPressure: String? = nil   // normal, warning, critical
    var thermal: String? = nil          // nominal, fair, serious, critical
    var refreshHz: Int? = nil           // the main display's current rate (nil: the mode reports none)
    var maximumRefreshHz: Int? = nil    // the most it can do (NSScreen.maximumFramesPerSecond)
    var variableTopHz: Int? = nil       // a variable-refresh mode's top rate; nil for a fixed rate
}

/// At most this many warnings are shown; the order below decides which.
let preflightMaxLines = 3

/// The window's warnings before a session, one line each, in a fixed order (Low Power Mode, memory, heat, refresh
/// rate), at most `preflightMaxLines`; none when nothing is wrong or nothing is known. They never block or delay
/// anything. The words follow what macOS documents (Low Power Mode reduces energy use and speed; ProcessInfo's serious
/// and critical thermal states lower performance; memory pressure warning and critical mean memory is short), not a
/// measurement in the game: every number in docs/FINDINGS.md is on AC power in High Power mode (2026-11-25, "Power
/// mode"). Running on battery gives no warning: nothing in the log measured it.
func preflightWarnings(_ i: PreflightInputs) -> [String] {
    var lines: [String] = []
    if i.lowPowerMode == true {
        lines.append("Low Power Mode is on, which lowers performance; turn it off in System Settings > Battery.")
    }
    if let level = i.memoryPressure, level == "warning" || level == "critical" {
        lines.append("Memory is short (pressure \(level)); quit apps you do not need, see Activity Monitor.")
    }
    if let level = i.thermal, level == "serious" || level == "critical" {
        lines.append("The Mac is hot (thermal state \(level)), so macOS slows it down; let it cool down first.")
    }
    // a variable-refresh mode counts by its top rate: one that reaches the maximum is no warning
    if let now = i.variableTopHz ?? i.refreshHz, let most = i.maximumRefreshHz, now > 0, now < most {
        lines.append("The main display runs at \(now) Hz but can do \(most) Hz; set it in System Settings > Displays.")
    }
    return Array(lines.prefix(preflightMaxLines))
}

// MARK: - The window on a small screen

/// How much of the sections' height the window shows: all of it when the screen has the room, else what is left of the
/// screen's usable height after the window's fixed parts (`fixed`: title bar, the part above the sections, the buttons),
/// and the sections scroll. Never less than 120 points, so a section's rows stay reachable on any screen. `screen` nil
/// (no screen known): all of it.
func sectionsShownHeight(content: Double, screen: Double?, fixed: Double) -> Double {
    guard let screen = screen else { return content }
    return min(content, max(120, screen - fixed))
}

/// Whether the sections scroll (the shown height is less than theirs): then the scroll area gets a line at its top and
/// bottom edge and a scroll bar that shows without scrolling; otherwise the window is as before (no lines, no bar).
func sectionsOverflow(content: Double, shown: Double) -> Bool { shown < content - 0.5 }
