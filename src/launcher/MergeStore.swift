// Post-game Vulkan cache transactions. The rebuild lock serializes writers.
// The live file, installed copy and hash can be on different volumes. Publish
// each with a local rename and keep a verified undo record until all three agree.
import Foundation
import Darwin
import CryptoKit

struct MergeProblem: LocalizedError {
    var errorDescription: String?
    init(_ why: String) { errorDescription = why }
}

struct MergeStore {
    let cache: URL
    let live: URL
    private let files = FileManager.default
    var installed: URL { cache.appendingPathComponent("installed.blob") }
    var hash: URL { cache.appendingPathComponent("blob.sha") }
    var backup: URL { cache.appendingPathComponent("merge-backup") }
    private var marker: URL { backup.appendingPathComponent("pending") }
    var pending: Bool { files.fileExists(atPath: marker.path) }

    struct Receipt: Codable {
        let before, after, saved, stamp: String
    }

    func digest(_ file: URL) throws -> String {
        let attributes = try files.attributesOfItem(atPath: file.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular,
              let n = attributes[.size] as? NSNumber, (36...2_147_483_648).contains(n.intValue)
        else { throw MergeProblem("invalid shader cache file") }
        let bytes = try Data(contentsOf: file, options: .mappedIfSafe)
        return SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
    }

    private func checkedCopy(_ source: URL, to dest: URL, digest want: String) throws {
        try files.copyItem(at: source, to: dest)
        guard try digest(dest) == want else { throw MergeProblem("cache copy failed verification") }
    }

    private func replace(_ source: URL, at dest: URL, digest want: String, allowed: () -> Bool) throws {
        let tmp = dest.deletingLastPathComponent().appendingPathComponent(".merge-" + UUID().uuidString)
        defer { try? files.removeItem(at: tmp) }
        try checkedCopy(source, to: tmp, digest: want)
        guard allowed() else { throw MergeProblem("Dota started or the shader work stopped") }
        guard rename(tmp.path, dest.path) == 0 else { throw MergeProblem("could not replace \(dest.lastPathComponent)") }
    }

    private func record() throws -> Receipt {
        try JSONDecoder().decode(Receipt.self, from: Data(contentsOf: backup.appendingPathComponent("receipt.json")))
    }

    /// A single rotating backup. The original pre-launcher cache is never used as scratch space.
    func install(candidate: URL, saved: URL, receipt: Receipt, allowed: () -> Bool) throws {
        guard !pending, allowed(), try digest(installed) == receipt.before,
              try digest(live) == receipt.before, try digest(candidate) == receipt.after,
              try String(contentsOf: hash, encoding: .utf8) == String(receipt.before.prefix(16))
        else { throw MergeProblem("cache changed while merging") }
        let dir = cache.appendingPathComponent(".backup-" + UUID().uuidString)
        try files.createDirectory(at: dir, withIntermediateDirectories: false)
        defer { try? files.removeItem(at: dir) }
        try checkedCopy(installed, to: dir.appendingPathComponent("installed.blob"), digest: receipt.before)
        try checkedCopy(saved, to: dir.appendingPathComponent("dota-saved.blob"), digest: receipt.saved)
        try JSONEncoder().encode(receipt).write(to: dir.appendingPathComponent("receipt.json"))
        try Data().write(to: dir.appendingPathComponent("pending"))
        if files.fileExists(atPath: backup.path) {
            guard renamex_np(dir.path, backup.path, UInt32(RENAME_SWAP)) == 0 else {
                throw MergeProblem("could not rotate the merge backup")
            }
        } else {
            try files.moveItem(at: dir, to: backup)
        }
        // Any interruption here leaves the marker. Under the lock the next
        // writer restores the old pair before considering other cache work.
        try replace(candidate, at: installed, digest: receipt.after, allowed: allowed)
        try String(receipt.after.prefix(16)).write(to: hash, atomically: true, encoding: .utf8)
        try replace(candidate, at: live, digest: receipt.after, allowed: allowed)
        try files.removeItem(at: marker)
    }

    func restore(stamp: String, allowed: () -> Bool) throws {
        let r = try record()
        let old = backup.appendingPathComponent("installed.blob")
        guard allowed(), r.stamp == stamp, try digest(old) == r.before else {
            throw MergeProblem("merge backup is damaged, outdated or Dota is running")
        }
        if !pending {
            guard try String(contentsOf: hash, encoding: .utf8) == String(r.after.prefix(16)) else {
                throw MergeProblem("this backup does not belong to the current install")
            }
            try Data().write(to: marker, options: .atomic)
        }
        try replace(old, at: installed, digest: r.before, allowed: allowed)
        try String(r.before.prefix(16)).write(to: hash, atomically: true, encoding: .utf8)
        try replace(old, at: live, digest: r.before, allowed: allowed)
        try files.removeItem(at: marker)
    }
}
