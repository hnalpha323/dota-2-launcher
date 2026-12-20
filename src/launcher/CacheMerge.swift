// Only a game exit observed by the open launcher requests this work. Steam
// repairs, an ordinary startup check and --repair still use the saved copy.
import Foundation

let mergeStore = MergeStore(cache: installedBlobCopy.deletingLastPathComponent(), live: liveBlob)
var mergeNotice: String?

private func mergeStamp() -> Stamp? {
    guard let stamp = storedStamp(), !stamp.legacy,
          stamp == currentStamp(macos: macOSBuild(), list: stamp.set("list")) else { return nil }
    return stamp
}

/// Called under the rebuild lock, including when recovering an interrupted commit.
func undoCacheMerge() -> String? {
    Work.fileStep {
        guard let stamp = storedStamp(), mergeStore.pending || mergeStamp() == stamp else {
            return "The game, graphics settings or shader build changed. Check for updates first."
        }
        do {
            try mergeStore.restore(stamp: stamp.text, allowed: { !isRunning("dota2") })
            log("merge: restored the verified pre-merge cache")
            return nil
        } catch { return "Could not restore the merge backup. \(error.localizedDescription)" }
    }
}

private func checkedMerge(_ base: URL, _ saved: URL, into output: URL) throws {
    let result = run(helper("cachetool").path, ["checked-merge", output.path, base.path, saved.path],
                     environment: ["DYLD_LIBRARY_PATH": gameBin.path], work: true)
    guard result.status == 0, !result.output.contains("[mvk-error]"),
          fileSize(output) >= fileSize(base) else {
        log("merge: helper exit \(result.status) " + result.output.suffix(320))
        throw MergeProblem("the Vulkan helper rejected a cache")
    }
}

/// Preserve the changed file before the usual repair. The game is ready to
/// reopen with the known-good cache even if validation takes minutes or is skipped.
func mergeAfterGame(progress: @escaping (RebuildProgress) -> Void) -> String? {
    let dir = mergeStore.cache.appendingPathComponent(".merge-" + UUID().uuidString)
    defer { try? fm.removeItem(at: dir) }
    let saved = dir.appendingPathComponent("dota.blob")
    let candidate = dir.appendingPathComponent("combined.blob")
    let check = dir.appendingPathComponent("verified.blob")
    func allowed() -> Bool { !Work.stopped && !isRunning("dota2") }
    func say(_ text: String) {
        log("merge: " + text)
        mergeNotice = text
    }
    guard allowed() else { return "stopped" }
    let before: String
    do {
        before = try mergeStore.digest(installedBlobCopy)
        guard installedBlobHash() == String(before.prefix(16)) else { return "The installed cache changed." }
    } catch { return "Could not verify the installed shader cache." }

    var snapshot: (saved: String, stamp: String)?
    if let stamp = mergeStamp(), fileSize(liveBlob) >= 36 {
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: false)
            let savedHash = try mergeStore.digest(liveBlob)
            try fm.copyItem(at: liveBlob, to: saved)
            guard try mergeStore.digest(saved) == savedHash else { throw MergeProblem("Dota's file changed") }
            snapshot = (savedHash, stamp.text)
        } catch { log("merge: capture skipped. \(error.localizedDescription)") }
    }
    guard allowed() else { return "stopped" }
    if let failure = Work.fileStep({ placeBlob(installedBlobCopy) }) { return failure }
    guard let input = snapshot else {
        say("Restored the working cache. No compatible game save to merge.")
        return nil
    }
    do {
        let header = run(helper("cachetool").path, ["check", saved.path],
                         environment: ["DYLD_LIBRARY_PATH": gameBin.path], work: true)
        guard header.status == 0 else { throw MergeProblem("the saved file has an incompatible header") }
        progress(.preparing("Merging the Vulkan shaders Dota saved. The first check may take several minutes…"))
        log("merge: checking \(fileSize(saved)) saved bytes against \(fileSize(installedBlobCopy)) installed bytes")
        try checkedMerge(installedBlobCopy, saved, into: candidate)
        guard fileSize(candidate) > fileSize(installedBlobCopy) else {
            say("No new Vulkan shaders to keep. The working cache is ready.")
            return nil
        }
        guard allowed() else { return "stopped" }
        progress(.preparing("Verifying the merged shaders and saving the previous cache…"))
        // A second process must reload the entire result. Adding the base again
        // must leave the size unchanged, or the merge may have lost entries.
        try checkedMerge(candidate, installedBlobCopy, into: check)
        guard fileSize(check) == fileSize(candidate), mergeStamp()?.text == input.stamp else {
            throw MergeProblem("verification failed or the game changed during the merge")
        }
        let receipt = MergeStore.Receipt(before: before, after: try mergeStore.digest(candidate),
                                         saved: input.saved, stamp: input.stamp)
        try Work.fileStep {
            try mergeStore.install(candidate: candidate, saved: saved, receipt: receipt, allowed: allowed)
        }
        say("Saved new Vulkan shaders. The previous cache is backed up. (\(fileSize(candidate)) bytes installed)")
    } catch {
        log("merge: \(error.localizedDescription)")
        if mergeStore.pending, let failure = undoCacheMerge() { return failure }
        if !allowed() { return "stopped" }
        say("Merge skipped. The previous Vulkan cache is ready. See launcher.log for details.")
    }
    return nil
}
