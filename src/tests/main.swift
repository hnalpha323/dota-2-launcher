// Tests of the incremental rebuild's logic (launcher/Incremental.swift). `make -C src test`. No game, no network:
// the fixtures are small texts written here. Exit 0 when every check holds; each failure is printed.
import Foundation

// A child that holds the lock until it is killed (the crash test below).
if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--hold-lock" {
    let held = RebuildLock.acquire(URL(fileURLWithPath: CommandLine.arguments[2]))
    print(held.lock != nil ? "held" : "busy"); fflush(stdout)
    while true { sleep(60) }
}

var failures = 0, checks = 0
func check(_ ok: Bool, _ what: String, file: String = #file, line: Int = #line) {
    checks += 1
    if !ok { failures += 1; print("FAIL \(what) (tests/main.swift:\(line))") }
}
func section(_ name: String, _ body: () -> Void) { body(); print("ok   \(name)") }

let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("dota-2-launcher-tests-\(getpid())")
try? FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: tmp) }

// MARK: - Fingerprint and stamp

let manifestA = "S\tcore/shaders/vfx/a_vulkan_50_ps.vcs\t03929d0c\nM\tdota:materials/x.vmat_c\t11111111:hero:abcd\nH\tdota.vpk:maps/n.vmesh_c\t8b38e6b8\n"
let manifestB = manifestA.replacingOccurrences(of: "11111111", with: "22222222")
let manifestC = manifestA + "G\tdota:models/new.vmdl_c\t0000beef\n"

section("fingerprint: fixture manifests") {
    check(sha16(text: manifestA) == sha16(text: manifestA), "equal manifests have equal fingerprints")
    check(sha16(text: manifestA) != sha16(text: manifestB), "a changed CRC changes the fingerprint")
    check(manifestChanges(old: manifestA, new: manifestA).isEmpty, "no changes between equal manifests")
    check(manifestChanges(old: manifestA, new: manifestB) == ["M": 1], "one changed material")
    check(manifestChanges(old: manifestA, new: manifestC) == ["G": 1], "one new model")
}

func stamp(macos: String = "26B131", pathlen: String = "120,5", export: String = "e1", list: String = "l1", build: String = "6988",
           dirs: String = "d1", renderer: String = "r1", conventions: String = "c1") -> Stamp {
    var s = Stamp()
    s.env = [("macos", macos), ("moltenvk", "m1"), ("pathlen", pathlen), ("layout", "1"), ("conventions", conventions), ("invoker", "5")]
    s.set = [("export", export), ("quality", "0"), ("list", list)]
    s.hint = [("build", build), ("dirs", dirs), ("renderer", renderer)]
    return s
}

section("stamp: format, fields that changed, version 1") {
    let a = stamp()
    check(Stamp.parse(a.text) == a, "a v2 stamp reads back as written")
    check(a.text.hasPrefix("v2 env: macos=26B131 "), "the text starts with the version and env")
    check(a.changes(from: a).isEmpty, "no field changed")
    check(stamp(build: "6990").changes(from: a) == ["hint.build 6988 -> 6990"], "a new build is a hint change only")
    check(stamp(build: "6990").envChanges(a).isEmpty, "a new build does not touch env")
    check(a.envChanges(stamp(pathlen: "131,5")) == ["env.pathlen 120,5 -> 131,5"], "a moved Steam library changes env.pathlen")
    check(a.envChanges(stamp(conventions: "c2")) == ["env.conventions c1 -> c2"], "a new engine table forces a full rebuild (decision 3)")
    let v1 = Stamp.parse("macos=26B131 moltenvk=m1 build=6988 export=e1 conventions=c1 quality=0 invoker=5")!
    check(v1.legacy, "a version 1 stamp is read as legacy")
    check(v1.envChanges(a).isEmpty, "a v1 stamp with today's macOS, MoltenVK, table and rules: env unchanged")
    check(v1.envChanges(stamp(macos: "26C5")) == ["env.macos 26B131 -> 26C5"], "a v1 stamp still notices a new macOS")
    check(a.changes(from: v1).isEmpty, "the fields a v1 stamp lacks are not reported")
    check(Stamp.parse(nil) == nil && Stamp.parse("  ") == nil, "no stamp")
    check(a.with(\.set, "list", "l2").set("list") == "l2", "with() replaces a field")
}

// MARK: - Installed list and diff

func listText(_ g: [UInt64], _ c: [UInt64] = [], header: String = "pipelines=0") -> Data {
    var t = "# dota-2-launcher installed set 1\n# \(header)\n"
    for h in g { t += "g \(hex16(h))\n" }
    for h in c { t += "c \(hex16(h))\n" }
    return Data(t.utf8)
}

section("installed list: parse, digest, diff, quarantine") {
    let installed = PipelineSet.parse(listText([3, 1, 2, 0xffff_ffff_ffff_fff0], [7], header: "added_since_full=5 full=2026-11-25"))!
    check(installed.graphics == [1, 2, 3, 0xffff_ffff_ffff_fff0] && installed.compute == [7], "hashes are read and sorted")
    check(installed.header["added_since_full"] == "5", "the header is read")
    let same = PipelineSet.parse(listText([1, 2, 3, 0xffff_ffff_ffff_fff0], [7], header: "metal_bytes=9"))!
    check(same.digest == installed.digest, "the digest ignores the header")
    check(PipelineSet.parse(installed.serialized())!.digest == installed.digest, "a written list reads back")
    check(PipelineSet.parse(Data("g 12\n".utf8)) == nil, "a file without the magic line is refused")
    check(PipelineSet.parse(Data("# dota-2-launcher installed set 1\nx 0000000000000001\n".utf8)) == nil, "a bad line is refused")
    let current = PipelineSet.parse(listText([2, 3, 4, 5, 0xffff_ffff_ffff_fff0], [7, 8]))!
    let d = diffSets(installed: installed, current: current)
    check(d.newGraphics == [4, 5] && d.newCompute == [8], "new pipelines")
    check(d.goneGraphics == [1] && d.goneCompute.isEmpty, "gone pipelines")
    let q = diffSets(installed: installed, current: current, quarantined: [5])
    check(q.newGraphics == [4] && q.quarantinedLeftOut == 1, "quarantined pipelines are left out of the new ones")
    check(diffSets(installed: installed, current: installed).newCount == 0, "an equal list has nothing new")
    let qfile = tmp.appendingPathComponent("quarantine.txt")
    try? "0000000000000005 aa bb key1 2026-11-25T00:00:00Z\n0000000000000006 aa bb key2 2026-11-25T00:00:00Z\n".write(to: qfile, atomically: true, encoding: .utf8)
    check(readQuarantine(qfile, key: "key1") == [5], "only the quarantine lines of the current key count")
}

// MARK: - Decisions

section("decisions: thresholds") {
    var d = SetDiff()
    func decide(_ d: SetDiff, list: Int = 1000, header: [String: String] = [:], dead: Int = 0, modules: Int = 100, delta: Bool = false) -> UpdatePlan {
        decideAfterDiff(d, newListCount: list, header: header, newModules: 0, deadModules: dead, modules: modules, deltaEnabled: delta)
    }
    if case .listOnly = decide(d) {} else { check(false, "no new pipeline: list only") }
    d.goneGraphics = [1, 2]
    if case .listOnly(let why) = decide(d) { check(why.contains("2 pipelines gone"), "gone only: list only, says how many") } else { check(false, "gone only: list only") }
    d.newGraphics = Array(1...201)
    if case .full(let why) = decide(d) { check(why.contains("over 20%"), "more than 20% new: full rebuild") } else { check(false, "more than 20% new: full rebuild") }
    d.newGraphics = Array(1...200)
    if case .full(let why) = decide(d) { check(why.contains("off until a real Dota update is checked (test V5)"), "20% exactly, delta off: full rebuild naming V5") } else { check(false, "delta off: full") }
    check(decide(d, delta: true) == .delta(200, "200 new of 1000, 0 new modules"), "20% exactly, delta on: a delta")
    d.newGraphics = [1]
    if case .full(let why) = decide(d, header: ["added_since_full": "200"], delta: true) { check(why.contains("compaction"), "added since full over 20%: compaction") } else { check(false, "added since full") }
    if case .full(let why) = decide(d, dead: 11, modules: 100, delta: true) { check(why.contains("modules no longer used"), "dead modules over 10%: compaction") } else { check(false, "dead modules") }
    check(decide(d, dead: 10, modules: 100, delta: true) == .delta(1, "1 new of 1000, 0 new modules"), "dead modules at 10%: still a delta")
    d.newCompute = [9]
    if case .full(let why) = decide(d, delta: true) { check(why.contains("compute"), "a new compute pipeline: full rebuild (first version)") } else { check(false, "compute") }
    check(blobTooLarge(afterDelta: 126, fullBytes: 100), "cache file over 1.25x: compaction")
    check(!blobTooLarge(afterDelta: 125, fullBytes: 100), "cache file at 1.25x: fine")
    check(blobTooLarge(afterDelta: 2_100_000_000, fullBytes: 2_000_000_000), "cache file over 2,048 MB: compaction")
    check(metalCacheEmptied(current: 89, recorded: 100) && !metalCacheEmptied(current: 90, recorded: 100), "Apple's cache under 90%: emptied")
    check(!metalCacheEmptied(current: 0, recorded: 0), "nothing recorded: no verdict")
    check(UpdatePlan.nothing.summary == "nothing" && UpdatePlan.stampOnly("x").summary.hasPrefix("stamp only"), "plan texts")
}

// MARK: - Delta places and schedule

section("delta: places among the new members, spread schedule") {
    // hash, places m f b v, group ids m f b v pair
    let tsv = """
    0000000000000010\t1\t1\t1\t1\t0\t0\t0\t0\t0
    0000000000000020\t2\t1\t2\t2\t0\t1\t0\t0\t0
    0000000000000030\t3\t1\t3\t3\t0\t2\t0\t0\t0
    0000000000000040\t1\t1\t1\t4\t1\t3\t1\t0\t1
    0000000000000050\t1\t1\t1\t1\t2\t4\t2\t1\t2

    """
    let rows = parseGroups(tsv)
    check(rows.count == 5 && rows.allSatisfy(\.hasGroupIds), "groups.tsv rows with group ids")
    check(parseGroups("0000000000000010\t1\t1\t1\t1\n").first?.hasGroupIds == false, "an older groups.tsv has no group ids")
    let full = spreadSchedule(rows)
    check(full.map(\.name) == ["v1", "v2", "v3", "v4", "b1", "b2", "b3", "f1", "m2"], "the full schedule's order (v, b 1-9, f 1-3, m 2)")
    check(full.first { $0.name == "v1" }?.hashes == [0x10, 0x50], "v1 holds the first member of every v group")
    let placed = deltaPlaces(rows, members: [0x30, 0x40, 0x50])!
    check(placed.map(\.hash) == [0x30, 0x40, 0x50], "only the new pipelines, in hash order")
    check(placed.map { Int($0.place[3]) } == [1, 2, 1], "v places counted among the new members of each v group")
    check(placed.map { Int($0.place[0]) } == [1, 1, 1], "m places: one new member per m group")
    check(spreadSchedule(placed).map(\.name) == ["v1", "v2", "b1", "f1"], "the delta's schedule is the largest new count per group")
    check(deltaPlaces(parseGroups("0000000000000010\t1\t1\t1\t1\n"), members: [0x10]) == nil, "no group ids: no delta places")
}

section("spread passes: the v series stops after 8 passes in a row that added nothing") {
    func run(_ added: [String: Bool?], _ names: [String]) -> (ran: [String], skipped: Int) {
        var c = SpreadCutoff(), ran: [String] = []
        for n in names { if c.skips(n) { continue }; ran.append(n); c.record(n, added: added[n] ?? false) }
        return (ran, c.skipped)
    }
    let v = (1...30).map { "v\($0)" }, tail = ["b1", "b2", "f1", "f2", "f3", "m2"]
    // the first tier on build 6997: v1-v19 add, v20 on nothing
    var added: [String: Bool?] = [:]
    for k in 1...19 { added["v\(k)"] = true }
    let a = run(added, v + tail)
    check(a.ran == (1...27).map { "v\($0)" } + tail, "v1-v27 run (v20-v27 empty), v28 on skipped, b, f and m all run")
    check(a.skipped == 3, "the skipped passes are counted")
    // an entry after 7 empty passes resets the count
    added = ["v1": true, "v9": true]
    let b = run(added, v)
    check(b.ran == (1...17).map { "v\($0)" }, "7 empty, one adds, then 8 empty: stop after v17")
    // not known (no Metal folder): never stops
    var unknown: [String: Bool?] = [:]
    for n in v { unknown[n] = .some(nil) }
    check(run(unknown, v).ran == v, "a pass whose effect is not known counts as adding")
    // b, f and m passes neither count nor are skipped
    check(run([:], ["b1", "b2", "b3", "b4", "b5", "b6", "b7", "b8", "b9", "v1"]).ran.count == 10, "only v passes count toward the stop")
}

// MARK: - Failure memory

section("failure memory: no retry of a deterministic failure, back-off for others") {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    var m = FailureMemory()
    check(m.allowsAutomaticTry("k", now: t0), "nothing remembered: allowed")
    m.record("k", kind: .deterministic, note: "4 shader libraries failed to compile", now: t0)
    check(!m.allowsAutomaticTry("k", now: t0.addingTimeInterval(365 * 86_400)), "deterministic: never automatically for this key")
    check(m.allowsAutomaticTry("other key", now: t0), "a new key (new game files, macOS, app) is tried")
    var t = FailureMemory()
    t.record("x", kind: .transient, note: "replay failed (exit 6)", now: t0)
    check(t.allowsAutomaticTry("x", now: t0.addingTimeInterval(1)), "first transient failure: one retry at the next launch")
    t.record("x", kind: .transient, note: "replay failed (exit 6)", now: t0)
    check(!t.allowsAutomaticTry("x", now: t0.addingTimeInterval(86_399)) && t.allowsAutomaticTry("x", now: t0.addingTimeInterval(86_400)), "second: not before 1 day")
    t.record("x", kind: .transient, note: "replay failed (exit 6)", now: t0)
    check(!t.allowsAutomaticTry("x", now: t0.addingTimeInterval(7 * 86_400 - 1)) && t.allowsAutomaticTry("x", now: t0.addingTimeInterval(7 * 86_400)), "third: not before 7 days")
    t.record("x", kind: .transient, note: "again", now: t0)
    check(t.entry("x")?.count == 4 && t.entry("x")?.next == t0.addingTimeInterval(7 * 86_400), "later ones: 7 days")
    t.record("x", kind: .deterministic, note: "2 shader libraries failed", now: t0)
    check(t.entry("x")?.kind == .deterministic && t.entry("x")?.next == nil, "a deterministic failure overrides the back-off")
    let file = tmp.appendingPathComponent("failures.txt")
    try? m.write(file)
    let back = FailureMemory.read(file)
    check(back.entry("k")?.note == "4 shader libraries failed to compile" && back.entry("k")?.kind == .deterministic && back.entry("k")?.next == nil, "written and read back")
    m.clear("k")
    try? m.write(file)
    check(!FileManager.default.fileExists(atPath: file.path), "cleared: the file goes")
    check(FailureMemory.read(tmp.appendingPathComponent("absent.txt")).entries.isEmpty, "no file: nothing remembered")
}

// MARK: - Quarantine search

section("quarantine: finding the failing shader pairs") {
    var calls = 0
    check(findFailingPairs(Array(0..<16)) { _ in calls += 1; return true }.isEmpty && calls == 1, "a clean delta needs one test")
    check(findFailingPairs(Array(0..<16)) { !$0.contains(5) } == [5], "one bad pair is found")
    check(findFailingPairs(Array(0..<16)) { !$0.contains(5) && !$0.contains(12) } == [5, 12], "two bad pairs are found")
    let coarse = findFailingPairs(Array(0..<256), rounds: 2) { !$0.contains(100) }
    check(coarse.contains(100) && coarse.count == 64, "after the rounds run out the suspect group is quarantined whole")
    check(findFailingPairs([1, 2, 3, 4]) { !($0.contains(1) && $0.contains(4)) } == [1, 2, 3, 4], "a failure that needs two halves keeps the group whole")
    var probes: [[Int]] = []
    check(findFailingPairs(Array(0..<16), knownFailing: true) { probes.append($0); return !$0.contains(5) } == [5]
          && !probes.contains(Array(0..<16)), "a replay that just failed: the whole set is not probed again")
}

// MARK: - Staleness

section("staleness: new families past the thresholds, renderer changed") {
    let baseline = EngineBaseline.parse("# learned build=6988\nrenderer libscenesystem.dylib aaaa\nknown stickers 7122\nknown error 23\n")
    check(baseline.learnedBuild == "6988" && baseline.known == ["stickers", "error"], "the baseline file is read")
    let report = FamilyReport.parse("# families without engine rows; materials 29145\nstickers\t7122\nerror\t23\n")
    check(report.materials == 29145 && report.missing.count == 2, "the derivation's report is read")
    let none = staleness(report, baseline: baseline, renderer: ["libscenesystem.dylib": "aaaa"])
    check(none.newFamilies.isEmpty && !none.warns() && !none.rendererChanged, "on the learned build: 0 new families, no warning")
    let two = staleness(FamilyReport.parse("# x; materials 29145\nstickers\t7122\nnew_a\t5\nnew_b\t5\n"), baseline: baseline, renderer: ["libscenesystem.dylib": "bbbb"])
    check(two.newFamilies == ["new_a", "new_b"] && !two.warns() && two.rendererChanged, "2 families, 10 materials: no warning; renderer changed")
    check(staleness(FamilyReport.parse("# x; materials 29145\na\t1\nb\t1\nc\t1\n"), baseline: baseline, renderer: [:]).warns(), "3 new families: warning")
    check(staleness(FamilyReport.parse("# x; materials 29145\na\t20\n"), baseline: baseline, renderer: [:]).warns(), "20 materials: warning")
    check(staleness(FamilyReport.parse("# x; materials 1000\na\t5\n"), baseline: baseline, renderer: [:]).warns(), "0.5% of all materials: warning")
}

// MARK: - The lock

section("lock: one at a time, no stale lock after a crash") {
    let file = tmp.appendingPathComponent("caches/rebuild.lock")
    let first = RebuildLock.acquire(file)
    check(first.lock != nil, "the first copy gets the lock")
    let second = RebuildLock.acquire(file)
    check(second.lock == nil && second.holder == getpid(), "a second one is refused and told who holds it")
    first.lock?.release()
    let third = RebuildLock.acquire(file)
    check(third.lock != nil, "after release it is free again")
    third.lock?.release()
    // another process holds it, then dies without releasing (kill -9)
    let child = Process()
    child.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
    child.arguments = ["--hold-lock", file.path]
    let pipe = Pipe()
    child.standardOutput = pipe
    try? child.run()
    let said = String(decoding: pipe.fileHandleForReading.readData(ofLength: 5), as: UTF8.self)
    check(said.hasPrefix("held"), "the other process holds the lock")
    let busy = RebuildLock.acquire(file)
    check(busy.lock == nil && busy.holder == child.processIdentifier, "while it lives the lock is refused, with its pid")
    kill(child.processIdentifier, SIGKILL)
    child.waitUntilExit()
    let after = RebuildLock.acquire(file)
    check(after.lock != nil, "after a crash the lock is free (no stale lock)")
    after.lock?.release()
    let blocked = tmp.appendingPathComponent("not-a-folder")
    FileManager.default.createFile(atPath: blocked.path, contents: Data())
    let unopened = RebuildLock.acquire(blocked.appendingPathComponent("rebuild.lock"))
    check(unopened.lock == nil && unopened.openFailure != nil, "a lock file that cannot be opened says so (not another copy)")
}

// MARK: - Shader quality levels

section("quality: the export manifest names its level") {
    let q0 = "S\tcore/shaders/vfx/a_vulkan_50_ps.vcs\t03929d0c\nM\tdota:materials/x.vmat_c\t11111111:hero:abcd\n"
    let q1 = "S\tcore/shaders/vfx/a_vulkan_50_ps.vcs\t03929d0c\nM\tdota:materials/x.vmat_c\t11111111:hero:abcd:q1\n"
    let failedFirst = "M\tdota:materials/y.vmat_c\t22222222:hero:abcd:q1:failed\n" + q1
    check(exportQuality(manifest: q0) == 0, "a material version without a level tag: quality 0")
    check(exportQuality(manifest: q1) == 1, "\":q1\" at the end: quality 1")
    check(exportQuality(manifest: failedFirst) == 1, "a failed material is skipped, the next one names the level")
    check(exportQuality(manifest: "S\tx\t1\n") == nil, "no material: no level")
    check(manifestChanges(old: q0, new: q1) == ["M": 1], "the other level changes every material's version (re-read on a flip)")
}

section("quality: the engine table's digest per level") {
    let base = "# table\nout\ta\t\t1|2|3|0,15|tri\n"
    let tagged = base + "q1:# learned at quality 1\nq1:out\tb\t\t4|5|6|0,15|tri\n"
    check(engineTableDigest(tagged, quality: 0) == sha16(text: base), "level 0 reads the table without its q1: lines, byte for byte")
    check(engineTableDigest(tagged, quality: 1) == sha16(text: tagged), "level 1 reads all of it")
    check(engineTableDigest(base, quality: 0) == sha16(text: base) && engineTableDigest(base, quality: 1) == sha16(text: base), "no tagged line: the file's digest at every level")
    check(engineTableDigest("q2:x\n" + base, quality: 1) == sha16(text: base), "q2: lines are left out at level 1")
    check(engineTableDigest("quality\n" + base, quality: 0) == sha16(text: "quality\n" + base), "a line that only starts with q is kept")
}

section("quality: level selection and the flip") {
    let at0 = stamp(), at1 = stamp().with(\.set, "quality", "1")
    let kept1 = at1.with(\.set, "list", "k1")
    func plan(_ stored: Stamp, _ now: Stamp, parked: Stamp? = nil, intact: Bool = true, metal: Int = 100, parkedMetal: Int = 100) -> LevelPlan {
        levelPlan(stored: stored, now: now, parked: parked, parkedIntact: intact, metalNow: metal, parkedMetal: parkedMetal)
    }
    check(plan(at0, at0) == .same, "same level: nothing to do")
    check(plan(at1, at1, parked: at0) == .same, "same level 1: nothing, whatever is kept")
    check(plan(at0, at1) == .rebuild(from: 0, to: 1), "0 -> 1 with nothing kept: full rebuild for 1")
    check(plan(at1, at0) == .rebuild(from: 1, to: 0), "1 -> 0 with nothing kept: full rebuild for 0")
    check(plan(at0, at1, parked: kept1) == .putBack(1), "0 -> 1 with level 1 kept and nothing else changed: put back")
    check(plan(at0, at1, parked: kept1, intact: false) == .rebuild(from: 0, to: 1), "kept cache file damaged: rebuild")
    check(plan(at0, at1, parked: kept1, metal: 80, parkedMetal: 100) == .rebuild(from: 0, to: 1), "Apple's cache emptied since: rebuild")
    check(plan(at0, at1, parked: kept1.with(\.hint, "build", "6989")) == .rebuild(from: 0, to: 1), "kept caches of another game build: rebuild")
    check(plan(at0, at1, parked: kept1.with(\.env, "macos", "26C5")) == .rebuild(from: 0, to: 1), "kept caches of another macOS: rebuild")
    check(plan(at0, at1, parked: kept1.with(\.env, "conventions", "c2")) == .rebuild(from: 0, to: 1), "kept caches of another engine table: rebuild")
    check(plan(at0, at1, parked: at1.with(\.set, "list", "-")) == .rebuild(from: 0, to: 1), "kept caches without a list: rebuild")
    check(plan(at0, at1, parked: kept1.with(\.set, "quality", "0")) == .rebuild(from: 0, to: 1), "kept caches of the wrong level: rebuild")
    var noQuality = at0; noQuality.set = noQuality.set.filter { $0.key != "quality" }
    check(plan(noQuality, at1) == .same, "a stamp without a level is not a flip")
    check(at0.envChanges(at1).isEmpty, "the level is not in env: a flip is not a full-rebuild reason by itself")
    // keeping a level aside after a run: compared with that level's own stamp of now (table and rules are per level)
    let q0 = at0.with(\.env, "conventions", "t0"), q1 = at1.with(\.env, "conventions", "t1").with(\.env, "invoker", "6")
    check(q0.envChanges(q1).count == 2, "the two levels' stamps differ in env (table digest and rules version)")
    check(keepParkedLevel(kept: q0, installed: q1, keptLevelNow: q0), "level 0 kept, level 1 installed, nothing changed: kept")
    check(keepParkedLevel(kept: q1, installed: q0, keptLevelNow: q1), "level 1 kept, level 0 installed, nothing changed: kept")
    check(!keepParkedLevel(kept: q0, installed: q1, keptLevelNow: q0.with(\.env, "macos", "26C5")), "kept level, macOS changed: removed")
    check(!keepParkedLevel(kept: q1, installed: q0, keptLevelNow: q1.with(\.env, "conventions", "t1b")), "kept level, its own table changed: removed")
    check(!keepParkedLevel(kept: q1, installed: q0, keptLevelNow: q1.with(\.env, "invoker", "7")), "kept level, its own rules changed: removed")
    check(!keepParkedLevel(kept: q1, installed: q0.with(\.hint, "build", "6989"), keptLevelNow: q1), "kept level of another game build: removed")
    check(!keepParkedLevel(kept: q0, installed: q0, keptLevelNow: q0), "the level now installed: removed")
    check(!keepParkedLevel(kept: nil, installed: q0, keptLevelNow: q1), "no stamp kept: removed")
    check(levelChangeText(.same) == nil, "no text without a change")
    check(levelChangeText(.rebuild(from: 0, to: 1))?.contains("(about half an hour on an M4 Pro") == true, "0 -> 1: says why and about how long (the first tier)")
    check(levelChangeText(.rebuild(from: 1, to: 0))?.contains("(about 12 minutes on an M4 Pro") == true, "1 -> 0: says why and about how long (the first tier)")
    check(levelChangeText(.putBack(0))?.contains("put back") == true, "put back: says so")
}

section("quality: Apple's Metal cache kept with a level") {
    let at0 = stamp(), at1 = stamp().with(\.set, "quality", "1")
    let built0 = at0.with(\.set, "list", "x9") // the same level, other caches
    // when a rebuild stages a copy
    check(metalStagingPlan(installed: at0, target: at1, staged: nil, stagedExists: false, replayStarted: false) == .init(discard: false, stage: true),
          "another level, nothing staged, no replay yet: copy the installed level's folder")
    check(metalStagingPlan(installed: at0, target: at1, staged: nil, stagedExists: false, replayStarted: true) == .init(discard: false, stage: false),
          "resumed after a replay and no copy: never copy a folder holding the new level's entries")
    check(metalStagingPlan(installed: at0, target: at1, staged: at0, stagedExists: true, replayStarted: true) == .init(discard: false, stage: false),
          "resumed with the copy of the installed caches: keep it, no new copy")
    check(metalStagingPlan(installed: at0, target: at1, staged: built0, stagedExists: true, replayStarted: false) == .init(discard: true, stage: true),
          "a copy of other caches, no replay yet: replace it")
    check(metalStagingPlan(installed: at0, target: at1, staged: nil, stagedExists: true, replayStarted: false) == .init(discard: true, stage: true),
          "a copy without its stamp: replace it")
    check(metalStagingPlan(installed: at0, target: at0, staged: at0, stagedExists: true, replayStarted: false) == .init(discard: true, stage: false),
          "a rebuild at the installed level: no copy, an old one removed")
    check(metalStagingPlan(installed: nil, target: at1, staged: nil, stagedExists: false, replayStarted: false) == .init(discard: false, stage: false),
          "no caches installed: nothing to copy")
    check(stagedMetalValid(staged: at0, installed: at0) && !stagedMetalValid(staged: at0, installed: at1) && !stagedMetalValid(staged: nil, installed: at0),
          "a copy belongs only to the caches with its stamp")
    check(metalWritingSteps.contains("metal-staged") && metalWritingSteps.contains("tier-replay"), "the steps after which the folder holds the new level")
    // put back with and without a kept folder
    let kept1 = at1.with(\.set, "list", "k1")
    check(levelPlan(stored: at0, now: at1, parked: kept1, parkedIntact: true, metalNow: 10, parkedMetal: 100, parkedHasMetalCache: true) == .putBack(1),
          "Apple's cache emptied since, but its folder is kept with the level: put back")
    check(levelPlan(stored: at0, now: at1, parked: kept1, parkedIntact: true, metalNow: 10, parkedMetal: 100) == .rebuild(from: 0, to: 1),
          "Apple's cache emptied and no kept folder (an older version kept the level): rebuild, as before")
    check(levelPlan(stored: at0, now: at1, parked: kept1, parkedIntact: true, metalNow: 100, parkedMetal: 100) == .putBack(1),
          "no kept folder, Apple's cache intact: put back, as before")
    // the file steps, on folders in the test's temporary folder
    let fm = FileManager.default
    let root = tmp.appendingPathComponent("metal-test")
    func folder(_ name: String, _ content: String) -> URL {
        let d = root.appendingPathComponent(name)
        try? fm.removeItem(at: d)
        try? fm.createDirectory(at: d.appendingPathComponent("sub"), withIntermediateDirectories: true)
        try? content.write(to: d.appendingPathComponent("sub/functions.data"), atomically: true, encoding: .utf8)
        return d
    }
    func content(_ d: URL) -> String? { try? String(contentsOf: d.appendingPathComponent("sub/functions.data"), encoding: .utf8) }
    let live = root.appendingPathComponent("live"), aside = root.appendingPathComponent("aside"), left = root.appendingPathComponent("kept0/metal")
    _ = folder("live", "level 1")
    check(cloneFolder(live, to: root.appendingPathComponent("clone")) && content(root.appendingPathComponent("clone")) == "level 1"
          && !fm.fileExists(atPath: root.appendingPathComponent("clone.partial").path), "a folder copy is complete, with no partial left")
    check(!cloneFolder(root.appendingPathComponent("missing"), to: root.appendingPathComponent("clone2"))
          && !fm.fileExists(atPath: root.appendingPathComponent("clone2").path), "copying a missing folder fails and leaves nothing")
    var kept = folder("kept", "level 0")
    var notes = putBackMetalFolders(live: live, kept: kept, leftTo: left, staged: nil, aside: aside)
    check(content(live) == "level 0" && content(left) == "level 1" && !fm.fileExists(atPath: kept.path) && !fm.fileExists(atPath: aside.path),
          "put back: the kept folder becomes the live one, the live one is kept with the level left")
    check(notes.first?.hasPrefix("put back") == true, "put back: says so")
    _ = folder("live", "level 1 with entries of a stopped rebuild")
    kept = folder("kept", "level 0")
    let staged = folder("staged", "level 1 before that rebuild")
    _ = putBackMetalFolders(live: live, kept: kept, leftTo: left, staged: staged, aside: aside)
    check(content(live) == "level 0" && content(left) == "level 1 before that rebuild" && !fm.fileExists(atPath: aside.path),
          "put back with a staged copy: the copy from before the stopped rebuild is kept, not the live folder")
    _ = folder("live", "level 1")
    notes = putBackMetalFolders(live: live, kept: root.appendingPathComponent("none"), leftTo: left, staged: nil, aside: aside)
    check(content(live) == "level 1" && content(left) == "level 1" && notes.first?.contains("older version") == true,
          "no kept folder: the live one stays, a copy is kept with the level left, the log says Apple's entries may be incomplete")
    _ = folder("live", "level 1")
    kept = folder("kept", "level 0")
    _ = putBackMetalFolders(live: live, kept: kept, leftTo: nil, staged: nil, aside: aside)
    check(content(live) == "level 0" && !fm.fileExists(atPath: aside.path), "the level left not kept: its folder is removed")
    try? fm.removeItem(at: live); try? fm.removeItem(at: left)
    kept = folder("kept", "level 0")
    notes = putBackMetalFolders(live: live, kept: kept, leftTo: left, staged: nil, aside: aside)
    check(content(live) == "level 0" && !fm.fileExists(atPath: left.path) && notes.contains { $0.contains("was missing") },
          "no live folder: the kept one is put back and not copied as the level left's")
    try? fm.removeItem(at: root.appendingPathComponent("gone"))
    do { try swapFolder(live: live, kept: root.appendingPathComponent("gone"), aside: aside); check(false, "swap with a missing kept folder fails") }
    catch { check(content(live) == "level 0", "a failed swap moves the live folder back") }
    check(folderBytes(live) == "level 0".utf8.count, "folder size counts the files")
}

section("first tier: the tier list, the two-step split, the state") {
    var set = PipelineSet()
    set.graphics = [1, 2, 3, 4, 5, 6, 7, 8]
    set.compute = [100, 200]
    let tierText_ = "# dota-2-launcher tier 1\n# pipelines=3 of=8 static_rows=10 static_unresolved=0 flag_rows=5 flag_unresolved=0\n" +
        "0000000000000003\n0000000000000001\n0000000000000006\n"
    guard let tier = TierList.parse(tierText_) else { check(false, "the tier list reads"); return }
    check(tier.graphics == [1, 3, 6] && tier.header["pipelines"] == "3", "the tier list reads, sorted, with its header")
    check(TierList.parse("0000000000000001\n") == nil, "a tier list without its first line is not one")
    check(TierList.parse("# dota-2-launcher tier 1\nnot a hash\n") == nil, "a malformed line: no tier (one step)")
    guard let split = tierSplit(set: set, tier: tier) else { check(false, "the split exists"); return }
    check(split.first.graphics == [1, 3, 6] && split.first.compute == [100, 200], "step 1: the tier and every compute pipeline")
    check(split.rest == [2, 4, 5, 7, 8], "step 2: the rest of the graphics pipelines")
    var both = split.first
    both.graphics = uniqueSorted((both.graphics + split.rest).sorted())
    check(both.digest == set.digest, "the two steps together are the full set, hash for hash")
    check(split.first.digest != set.digest, "the tier's list is not the full set's (its stamp names another list)")
    check(tierSplit(set: set, tier: nil) == nil, "no tier list (missing or stale table): one step, as before")
    check(tierSplit(set: set, tier: TierList(graphics: [], header: [:])) == nil, "an empty tier: one step")
    check(tierSplit(set: set, tier: TierList(graphics: [1, 9], header: [:])) == nil, "a hash the set does not have (another derivation): one step")
    check(tierSplit(set: set, tier: TierList(graphics: [1, 2, 3, 4, 5], header: [:])) == nil, "a tier over half the set: one step")
    check(tierSplit(set: set, tier: TierList(graphics: [1, 2, 3, 4], header: [:])) != nil, "exactly half: two steps")

    let state = TierState(stage: .tier, table: "t1", list: split.first.digest, tier: split.first.count, full: set.count, date: "2026-11-26T01:00:00Z")
    check(TierState.parse(state.text) == state, "the tier state reads back as written")
    check(TierState.parse(nil) == nil && TierState.parse("nonsense") == nil, "no state file: none (the same as a full set)")
    check(!restDue(state, stampList: split.first.digest), "the tier installed, the rest not asked for: nothing due (the first tier is a finished install)")
    check(tierOnlyInstalled(state, stampList: split.first.digest), "the tier installed, the stamp names its list: a first-tier install")
    var wanted = state; wanted.restWanted = true
    check(TierState.parse(wanted.text) == wanted && wanted.text.contains("rest=wanted"), "the wanted rest is kept in the state file")
    check(TierState.parse("stage=tier table=t list=l tier=1 full=2 date=-\n")?.restWanted == false, "a state file of before (no rest field): not wanted")
    check(restDue(wanted, stampList: split.first.digest), "the rest asked for: due")
    check(!restDue(wanted, stampList: set.digest) && !tierOnlyInstalled(state, stampList: set.digest),
          "the stamp names another list (the full set installed since): nothing due, not a first-tier install")
    var full = state; full.stage = .full; full.list = set.digest
    check(!restDue(full, stampList: set.digest), "the full set installed: nothing due")
    check(!restDue(nil, stampList: split.first.digest), "no state: nothing due")
    // a new tier table changes neither the stamp nor what is installed: only the state names the table
    var newTable = full; newTable.table = "t2"
    check(!restDue(newTable, stampList: set.digest), "a changed tier table does not make the installed full set due")
    let a = stamp(list: set.digest), b = stamp(list: set.digest)
    check(a.envChanges(b).isEmpty && a.changes(from: b).isEmpty, "the stamp has no tier table field (a new table never invalidates caches)")
    let text = tierText(wanted, quality: 0)
    check(text.contains("5 of 10") && text.contains("other 5") && text.contains("about 40 minutes"), "the window says what is installed, what is left and how long")
    check(tierText(wanted, quality: 1).contains("about 1 h 45 min"), "the rest at level 1: about 1 h 45 min (105 min measured)")
    check(tierOnlyText(state) == "first part installed (5 of 10 pipelines); the full set is optional", "--info's words for a finished first tier")
    let note = fullSetNote()
    check(note.contains("about 40 minutes more at shader quality 0") && note.contains("about 1 h 45 min at shader quality 1") && note.contains("Dota closed"),
          "the window row names the extra time at both levels")

    // the default: the first tier is the finished rebuild
    check(!rebuildWantsRest(installed: state, stampList: split.first.digest, sameLevel: true),
          "a rebuild (a forced one, say) over a finished first tier builds the tier anew, not the rest")
    check(rebuildWantsRest(installed: wanted, stampList: split.first.digest, sameLevel: true), "the rest asked for: the rebuild goes on from the installed tier")
    check(!rebuildWantsRest(installed: nil, stampList: nil, sameLevel: true), "no installed state: the first tier only")
    check(!rebuildWantsRest(installed: wanted, stampList: set.digest, sameLevel: true), "a wanted rest of caches replaced since does not count")
    check(!rebuildWantsRest(installed: wanted, stampList: split.first.digest, sameLevel: false),
          "a rest asked for at one level is not built by a rebuild for the other level")

    // estimates (FINDINGS 2026-11-26: the tier after 12.1 / 11.6 min at level 0, 32 / 29 min at level 1)
    check(rebuildEstimate(quality: 0) == "about 12 minutes" && rebuildEstimate(quality: 1) == "about half an hour", "the default rebuild: the first tier")
    check(rebuildEstimate(quality: 0, mode: .oneStep) == "about 45 minutes" && rebuildEstimate(quality: 1, mode: .oneStep) == "about 2 hours",
          "one step (no tier table)")
    check(tierEstimate(quality: 0) == ("about 12 minutes", "about 40 minutes") && tierEstimate(quality: 1) == ("about half an hour", "about 1 h 45 min"),
          "the two steps' estimates")

    // the update check with only the first tier installed: compared with the new derivation's first tier
    var newSet = set; newSet.graphics = [1, 2, 3, 4, 5, 6, 7, 8, 9]  // a Dota update added pipeline 9 outside the tier
    let newTier = TierList(graphics: [1, 3, 6], header: [:])
    let compare = updateCompareTier(installed: state, stampList: split.first.digest, current: newSet, tier: newTier)
    check(compare?.graphics == [1, 3, 6] && compare?.compute == [100, 200], "a first-tier install is compared with the new first tier")
    if let c = compare {
        let installedTier = split.first
        let d = diffSets(installed: installedTier, current: c)
        check(d.newCount == 0, "the full set's pipelines that are not installed are not new work")
        check(decideAfterDiff(d, newListCount: c.count, header: [:], newModules: 0, deadModules: 0, modules: 1, deltaEnabled: false) == .listOnly("the list is unchanged"),
              "nothing new in the tier: list only, no rebuild")
        let d2 = diffSets(installed: installedTier, current: newSet)
        check(decideAfterDiff(d2, newListCount: newSet.count, header: [:], newModules: 0, deadModules: 0, modules: 1, deltaEnabled: false) != .listOnly("the list is unchanged"),
              "(compared with the full set instead, the rest would be new work every time)")
        let after = tierStateAfterUpdate(wanted, tierList: c, full: newSet.count, table: "t2", date: "d")
        check(after.stage == .tier && after.list == c.digest && after.tier == 5 && after.full == 11 && after.table == "t2" && after.restWanted,
              "after the check the state names the new tier's list (the install stays a first tier)")
        check(tierOnlyInstalled(after, stampList: c.digest), "the stamp written with that list: still a first-tier install")
    }
    let grown = TierList(graphics: [1, 3, 6, 9], header: [:])
    check(updateCompareTier(installed: state, stampList: split.first.digest, current: newSet, tier: grown)?.graphics == [1, 3, 6, 9],
          "a new pipeline in the new tier is new work")
    check(updateCompareTier(installed: state, stampList: split.first.digest, current: newSet, tier: nil) == nil,
          "no usable tier in the new derivation: compared with the full set")
    check(updateCompareTier(installed: full, stampList: set.digest, current: newSet, tier: newTier) == nil, "the full set installed: compared with the full set")

    // a level set aside keeps its tier state, and the put-back restores it
    check(keptTierState(state, stampList: split.first.digest) == state, "a first tier set aside keeps its state (kept, not refused)")
    check(keptTierState(full, stampList: set.digest) == full, "a full set's state is kept with it")
    check(keptTierState(state, stampList: set.digest) == nil, "a state of other caches is not kept (the level counts as the full set)")
    check(keptTierState(nil, stampList: set.digest) == nil, "built in one step: no state")
    let at0 = stamp(list: split.first.digest), at1 = stamp().with(\.set, "quality", "1")
    check(levelPlan(stored: at1, now: at0, parked: at0, parkedIntact: true, metalNow: 100, parkedMetal: 100, parkedHasMetalCache: true) == .putBack(0),
          "a kept first tier is put back like a full set (the level plan does not look at the tier)")
    check(keepParkedLevel(kept: at0, installed: at1, keptLevelNow: at0), "and survives the prune")
}

// MARK: - The rebuild's name and the window's text after the due work

section("rebuild name by mode; the due work's result text") {
    check(rebuildWayText(mode: .firstTier).contains("the first tier (about 12 min"), "the default: the first tier")
    check(rebuildWayText(mode: .oneStep).contains("one step") && !rebuildWayText(mode: .oneStep).contains("first tier"),
          "no tier table: one step, no first tier named")

    check(dueWorkNotice(failure: nil, ran: .putBack, seconds: 9, interruption: false) == "Shader caches put back in 9 s.", "a put-back that ran")
    check(dueWorkNotice(failure: nil, ran: .blob, seconds: 2, interruption: false).hasPrefix("Shader caches put back"), "the cache file put back")
    check(dueWorkNotice(failure: nil, ran: .rebuild, seconds: 700, interruption: false) == "Shaders rebuilt in 700 s.",
          "a put-back that fell back to a rebuild says rebuilt (ran: .rebuild)")
    check(dueWorkNotice(failure: nil, ran: .update, seconds: 30, interruption: false).hasPrefix("Shaders checked for the Dota update"), "the update check")
    check(dueWorkNotice(failure: nothingDue, ran: nil, seconds: 0, interruption: true).hasPrefix("Nothing to do"), "nothing due any more")
    let other = dueWorkNotice(failure: otherWorkDue, ran: nil, seconds: 0, interruption: true)
    check(other.hasPrefix("Not started") && !other.contains("up to date"), "other work due: its own text, not \"up to date\"")
    check(dueWorkNotice(failure: "stopped", ran: .rebuild, seconds: 5, interruption: true).hasPrefix("Stopped (stopped)"), "a stop")
    check(dueWorkNotice(failure: "could not put back the kept caches: x", ran: .putBack, seconds: 1, interruption: false)
          .hasPrefix("Put-back failed (could not put back"), "a failed put-back: its own text")
    check(dueWorkNotice(failure: "replay failed (exit 1)", ran: .rebuild, seconds: 1, interruption: false).hasPrefix("Rebuild failed"), "a failed rebuild")
    check(dueWorkNotice(failure: "another copy of the app (process 1) is already rebuilding the shaders", ran: nil, seconds: 0, interruption: true)
          .hasPrefix("Not started: another copy"), "another copy holds the lock")
}

// MARK: - The window's instructions (Help.swift): shown only when their condition holds

section("in-app instructions: conditions and texts") {
    let page = "https://example.invalid/releases/latest"
    check(rebuildHelp(unavailable: nil, releasesPage: page) == nil, "a complete copy: Rebuild shaders rebuilds, no sheet")
    let missing = rebuildHelp(unavailable: "shader lister not built into this app", releasesPage: page)
    check(missing != nil, "a helper missing: the sheet instead of the rebuild")
    check(missing?.intro?.contains("shader lister not built into this app") == true, "the sheet names what is missing")
    check(missing?.linkURL == page && missing?.linkTitle != nil, "its one link is the Actions page")
    check(missing.map { !$0.body.contains("README") } == true, "no pointer to the README in the sheet")
    check(missing?.body.hasPrefix("Missing: shader lister") == true && missing?.body.contains("\n1. Download the zip") == true
          && missing?.body.contains("\n3. Or build it") == true, "the intro, then numbered steps")

    check(fullSetHelp(busy: false, gameRunning: false, quality: 0) == nil, "Dota closed, nothing running: Build the full set starts, no sheet")
    let game = fullSetHelp(busy: false, gameRunning: true, quality: 0)
    check(game?.title == "Quit Dota 2 first" && game?.steps.first == "Quit Dota 2.", "Dota running: quit it first")
    check(game?.steps.last?.contains(tierEstimate(quality: 0).rest) == true, "the last step gives the length at the level")
    check(fullSetHelp(busy: false, gameRunning: true, quality: 1)?.steps.last?.contains(tierEstimate(quality: 1).rest) == true,
          "the length follows the shader quality")
    let busy = fullSetHelp(busy: true, gameRunning: false, quality: 0)
    check(busy?.title == "Other work is running" && busy?.steps.count == 2, "other work running: wait for it, then press again")
    check(fullSetHelp(busy: true, gameRunning: true, quality: 0)?.steps.count == 3, "both: quit Dota, wait, press again")
    check(HelpText(title: "t", steps: ["only"]).body == "only", "one step is not numbered")
}

// MARK: - Overall progress, time left, the start-over confirmation (Incremental.swift, Help.swift)

section("step weights: the measured lengths and the estimate texts from them") {
    let first0 = RebuildPlan(kind: .firstTier, quality: 0), first1 = RebuildPlan(kind: .firstTier, quality: 1)
    check(first0.total == 32 + 84 + 148 + 459 + 3, "level 0 first tier: export, derivation, replay, 189 passes, install (726 s, 12.1 min measured)")
    check(first1.total == 1920, "level 1 first tier: 32.0 min measured")
    check(RebuildPlan(kind: .tierThenRest, quality: 0).total == first0.total + 690 + 1551 + 8, "level 0: the rest after the tier, 37.5 min measured")
    check(RebuildPlan(kind: .tierThenRest, quality: 1).total == 1920 + 6294, "level 1: the rest after the tier, 104.9 min measured")
    check(RebuildPlan(kind: .rest, quality: 0).steps == [.export, .derive, .restReplay, .restSpreads, .restInstall], "the rest alone derives again, then its three steps")
    check(RebuildPlan(kind: .oneStep, quality: 0).total == 32 + 84 + 872 + 1630 + 6, "one step at level 0: the app rebuild of the spread-schedule entry")
    check(RebuildPlan(kind: .tierThenRest, quality: 0).steps.count == 8 && RebuildPlan(kind: .firstTier, quality: 0).steps.count == 5, "plans' steps")
    check(first0.before(.replay) == 116 && first0.before(.export) == 0 && first0.before(.restReplay) == 0, "weight before a step (a step not in the plan: 0)")
    check(rebuildEstimate(quality: 0) == "about 12 minutes" && rebuildEstimate(quality: 1) == "about half an hour", "first tier estimates unchanged")
    check(rebuildEstimate(quality: 0, mode: .oneStep) == "about 45 minutes" && rebuildEstimate(quality: 1, mode: .oneStep) == "about 2 hours", "one step")
    check(tierEstimate(quality: 0) == ("about 12 minutes", "about 40 minutes") && tierEstimate(quality: 1) == ("about half an hour", "about 1 h 45 min"),
          "the tier and the rest, both levels")
    check(fullSetNote().contains("about 40 minutes more") && fullSetNote().contains("about 1 h 45 min at shader quality 1"), "the full-set note's lengths")
    check(rebuildWayText(mode: .oneStep).contains("about 45 minutes, about 2 hours at shader quality 1"), "the way's text from the same weights")
    check(aboutDuration(60) == "about a minute" && aboutDuration(24 * 60) == "about 24 minutes" && aboutDuration(30 * 60) == "about half an hour"
          && aboutDuration(42 * 60) == "about 40 minutes" && aboutDuration(60 * 60) == "about an hour" && aboutDuration(100 * 60) == "about 1 h 45 min",
          "rough lengths")
    check(dueEstimateText(first0) == "A rebuild takes about 12 minutes on an M4 Pro, with Dota closed.", "the estimate before a rebuild")
    check(dueEstimateText(RebuildPlan(kind: .rest, quality: 1)).hasPrefix("Building the rest takes about 1 h 45 min"), "the estimate before the rest")
    check(dueEstimateText(RebuildPlan(kind: .tierThenRest, quality: 1)) == "A rebuild takes about 2 h 15 min on an M4 Pro, the first part after about half an hour.",
          "the estimate before two steps")
}

section("overall fraction: kept and finished steps count as done; the running step by its own measure") {
    let t0 = Date(timeIntervalSince1970: 1_000_000)
    let plan = RebuildPlan(kind: .firstTier, quality: 0)
    var t = RebuildTracker()
    check(t.fraction(at: t0) == nil && t.shownFraction(at: t0) == nil, "nothing before the first step")
    t.begin(RebuildStepStart(plan: plan, step: .export), at: t0)
    check(t.fraction(at: t0) == 0, "the export at its start: 0")
    check(abs(t.ownFraction(at: t0.addingTimeInterval(16)) - 0.5) < 1e-9, "the export by elapsed / weight")
    check(t.ownFraction(at: t0.addingTimeInterval(300)) == 0.9, "capped at 0.9 until it ends")
    // resumed: the derivation and the replay were kept, the passes go on after 63 of 189
    t.begin(RebuildStepStart(plan: plan, step: .spreads, kept: [.derive, .replay], passesKept: 63, passes: 189), at: t0.addingTimeInterval(2))
    let atPasses = t.fraction(at: t0.addingTimeInterval(2))!
    check(abs(atPasses - (264 + 459.0 / 3) / 726) < 1e-9, "kept steps are done; the passes start at those kept")
    t.measured(0.2)
    check(t.fraction(at: t0.addingTimeInterval(3))! == atPasses, "a first measure below the kept passes does not move the bar back")
    t.measured(0.5)
    check(abs(t.fraction(at: t0.addingTimeInterval(4))! - (264 + 459 * 0.5) / 726) < 1e-9, "the counter over all passes")
    t.begin(RebuildStepStart(plan: plan, step: .install), at: t0.addingTimeInterval(200))
    check(abs(t.fraction(at: t0.addingTimeInterval(200))! - 723.0 / 726) < 1e-9, "the install counts 0 of its own")
    var r = RebuildTracker()
    r.begin(RebuildStepStart(plan: plan, step: .replay, kept: [.derive]), at: t0)
    r.measured(0.25)
    check(abs(r.fraction(at: t0)! - (116 + 37) / 726.0) < 1e-9, "a replay by compiled / total")
    r.measured(2)
    check(r.ownFraction(at: t0) == 1, "a count above the total stays at 1")
    var one = RebuildTracker()
    one.begin(RebuildStepStart(plan: RebuildPlan(kind: .tierThenRest, quality: 1), step: .restReplay, kept: [.derive, .replay, .spreads, .install]), at: t0)
    check(abs(one.fraction(at: t0)! - 1920.0 / 8214) < 1e-9, "the rest after an installed first tier")
}

section("put-backs, the update check and the delta: plans, weights, fractions") {
    let t0 = Date(timeIntervalSince1970: 1_500_000)
    check(RebuildPlan(kind: .putBack, quality: 0).steps == [.export, .putBack] && RebuildPlan(kind: .putBack, quality: 0).total == 10, "put-back to level 0: 10 s")
    check(RebuildPlan(kind: .putBack, quality: 1).total == 21, "put-back to level 1: 21 s measured")
    check(RebuildPlan(kind: .blob, quality: 0).steps == [.putBack] && RebuildPlan(kind: .blob, quality: 1).total == 5, "the kept cache file alone")
    check(RebuildPlan(kind: .updateCheck, quality: 0).steps == [.export, .checkDerive] && RebuildPlan(kind: .updateCheck, quality: 0).total == 32 + 39,
          "the update check: the export and the list (38.8 s measured)")
    check(RebuildPlan(kind: .updateCheck, quality: 1).total == 6 + 87, "the update check at level 1: the list an estimate")
    let delta = RebuildPlan(kind: .delta, quality: 0)
    check(delta.steps == [.export, .checkDerive, .derive, .deltaReplay, .deltaSpreads, .install] && delta.total == 32 + 39 + 84 + 14 + 203 + 3,
          "the delta: the check, the database, 217 s of replay and passes (--delta-run, test V1), the install")
    for kind in [RebuildPlanKind.putBack, .blob, .updateCheck] {
        var p = RebuildTracker()
        let plan = RebuildPlan(kind: kind, quality: 0)
        p.begin(RebuildStepStart(plan: plan, step: plan.steps.last!), at: t0)
        let early = p.shownFraction(at: t0.addingTimeInterval(1))!, late = p.shownFraction(at: t0.addingTimeInterval(600))!
        check(early > plan.before(plan.steps.last!) / plan.total - 1e-9 && late > early && late < 1, "\(kind): the last step moves by time, below 100 %")
    }
    var d = RebuildTracker()
    d.begin(RebuildStepStart(plan: delta, step: .deltaSpreads, kept: [.derive, .deltaReplay], passesKept: 7, passes: 35), at: t0)
    check(abs(d.fraction(at: t0)! - (169 + 203 * 0.2) / 375) < 1e-9, "a resumed delta: its kept steps count, its passes start at those kept")
    check(resumeNotice(RebuildStepStart(plan: delta, step: .deltaReplay, kept: [.derive]))
          == "Going on: the game files and the pipeline list are kept; compiling starts over.", "a resumed delta's note")
}

section("the shown fraction never goes down: plan changes, a start from kept steps, kept steps that did not count") {
    let t0 = Date(timeIntervalSince1970: 1_600_000)
    var m = MonotonicFraction()
    check(m.update(0.3) == 0.3, "the raw fraction while nothing changed")
    m.rebase(0.1) // a new plan starts lower: the rest of it maps onto 0.3...1
    check(m.update(0.1) == 0.3 && abs(m.update(0.55) - 0.65) < 1e-9 && m.update(1) == 1, "rebased: from the floor to 1")
    var up = MonotonicFraction(0.2)
    up.rebase(0.5)
    check(up.update(0.5) == 0.5 && up.update(0.4) == 0.5, "a plan that starts higher: the raw fraction, never back")
    // a first tier that turns out to be one step after the derivation, checked every 5 s through the whole run
    func run(_ steps: [(RebuildPlan, RebuildStep, Double)], start: Double = 0, passesKept: Int = 0, passes: Int = 0) -> (values: [Double], last: Double) {
        var t = RebuildTracker(startingAt: start), values: [Double] = [], now = t0
        for (plan, step, seconds) in steps {
            t.begin(RebuildStepStart(plan: plan, step: step, kept: [], passesKept: step.isPasses ? passesKept : 0, passes: step.isPasses ? passes : 0), at: now)
            var elapsed = 0.0
            while elapsed <= seconds {
                if step.compiles { t.measured(elapsed / seconds) } // spread passes: below those kept at first
                values.append(t.shownFraction(at: now.addingTimeInterval(elapsed))!)
                elapsed += 5
            }
            now = now.addingTimeInterval(seconds)
        }
        var final = t.shown
        return (values, final.update(1))
    }
    func rising(_ v: [Double]) -> Bool { zip(v, v.dropFirst()).allSatisfy { $0 <= $1 + 1e-12 } }
    let tier = RebuildPlan(kind: .firstTier, quality: 0), one = RebuildPlan(kind: .oneStep, quality: 0)
    let a = run([(tier, .export, 30), (tier, .derive, 200), (one, .replay, 900), (one, .spreads, 1600), (one, .install, 10)])
    check(rising(a.values) && a.last == 1, "first tier, then one step at the replay: never down, 1 at the end")
    let restPlan = RebuildPlan(kind: .rest, quality: 0), both = RebuildPlan(kind: .tierThenRest, quality: 0)
    let b = run([(restPlan, .export, 30), (restPlan, .derive, 90), (both, .replay, 150), (both, .spreads, 460), (both, .install, 5),
                 (both, .restReplay, 700), (both, .restSpreads, 1500), (both, .restInstall, 8)])
    check(rising(b.values) && b.last == 1, "a rest alone that turns out to need the first tier: never down")
    let check1 = RebuildPlan(kind: .updateCheck, quality: 0)
    let c = run([(check1, .export, 20), (check1, .checkDerive, 40), (tier, .export, 5), (tier, .derive, 90), (tier, .replay, 150), (tier, .spreads, 460)])
    check(rising(c.values) && c.last == 1, "an update check that becomes a rebuild: never down")
    let putBack = RebuildPlan(kind: .putBack, quality: 1)
    let e = run([(putBack, .export, 5), (tier, .export, 5), (tier, .derive, 90), (tier, .replay, 150)])
    check(rising(e.values) && e.last == 1, "a put-back whose export changed: a rebuild, never down")
    // the idle line said 53 %: the run starts there, and goes on from there when the kept steps count ...
    let kept = run([(tier, .export, 3), (tier, .spreads, 300), (tier, .install, 3)], start: 0.53, passesKept: 57, passes: 189)
    check(kept.values.first == 0.53 && abs(kept.values[1] - (264 + 459 * 57 / 189.0) / 726) < 1e-9 && rising(kept.values) && kept.last == 1,
          "a start from kept steps: the percent the idle line said during the export, then the kept steps' own fraction")
    // ... and holds and then rises from there when they did not count (the game files changed meanwhile)
    let lost = run([(tier, .export, 30), (tier, .derive, 90), (tier, .replay, 150), (tier, .spreads, 460)], start: 0.53)
    check(rising(lost.values) && lost.values.last! > 0.9 && lost.last == 1, "kept steps that did not count: never down, still to 1")
    check(percentText(0) == "0%" && percentText(0.429) == "42%" && percentText(0.29) == "29%" && percentText(0.999) == "99%" && percentText(1) == "99%",
          "whole percents, rounded down, 100 % never shown while work runs")
    check(progressLineText(0.42, note: nil) == "42%" && progressLineText(0.58, note: "Going on after pass 57 of 189.") == "58% · Going on after pass 57 of 189.",
          "the percent first on its line")
}

section("the plan's shape before the derivation") {
    check(knownPlanKind(.firstTier, resumed: [], wantRest: false) == .firstTier, "the first tier")
    check(knownPlanKind(.firstTier, resumed: ["set", "invoker"], wantRest: false) == .oneStep, "a kept one-step replay: one step")
    check(knownPlanKind(.tierThenRest, resumed: ["set", "tier-replay", "tier-spreads", "tier-installed"], wantRest: true) == .rest,
          "a kept installed first tier with the rest wanted: the rest alone")
    check(knownPlanKind(.rest, resumed: [], wantRest: true) == .rest && knownPlanKind(.firstTier, resumed: [], wantRest: true) == .tierThenRest,
          "the rest wanted")
    check(knownPlanKind(.oneStep, resumed: ["tier-installed"], wantRest: true) == .oneStep, "one step stays one step")
    check(knownPlanKind(.delta, resumed: ["invoker"], wantRest: false) == .delta && knownPlanKind(.putBack, resumed: [], wantRest: false) == .putBack,
          "other kinds as they are")
}

section("kept steps from the resume folder; the note when a rebuild goes on") {
    let tier = RebuildPlan(kind: .firstTier, quality: 0), one = RebuildPlan(kind: .oneStep, quality: 0), both = RebuildPlan(kind: .tierThenRest, quality: 0)
    check(keptSteps(tier, before: .spreads, resumed: ["metal-staged", "set", "tier-replay", "tier-spreads"]) == [.derive, .replay], "tier: set and replay")
    check(keptSteps(tier, before: .replay, resumed: []) == [], "nothing kept: a new run")
    check(keptSteps(one, before: .spreads, resumed: ["set", "invoker"]) == [.derive, .replay], "one step: the invoker replay")
    check(keptSteps(one, before: .spreads, resumed: ["set", "tier-replay"]) == [.derive], "a tier replay is not the one-step replay")
    check(keptSteps(both, before: .restReplay, resumed: ["set", "tier-replay", "tier-spreads", "tier-installed", "tier-metal"])
          == [.derive, .replay, .spreads, .install], "the rest after an installed tier")
    check(keptSteps(RebuildPlan(kind: .delta, quality: 0), before: .deltaSpreads, resumed: ["set", "delta-replay"]) == [.derive, .deltaReplay], "a delta's")
    check(resumeNotice(RebuildStepStart(plan: tier, step: .spreads, kept: [.derive, .replay], passesKept: 57, passes: 189)) == "Going on after pass 57 of 189.",
          "passes kept")
    check(resumeNotice(RebuildStepStart(plan: tier, step: .replay, kept: [.derive]))
          == "Going on: the game files and the pipeline list are kept; compiling starts over.", "the replay starts over")
    check(resumeNotice(RebuildStepStart(plan: tier, step: .spreads, kept: [.derive, .replay], passesKept: 0, passes: 189))
          == "Going on: the game files, the pipeline list and the compiled first part are kept.", "passes not begun")
    check(resumeNotice(RebuildStepStart(plan: both, step: .restReplay, kept: [.derive, .replay, .spreads, .install]))
          == "Going on with the rest: the pipeline list is kept; compiling starts over.", "the rest after a first tier installed in an earlier run")
    let restOnly = RebuildPlan(kind: .rest, quality: 0)
    check(resumeNotice(RebuildStepStart(plan: restOnly, step: .restReplay, kept: [.derive]))
          == "Going on with the rest: the pipeline list is kept; compiling starts over.", "the rest alone")
    check(resumeNotice(RebuildStepStart(plan: restOnly, step: .restSpreads, kept: [.derive, .restReplay]))
          == "Going on with the rest: the pipeline list and the compiled rest are kept.", "the rest's passes not begun")
    check(resumeNotice(RebuildStepStart(plan: both, step: .restSpreads, kept: [.derive, .restReplay], passesKept: 12, passes: 199))
          == "Going on with the rest after pass 12 of 199.", "the rest's passes")
    check(resumeNotice(RebuildStepStart(plan: tier, step: .derive)) == nil && resumeNotice(RebuildStepStart(plan: tier, step: .replay)) == nil,
          "nothing kept: no note")
}

section("a stopped rebuild read before it runs: steps.txt, where it goes on, the idle line") {
    let text = "stamp v2 env: macos=X set: export=e quality=0 list=- hint: build=6988\nbefore 1000\nmetal 2000\nmetal-staged\nset 1333961\ntier-replay\ntier-spreads 57\n"
    let kept = KeptSteps.parse(text)
    check(kept?.stamp == "v2 env: macos=X set: export=e quality=0 list=- hint: build=6988" && kept?.metal == 2000 && kept?.hasBefore == true,
          "the stamp, the Metal size and the before line")
    check(kept?.steps == ["metal-staged": 0, "set": 1_333_961, "tier-replay": 0, "tier-spreads": 57], "the kept steps with their numbers")
    check(KeptSteps.parse(nil) == nil && KeptSteps.parse("") == nil && KeptSteps.parse("set 5\n") == nil, "no file, empty, no stamp line")
    let stamp = kept!.stamp, tier = RebuildPlan(kind: .firstTier, quality: 0)
    let at = resumePoint(kept, stamp: stamp, metalNow: 2000, plan: tier, checks: ResumeChecks())
    // 189 passes at the reference build, 208 assumed: (264 + 459 × 57 / 208) / 726
    check(at?.step == .spreads && at?.kept == [.derive, .replay] && at?.passesKept == 57 && abs(at!.fraction - (264 + 459 * 57 / 208.0) / 726) < 1e-9,
          "the passes go on after those kept; the passes' total assumed 10 % above the reference build's")
    check(stoppedText(at!) == "Stopped at 53%; going on after pass 57.", "the idle line for kept passes")
    check(at!.fraction <= (264 + 459 * 57 / 189.0) / 726, "at or below what the run shows with the reference build's count")
    check(resumePoint(kept, stamp: stamp + "x", metalNow: 2000, plan: tier, checks: ResumeChecks()) == nil, "another stamp: nothing promised")
    check(resumePoint(kept, stamp: stamp, metalNow: 1999, plan: tier, checks: ResumeChecks()) == nil, "Apple's cache shrank: nothing promised")
    check(resumePoint(KeptSteps.parse("stamp s\nmetal 0\nmetal 0\nset 5\n"), stamp: "s", metalNow: 0, plan: tier, checks: ResumeChecks()) == nil, "no before line")
    check(resumePoint(KeptSteps.parse("stamp s\nbefore 1\nmetal 0\nmetal-staged\n"), stamp: "s", metalNow: 0, plan: tier, checks: ResumeChecks()) == nil,
          "nothing kept but the Metal copy")
    check(resumePoint(kept, stamp: stamp, metalNow: 2000, plan: RebuildPlan(kind: .putBack, quality: 0), checks: ResumeChecks()) == nil, "only for a rebuild")
    let setOnly = KeptSteps.parse("stamp s\nbefore 1\nmetal 0\nmetal-staged\nset 900\n")
    let derived = resumePoint(setOnly, stamp: "s", metalNow: 0, plan: tier, checks: ResumeChecks())
    check(derived?.step == .replay && abs(derived!.fraction - 116 / 726.0) < 1e-9, "the list kept: the export and the derivation count")
    check(stoppedText(derived!) == "Stopped at 15%: the game files and the pipeline list are kept; compiling starts over.",
          "the idle line when compiling starts over")
    check(resumePoint(setOnly, stamp: "s", metalNow: 0, plan: tier, checks: ResumeChecks(derived: false)) == nil, "the derivation's files gone: derived again")
    let oneKept = KeptSteps.parse("stamp s\nbefore 1\nmetal 0\nset 900\ninvoker\nspreads 3\n")
    check(resumePoint(oneKept, stamp: "s", metalNow: 0, plan: tier, checks: ResumeChecks())?.plan.kind == .oneStep, "a kept one-step replay: one step")
    check(resumePoint(oneKept, stamp: "s", metalNow: 0, plan: tier, checks: ResumeChecks(replayCache: false)) == nil, "its cache file gone: starts over")
    let installed = KeptSteps.parse("stamp s\nbefore 1\nmetal 0\nset 900\ntier-replay\ntier-spreads 189\ntier-installed\ntier-metal 5\nrest-replay\nrest-spreads 12\n")
    let rest = resumePoint(installed, stamp: "s", metalNow: 0, plan: RebuildPlan(kind: .tierThenRest, quality: 0), checks: ResumeChecks(wantRest: true))
    check(rest?.plan.kind == .rest && rest?.step == .restSpreads && rest?.passesKept == 12, "an installed first tier kept: the rest alone, after its passes")
    check(stoppedText(rest!) == "Stopped at 37% of the rest; going on after pass 12.", "the idle line for the rest")
    check(resumePoint(installed, stamp: "s", metalNow: 0, plan: RebuildPlan(kind: .firstTier, quality: 0), checks: ResumeChecks(wantRest: false)) == nil,
          "an installed first tier whose rest is not wanted: starts over")
    check(resumePoint(installed, stamp: "s", metalNow: 0, plan: RebuildPlan(kind: .tierThenRest, quality: 0), checks: ResumeChecks(wantRest: true, tierCache: false)) == nil,
          "its cache file gone: starts over")
    let restReplay = resumePoint(KeptSteps.parse("stamp s\nbefore 1\nmetal 0\nset 900\ntier-replay\ntier-spreads 189\ntier-installed\n"), stamp: "s", metalNow: 0,
                                 plan: RebuildPlan(kind: .tierThenRest, quality: 0), checks: ResumeChecks(wantRest: true))
    check(restReplay.map(stoppedText) == "Stopped at 4% of the rest: the pipeline list is kept; compiling starts over.",
          "the rest's replay starts over")
    // the small line is 520 points at 11 points: these fit at about 445 (measured with AppKit); a character count as a guard
    for point in [at!, derived!, rest!, restReplay!] { check(stoppedText(point).count <= 90, "short enough for the small line: \(stoppedText(point))") }
    // the idle line: where a stopped rebuild stands, otherwise how long one takes; empty when none is due or Dota runs
    check(idleLineText(duePlan: tier, resume: at, canRebuild: true, gameRunning: false) == "Stopped at 53%; going on after pass 57.", "stopped")
    check(idleLineText(duePlan: tier, resume: nil, canRebuild: true, gameRunning: false) == "A rebuild takes about 12 minutes on an M4 Pro, with Dota closed.",
          "due, nothing kept")
    check(idleLineText(duePlan: nil, resume: nil, canRebuild: true, gameRunning: false) == nil, "nothing due: empty")
    check(idleLineText(duePlan: tier, resume: at, canRebuild: true, gameRunning: true) == nil, "Dota runs: empty")
    check(idleLineText(duePlan: tier, resume: at, canRebuild: false, gameRunning: false) == nil, "the game not found or the app incomplete: empty")
}

section("start-over warning: when, and its title") {
    let quit = startOverConfirmation(RunningStep(step: .replay, seconds: 130), action: .quit)
    check(quit == ConfirmText(title: "Quit while compiling?", body: "This step starts over next time.", confirm: "Quit anyway"), "Quit while compiling")
    check(quit?.cancel == "Keep working", "the default button keeps working")
    check(startOverConfirmation(RunningStep(step: .replay, seconds: 130), action: .skip)
          == ConfirmText(title: "Skip while compiling?", body: "This step starts over next time.", confirm: "Skip anyway"), "Skip and play")
    check(startOverConfirmation(nil, action: .quit) == nil, "no work running")
    check(startOverConfirmation(RunningStep(step: .replay, seconds: startOverThreshold - 0.1), action: .quit) == nil, "just under the threshold: no sheet")
    check(startOverConfirmation(RunningStep(step: .replay, seconds: startOverThreshold), action: .quit) != nil, "at the threshold: the sheet")
    for step in [RebuildStep.derive, .checkDerive] {
        check(startOverConfirmation(RunningStep(step: step, seconds: 70), action: .quit)?.title == "Quit while making the pipeline list?", "\(step.rawValue): the list")
    }
    for step in [RebuildStep.restReplay, .deltaReplay] {
        check(startOverConfirmation(RunningStep(step: step, seconds: 70), action: .skip)?.title == "Skip while compiling?", "\(step.rawValue): compiling")
    }
    for step in [RebuildStep.export, .spreads, .install, .restSpreads, .restInstall, .deltaSpreads, .putBack] {
        check(startOverConfirmation(RunningStep(step: step, seconds: 600), action: .quit) == nil, "\(step.rawValue): nothing noticeable lost")
    }
    check(quitWait(bySystem: true) == 20 && quitWait(bySystem: false) == 600, "logout, restart and shutdown are not held up")
}


// MARK: - Removing the shader caches (Help.swift: cleanPlan and its texts)

section("remove the shader caches: what goes, in which order") {
    let full = CleanInputs(stamp: true, liveBlob: true, liveBlobStaging: false, originalBlob: true, metalCache: true,
                           cacheEntries: ["stamp.txt", "rebuild.lock", "blob.sha", "installed.blob", "quality1", "original", "resume"])
    let plan = cleanPlan(full)
    check(plan.first == .removeStamp, "the stamp goes first: a crash after it reads as no caches, never as valid")
    check(plan == [.removeStamp, .putBackOriginalBlob, .removeMetalCache, .removeEntry("blob.sha"), .removeEntry("installed.blob"),
                   .removeEntry("original"), .removeEntry("quality1"), .removeEntry("resume")], "the whole order")
    check(!plan.contains(.removeEntry("rebuild.lock")) && !plan.contains(.removeEntry("stamp.txt")), "the lock stays; the stamp only once, first")
    check(!plan.contains(.removeLiveBlob), "with the game's own file kept: it is put back, not removed")
    let blob = plan.firstIndex(of: .putBackOriginalBlob)!, sha = plan.firstIndex(of: .removeEntry("blob.sha"))!
    check(blob < sha, "blob.sha (the evidence the game's file is the app's) goes only after that file was dealt with")
    check(plan.firstIndex(of: .removeEntry("original"))! > blob, "the kept original goes after it was put back")
    let removeAll = cleanPlan(full, choice: .removeAll)
    check(removeAll == [.removeStamp, .removeLiveBlob, .removeMetalCache, .removeEntry("blob.sha"), .removeEntry("installed.blob"),
                        .removeEntry("original"), .removeEntry("quality1"), .removeEntry("resume")],
          "Remove with the game's own file kept: the app's file removed, none put back, the kept one goes with caches/")
    check(cleanPlan(CleanInputs(originalBlob: true, cacheEntries: ["original"]), choice: .removeAll) == [.removeEntry("original")],
          "Remove, the game's file already missing: nothing put back")

    var noOriginal = full
    noOriginal.originalBlob = false
    noOriginal.cacheEntries.removeAll { $0 == "original" }
    check(cleanPlan(noOriginal).prefix(3) == [.removeStamp, .removeLiveBlob, .removeMetalCache], "no original kept: the app's file is removed")

    // a half-finished removal: the stamp is gone, the rest still there; the second removal finishes it
    var half = noOriginal
    half.stamp = false
    check(cleanPlan(half).first == .removeLiveBlob && cleanPlan(half).contains(.removeMetalCache), "after a crash: blob.sha still marks the file as the app's")
    half.liveBlob = false; half.metalCache = false; half.cacheEntries = ["rebuild.lock", "quality1"]
    check(cleanPlan(half) == [.removeEntry("quality1")], "a crash during the folder's removal: the rest of it")

    // a stock Mac: the game's cache file and Apple's cache are the game's own, nothing of the app's
    let stock = CleanInputs(liveBlob: true, metalCache: true, cacheEntries: [])
    check(cleanPlan(stock).isEmpty, "never installed: the game's own file and Apple's cache stay")
    check(cleanPlan(CleanInputs(liveBlob: true, metalCache: true, cacheEntries: ["rebuild.lock"])).isEmpty, "only the lock: nothing")
    check(cleanPlan(CleanInputs(liveBlob: true, cacheEntries: ["previous"])) == [.removeLiveBlob, .removeEntry("previous")],
          "the kept previous pair is evidence of an install too")
    check(cleanPlan(CleanInputs(liveBlobStaging: true)) == [.removeBlobStaging], "a half-written copy in the game goes in any case")
    check(cleanPlan(CleanInputs(originalBlob: true, cacheEntries: ["original"])) == [.putBackOriginalBlob, .removeEntry("original")],
          "the game's file missing: its own from before is put back")
    check(cleanStepText(.removeEntry("quality1")) == "caches/quality1", "a folder's words")
}

section("remove the shader caches: the row, the refusals, the sheet") {
    check(cleanCacheStatus(gameFound: false, plan: [.removeStamp]) == ("Available once Dota 2 is found.", false), "no game: off")
    check(cleanCacheStatus(gameFound: true, plan: []).1 == false, "nothing to remove: off")
    check(cleanCacheStatus(gameFound: true, plan: [.removeStamp, .removeLiveBlob]) == ("In place: the shader caches the app built.", true), "caches in place")
    check(cleanCacheStatus(gameFound: true, plan: [.removeEntry("resume")]).1, "leftovers: on")

    check(cleanCacheHelp(busy: false, gameRunning: false) == nil, "Dota closed, nothing running: the confirmation comes next")
    let game = cleanCacheHelp(busy: false, gameRunning: true)
    check(game?.title == "Quit Dota 2 first" && game?.steps.first == "Quit Dota 2." && game?.steps.count == 2, "Dota running: quit it first")
    let busy = cleanCacheHelp(busy: true, gameRunning: false)
    check(busy?.title == "Other work is running" && busy?.steps.count == 2, "a rebuild, put-back or update check: wait for it")
    check(cleanCacheHelp(busy: true, gameRunning: true)?.steps.count == 3, "both")
    let other = cleanCacheHelp(busy: false, gameRunning: false, otherCopy: "another copy of the app (process 12) is already rebuilding the shaders")
    check(other?.title == "Another copy of the app is working" && other?.steps.first?.contains("process 12") == true, "another copy holds the lock")
    check(other?.body.contains("README") == false && game?.body.contains("README") == false, "no README pointer")

    let plan = cleanPlan(CleanInputs(stamp: true, liveBlob: true, originalBlob: true, metalCache: true, cacheEntries: ["blob.sha", "quality1"]))
    let ask = cleanCacheConfirmation(plan: plan, bytes: 2_800_000_000, quality: 0, estimate: rebuildEstimate(quality: 0), autoRebuild: true)
    check(ask.title == "Remove the shader caches?" && ask.confirm == "Remove" && ask.cancel == "Keep the caches", "title and buttons; keeping is the default")
    check(ask.alternative == "Restore the game's file" && ask.body.contains("Restore the game's file puts it back; Remove leaves no cache file there"),
          "the game's own file kept: three answers, explained")
    check(ask.body.contains("the shader cache file the app installed in Dota 2") && ask.body.contains("Apple's Metal cache for Dota")
          && ask.body.contains("the copies the app keeps"), "names what is removed")
    check(ask.body.contains("2.8 GB"), "the size")
    check(ask.body.contains("first start takes minutes") && ask.body.contains("fights hitch"), "back to stock: what that means")
    check(ask.body.contains("shader quality 0 takes \(rebuildEstimate(quality: 0))"), "the rebuild's length at the level")
    check(ask.body.contains("starts by itself"), "the automatic rebuild on")
    let q1 = cleanCacheConfirmation(plan: [.removeStamp, .removeLiveBlob], bytes: 0, quality: 1, estimate: rebuildEstimate(quality: 1), autoRebuild: false)
    check(q1.body.contains("shader quality 1 takes \(rebuildEstimate(quality: 1))") && q1.body.contains("Press Rebuild shaders when you want it"),
          "level 1 and the automatic rebuild off")
    check(!q1.body.contains("Restore") && q1.alternative == nil && !q1.body.contains("Up to"), "no original, no size: two answers, neither is named")
    check(!cleanCacheConfirmation(plan: plan, bytes: 999_999, quality: 0, estimate: "x", autoRebuild: true).body.contains("Up to"), "under 1 MB: no number")
    check(byteText(340_000_000) == "340 MB" && byteText(1_234_000_000) == "1.2 GB", "sizes")

    check(cleanCacheNotice(removed: 5, failure: nil, stampGone: true).hasPrefix("Shader caches removed."), "done")
    check(cleanCacheNotice(removed: 0, failure: nil, stampGone: true).hasPrefix("Nothing to remove"), "nothing to do")
    check(cleanCacheNotice(removed: 1, failure: "x", stampGone: true).contains("reads its caches as missing"), "a step failed after the stamp")
    check(cleanCacheNotice(removed: 0, failure: "x", stampGone: false).contains("Nothing was removed"), "the stamp itself could not be removed")
}


// MARK: - The window's buttons, the Dock menu, the automatic start (Help.swift)

section("Dock menu and buttons: which items are on when") {
    let idle = WindowActionInputs(gameFound: true)
    check(dockMenuItems(idle) == [playItem(idle)] && playItem(idle) == ActionItem(action: .play, title: "Play", enabled: true),
          "the Dock menu: Play only, the button's own item")
    check(rebuildItem(idle) == ActionItem(action: .rebuild, title: "Rebuild shaders", enabled: true), "Rebuild shaders")

    var running = idle; running.gameRunning = true
    check(!playItem(running).enabled && !rebuildItem(running).enabled, "Dota running: Play and Rebuild off")

    var busy = idle; busy.busy = true
    check(dockMenuItems(busy) == [ActionItem(action: .play, title: "Skip and play", enabled: true)], "work running: Skip and play in the Dock too")
    check(!rebuildItem(busy).enabled, "work running: Rebuild off")

    var stopping = idle; stopping.stopping = true
    check(dockMenuItems(stopping).filter(\.enabled).isEmpty, "a stop or a removal ending: Play off")

    var launched = idle; launched.launched = true
    check(!playItem(launched).enabled && playItem(launched).title == "Play", "a start on its way: Play off")

    var held = idle; held.heldBack = true
    check(rebuildItem(held).title == "Try again", "a remembered failure: Try again")
    held.busy = true
    check(rebuildItem(held).title == "Rebuild shaders", "while work runs the title is the plain one")

    let noGame = WindowActionInputs()
    check(!playItem(noGame).enabled && !rebuildItem(noGame).enabled, "no game: off")
    var option = noGame; option.viaSteamOption = true
    check(playItem(option).enabled, "launch-option mode: Play on without a found game (Steam passed the command)")
    check(WindowAction.allCases == [.play, .rebuild], "only the two buttons' actions are left")
}

section("automatic start: at once, and when not") {
    func start(setting: Bool = true, preview: Bool = false, gameRunning: Bool = false, stopping: Bool = false, launched: Bool = false,
               canStart: Bool = true, workFailed: Bool = false, optionHeld: Bool = false) -> Bool {
        autoStartNow(setting: setting, preview: preview, gameRunning: gameRunning, stopping: stopping, launched: launched,
                     canStart: canStart, workFailed: workFailed, optionHeld: optionHeld)
    }
    check(start(), "setting on, nothing in the way: the game starts at once")
    check(!start(setting: false), "setting off (the default)")
    check(!start(preview: true), "never in --preview")
    check(!start(gameRunning: true), "not while Dota runs")
    check(!start(stopping: true), "not while a stop or a removal ends")
    check(!start(launched: true), "not twice")
    check(!start(canStart: false), "not without the game")
    check(!start(workFailed: true), "not after work that failed or was stopped")
    check(!start(optionHeld: true), "Option held as the app opened: not in this run")
    check(!start(setting: false, optionHeld: true), "Option with the setting off: still none")
    check(autoStartSkippedNotice(after: nil) == "Automatic start skipped this time (Option held); press Play to start Dota 2.",
          "the line alone")
    check(autoStartSkippedNotice(after: "Shaders rebuilt in 700 s.").hasPrefix("Shaders rebuilt in 700 s. Automatic start skipped"),
          "after the work's result")
    check(autoStartTip.contains("Option"), "the checkbox's tooltip names Option")
    check(launchWaitSeconds >= 60, "the wait for the game to appear leaves Steam time for a dialog")
}

section("building automatically: which due work starts by itself") {
    check(autoBuildKey == "autoRebuild" && !autoBuildDefault, "the earlier checkbox's key, off by default (2026-11-29)")
    let firstBuild = DueWorkInputs(rebuild: true)              // no caches built yet
    let rebuild = DueWorkInputs(rebuild: true)                 // a macOS or MoltenVK update, a changed level
    let rest = DueWorkInputs(rebuild: true)                    // the rest of a first tier is wanted (restDue)
    let update = DueWorkInputs(updateDue: true)                // the update check after a Dota update
    let putBack = DueWorkInputs(putBack: true)                 // the caches kept for this shader quality level
    let blob = DueWorkInputs(restoreBlob: true, rebuild: true)  // the kept cache file (readState also sets a reason)
    for (name, due) in [("first build", firstBuild), ("rebuild", rebuild), ("rest wanted", rest), ("update check", update)] {
        check(!dueWorkStartsNow(due, autoBuild: false, requested: false), "\(name), setting off: not by itself")
        check(dueWorkStartsNow(due, autoBuild: true, requested: false), "\(name), setting on: by itself, as before")
        check(dueWorkStartsNow(due, autoBuild: false, requested: true), "\(name), setting off: Rebuild shaders starts it")
        check(rebuildRequest(due) == .dueWork, "\(name): Rebuild shaders runs the due work, not one from scratch")
    }
    for (name, due) in [("put-back of a kept level", putBack), ("put-back of the kept cache file", blob)] {
        check(dueWorkStartsNow(due, autoBuild: false, requested: false), "\(name): seconds, always, also with the setting off")
        check(dueWorkStartsNow(due, autoBuild: true, requested: false), "\(name): with the setting on")
    }
    check(!dueWorkStartsNow(DueWorkInputs(), autoBuild: true, requested: true), "nothing due: nothing runs")
    check(rebuildRequest(DueWorkInputs()) == .fromScratch, "nothing due: Rebuild shaders rebuilds from scratch")
    var held = rebuild; held.heldBack = true
    check(!dueWorkStartsNow(held, autoBuild: true, requested: false), "a remembered failure holds it back, setting on")
    check(dueWorkStartsNow(held, autoBuild: false, requested: true), "Try again runs it, setting off")
    check(rebuildRequest(DueWorkInputs(heldBack: true)) == .dueWork, "held back: Try again")
    var broken = rebuild; broken.unavailable = true
    check(!dueWorkStartsNow(broken, autoBuild: true, requested: true), "a copy that cannot build: no rebuild")
    var brokenPutBack = putBack; brokenPutBack.unavailable = true
    check(!dueWorkStartsNow(brokenPutBack, autoBuild: true, requested: false), "a level put-back needs the export: not in such a copy")
    var brokenBlob = blob; brokenBlob.unavailable = true
    check(dueWorkStartsNow(brokenBlob, autoBuild: false, requested: false), "the cache file's put-back needs nothing built")
    check(autoBuildTip.contains("Rebuild shaders") && autoBuildTip.contains("Off:"), "the tooltip says what off means and names the button")

}

section("notification when work ends: when and its text") {
    let rebuilt = WorkEnd(failure: nil, ran: .rebuild, seconds: 700)
    check(workEndNotification(rebuilt, windowInFront: false) == "Shader caches are ready.", "a rebuild done, window hidden")
    check(workEndNotification(rebuilt, windowInFront: true) == nil, "none while the window is in front")
    check(workEndNotification(rebuilt, windowInFront: false, gameStarting: true) == "Shader caches are ready. Dota 2 is starting.",
          "the automatic start follows")
    var short = rebuilt; short.seconds = notifyThreshold - 1
    check(workEndNotification(short, windowInFront: false) == nil, "none for work under the threshold")
    short.seconds = notifyThreshold
    check(workEndNotification(short, windowInFront: false) != nil, "at the threshold: one")
    var rest = rebuilt; rest.rest = true
    check(workEndNotification(rest, windowInFront: false) == "The full set of shader caches is ready.", "Build the full set done")
    var putBack = rebuilt; putBack.ran = .putBack; putBack.seconds = 20
    check(workEndNotification(putBack, windowInFront: false) == "Shader caches are put back and ready.", "a put-back done")
    putBack.ran = .blob
    check(workEndNotification(putBack, windowInFront: false) == "Shader caches are put back and ready.", "the cache file put back")
    var update = rebuilt; update.ran = .update
    check(workEndNotification(update, windowInFront: false) == "Shader caches are checked for the Dota update and ready.", "an update check done")
    var failed = rebuilt; failed.failure = "3 shader libraries failed to compile; caches left as they were"
    check(workEndNotification(failed, windowInFront: false) == "The rebuild failed: 3 shader libraries failed to compile; caches left as they were.",
          "stopped by failed shader libraries: a failure")
    check(workEndNotification(failed, windowInFront: false, gameStarting: true)?.hasSuffix("starting.") == false, "a failure never says the game starts")
    failed.rest = true
    check(workEndNotification(failed, windowInFront: false)?.hasPrefix("Building the full set failed: ") == true, "the full set failed")
    failed.rest = false; failed.ran = .update
    check(workEndNotification(failed, windowInFront: false)?.hasPrefix("The update check failed: ") == true, "the update check failed")
    failed.ran = .putBack
    check(workEndNotification(failed, windowInFront: false)?.hasPrefix("The put-back failed: ") == true, "a put-back failed")
    var long = rebuilt; long.failure = String(repeating: "x", count: 300)
    check((workEndNotification(long, windowInFront: false)?.count ?? 0) <= 150, "a long reason is cut: one line")
    var stopped = rebuilt; stopped.failure = "stopped"; stopped.interruption = true
    check(workEndNotification(stopped, windowInFront: false) == nil, "none after Skip, Quit or the game starting")
    let nothing = WorkEnd(failure: nothingDue, ran: nil, seconds: 30, interruption: true)
    check(workEndNotification(nothing, windowInFront: false) == nil, "none when nothing ran")
    var noRan = rebuilt; noRan.ran = nil; noRan.failure = "another copy of the app is working"
    check(workEndNotification(noRan, windowInFront: false) == nil, "none when nothing ran, even without the interruption flag")

    check(!askNotifyPermissionNow(workSeconds: 0, asked: false, windowMode: true), "never at launch: not before the work has run a while")
    check(askNotifyPermissionNow(workSeconds: notifyThreshold, asked: false, windowMode: true), "when the first long work has run the threshold")
    check(!askNotifyPermissionNow(workSeconds: 600, asked: true, windowMode: true), "once per run")
    check(!askNotifyPermissionNow(workSeconds: 600, asked: false, windowMode: false), "never in the preview or without the window")
    check(notifyThreshold == startOverThreshold, "the same 15 s as the start-over warning")
}

section("first-start watcher: percent, no estimate") {
    let starting = firstStartLines(nil)
    check(starting.small.isEmpty, "no growth yet: no number")
    let half = firstStartLines(0.5)
    check(half.small == "50%", "the growth as a whole percent")
    check(firstStartLines(0.999).small == "99%", "never 100% while it runs")
    for text in [starting.text, starting.small, half.text, half.small] {
        check(!text.contains("about") && !text.contains("left") && !text.contains("min"), "no time estimate: \(text)")
    }
    var shown = MonotonicFraction()
    let values = [0.1, 0.3, 0.2, 0.6].map { shown.update($0) }
    check(values == [0.1, 0.3, 0.3, 0.6], "the shown fraction never goes down (a cache that shrinks meanwhile)")
}

section("write failures: transient only when the disk is nearly full") {
    let write = "writing the database failed"
    check(rebuildDiskNeed(quality: 0) == 2_000_000_000 && rebuildDiskNeed(quality: 1) == 8_000_000_000, "about 2 GB at level 0, 8 GB at level 1")
    check(writeFailureText(write, freeBytes: 100_000_000_000, quality: 0) == write && failureKind(write) == .deterministic, "free space: deterministic")
    check(writeFailureText(write, freeBytes: nil, quality: 0) == write, "free space unknown: as it is")
    check(writeFailureText(write, freeBytes: rebuildDiskNeed(quality: 0), quality: 0) == write, "exactly the need: enough")
    let full = writeFailureText(write, freeBytes: 1_900_000_000, quality: 0)
    check(full.hasPrefix(write) && full.contains("disk is nearly full") && full.contains("1.9 GB free"), "below the need: says so")
    check(failureKind(full) == .transient, "a nearly full disk: transient")
    check(failureKind(writeFailureText(write, freeBytes: 5_000_000_000, quality: 1)) == .transient &&
          failureKind(writeFailureText(write, freeBytes: 5_000_000_000, quality: 0)) == .deterministic, "level 1 needs more")
    check(failureKind(shaderCodeUnreadable) == .deterministic, "unreadable shader files repeat: deterministic")
    check(failureKind(writeFailureText(shaderCodeUnreadable, freeBytes: 0, quality: 0)) == .transient, "unreadable because the disk is full: transient")
    check(shaderCodeUnreadable.contains("could not be read (exit 3)"), "the message says what happened")
    check(failureKind("extracting the shader code failed (exit 1)") == .transient, "other extraction failures: as before")
    check(failureKind("3 shader libraries failed to compile; caches left as they were") == .deterministic &&
          failureKind("deriving the pipelines failed") == .deterministic && failureKind("replay failed (exit 1)") == .transient, "the other kinds")
}

section("a rest that fails deterministically leaves a finished first tier") {
    let wanted = TierState(stage: .tier, table: "t", list: "l", tier: 5, full: 10, date: "d", restWanted: true)
    let finished = tierStateAfterFailedRest(wanted, failure: "3 shader libraries failed to compile; caches left as they were")
    check(finished?.restWanted == false && finished?.stage == .tier && finished?.list == "l", "failed shader libraries: the rest is no longer wanted")
    check(finished.map { !restDue($0, stampList: "l") && tierOnlyInstalled($0, stampList: "l") } == true, "a finished first-tier install: nothing due")
    for transient in ["stopped", "replay failed (exit 1)", "spread pass v1 failed (exit 1)", gameStartedDuringWork] {
        check(tierStateAfterFailedRest(wanted, failure: transient) == nil, "still wanted after: \(transient)")
    }
    var other = wanted; other.restWanted = false
    check(tierStateAfterFailedRest(other, failure: "1 shader libraries failed") == nil && tierStateAfterFailedRest(nil, failure: "1 shader libraries failed") == nil,
          "nothing to change")
}

section("Dota started while work runs") {
    check(gameStopsWork(running: true, busy: true, launched: false, stopping: false), "stop at once")
    check(!gameStopsWork(running: false, busy: true, launched: false, stopping: false), "not running")
    check(!gameStopsWork(running: true, busy: false, launched: false, stopping: false), "no work")
    check(!gameStopsWork(running: true, busy: true, launched: true, stopping: false), "the first-start watch is not work to stop")
    check(!gameStopsWork(running: true, busy: true, launched: false, stopping: true), "a stop is ending already")
    let text = dueWorkNotice(failure: gameStartedDuringWork, ran: .rebuild, seconds: 60, interruption: true)
    check(text == "Dota 2 was started: the shader work stopped; finished steps are kept.", "the window's line")
    var end = WorkEnd(failure: gameStartedDuringWork, ran: .rebuild, seconds: 600, interruption: true)
    check(workEndNotification(end, windowInFront: false) == nil, "no notification")
    end.rest = true
    check(workEndNotification(end, windowInFront: false) == nil, "nor for the rest")
    check(gameStartedDuringWork.hasPrefix("Dota 2 was started"), "isInterruption (Update.swift) matches this prefix")
}

section("a refused install resumes at the install") {
    func kept(_ lines: String) -> KeptSteps? { KeptSteps.parse("stamp s\nbefore 0\nmetal 0\n" + lines) }
    let tier = resumePoint(kept("set 5\ntier-replay\ntier-spreads 189\n"), stamp: "s", metalNow: 0,
                           plan: RebuildPlan(kind: .firstTier, quality: 0), checks: ResumeChecks())
    check(tier?.passesKept == 189 && tier?.kept.contains(.replay) == true, "first tier: replay and passes kept")
    let one = resumePoint(kept("set 5\ninvoker\nspreads 199\n"), stamp: "s", metalNow: 0,
                          plan: RebuildPlan(kind: .oneStep, quality: 0), checks: ResumeChecks())
    check(one?.passesKept == 199 && one?.kept.contains(.replay) == true, "one step: replay and passes kept")
    let rest = resumePoint(kept("set 5\ntier-replay\ntier-spreads 189\ntier-installed\nrest-replay\nrest-spreads 199\n"), stamp: "s", metalNow: 0,
                           plan: RebuildPlan(kind: .rest, quality: 0), checks: ResumeChecks(wantRest: true))
    check(rest?.passesKept == 199 && rest?.kept.contains(.restReplay) == true, "the rest: replay and passes kept")
}

section("folder and preview flags") {
    let plain = LaunchFlags.parse(["--info"])
    check(plain.rest == ["--info"] && !plain.any && plain.error == nil && plain.partialFolders == nil, "no flags")
    let all = LaunchFlags.parse(["--data", "d", "--game-dir", "g", "--clean", "--steam-dir", "s", "--metal-cache", "m"])
    check(all.rest == ["--clean"] && all["--data"] == "d" && all["--metal-cache"] == "m" && all.partialFolders == nil, "all four, around the command")
    let some = LaunchFlags.parse(["--clean", "--data", "d", "--game-dir", "g"])
    check(some.partialFolders?.contains("--steam-dir") == true && some.partialFolders?.contains("--metal-cache") == true, "some: names the missing ones")
    for name in LaunchFlags.folderNames {
        check(LaunchFlags.parse([name, "x", "--clean"]).partialFolders != nil, "one folder alone is refused: \(name)")
    }
    check(LaunchFlags.parse(["--info", "--data"]).error != nil && LaunchFlags.parse(["--data", "--info"]).error != nil &&
          LaunchFlags.parse(["--data", "", "--info"]).error != nil, "a flag without its value")
    let derive = LaunchFlags.parse(["--data", "d", "--derive", "out", "--steam-dir", "s"])
    check(derive.rest == ["--derive", "out"] && derive["--steam-dir"] == "s", "a command keeps its arguments")
    let game = LaunchFlags.parse(["--quiet", "/path/dota", "-novid", "--data", "x", "--clean"])
    check(game.rest == ["--quiet", "/path/dota", "-novid", "--data", "x", "--clean"] && !game.any, "the game's command is left whole")
    for removed in ["--kosmickrisp", "--textlibs", "--metal", "--update-from", "--update-check"] {
        check(!LaunchFlags.commands.contains(removed), "excluded command " + removed)
    }
    let preview = LaunchFlags.parse(["--preview", "--preview-work", "0.4,replay", "--preview-option", "--preview-firststart", "-"])
    check(preview.rest == ["--preview"] && preview["--preview-work"] == "0.4,replay" && preview["--preview-option"] == "1" &&
          preview["--preview-firststart"] == "-" && preview.error == nil, "preview states")
    check(LaunchFlags.parse(["--preview-work", "0.4"]).error?.contains("--preview") == true, "a preview state without --preview")
}

section("the window's status rows: Game, Shader Cache, Metal Cache") {
    check(statusRowLabels == ["Game", "Shader Cache", "Metal Cache"], "row labels")
    var i = StatusInputs()
    check(gameStatusRow(i) == StatusRow(text: "Dota 2 not found", ok: false) && shaderCacheStatusRow(i) == StatusRow(text: "-", ok: nil),
          "no game")
    i.gameFound = true; i.build = "6999"; i.blobBytes = 79_680_963; i.metalPresent = true
    check(gameStatusRow(i) == StatusRow(text: "Dota 2 build 6999", ok: true), "the build is the Game row's value")
    i.unavailable = "the ValveResourceFormat CLI"
    check(gameStatusRow(i) == StatusRow(text: "Dota 2 build 6999; app incomplete: the ValveResourceFormat CLI", ok: false), "incomplete app")
    i.unavailable = nil
    check(shaderCacheStatusRow(i) == StatusRow(text: "valid, 79.7 MB", ok: true), "valid")
    i.tierOnly = true
    check(shaderCacheStatusRow(i).text == "valid, 79.7 MB (the first part; the full set is optional)", "first tier")
    i.rebuildReason = "macOS was updated"
    check(shaderCacheStatusRow(i) == StatusRow(text: "rebuild due: macOS was updated", ok: false), "rebuild due: orange")
    i.rebuildReason = nil; i.updateDue = true
    check(shaderCacheStatusRow(i) == StatusRow(text: "valid, 79.7 MB; an update check is due", ok: true), "update check due")
    i.updateDue = false; i.heldBack = true
    check(shaderCacheStatusRow(i).ok == false && shaderCacheStatusRow(i).text.hasPrefix("last rebuild failed"), "held back")
    i.heldBack = false; i.tierOnly = false
    check(metalStatusRow(i) == StatusRow(text: "present", ok: true), "Metal present")
}

section("Close the app after Dota starts") {
    check(quitAfterStartKey == "quitAfterStart", "its key")
    check(quitAfterStartNow(setting: true, preview: false, startedByApp: true, gameRunning: true, watchingFirstStart: false, busy: false, stopping: false),
          "the game the app started runs: quit")
    check(!quitAfterStartNow(setting: false, preview: false, startedByApp: true, gameRunning: true, watchingFirstStart: false, busy: false, stopping: false), "off")
    check(!quitAfterStartNow(setting: true, preview: false, startedByApp: true, gameRunning: false, watchingFirstStart: false, busy: false, stopping: false),
          "asked Steam, not running yet: stay")
    check(!quitAfterStartNow(setting: true, preview: false, startedByApp: true, gameRunning: true, watchingFirstStart: true, busy: false, stopping: false),
          "the first start is watched: after it ends")
    check(!quitAfterStartNow(setting: true, preview: false, startedByApp: false, gameRunning: true, watchingFirstStart: false, busy: false, stopping: false),
          "started elsewhere: stay")
    check(!quitAfterStartNow(setting: true, preview: true, startedByApp: true, gameRunning: true, watchingFirstStart: false, busy: false, stopping: false), "preview")
    check(!quitAfterStartNow(setting: true, preview: false, startedByApp: true, gameRunning: true, watchingFirstStart: false, busy: true, stopping: false), "work runs")
    check(quitAfterStartTip.contains("next time the app opens"), "the tooltip says the check after the game waits")
    check(quitAfterStartTip.contains("skips that merge"), "the tooltip distinguishes repair on launch from a post-game merge")
}

section("the window's pre-flight warnings (preflightWarnings)") {
    let fine = PreflightInputs(lowPowerMode: false, memoryPressure: "normal", thermal: "fair", refreshHz: 144, maximumRefreshHz: 144)
    check(preflightWarnings(fine).isEmpty, "nothing wrong: no line")
    check(preflightWarnings(PreflightInputs()).isEmpty, "nothing known: no line")

    var low = fine; low.lowPowerMode = true
    check(preflightWarnings(low) == ["Low Power Mode is on, which lowers performance; turn it off in System Settings > Battery."], "Low Power Mode")
    for level in ["warning", "critical"] {
        var memory = fine; memory.memoryPressure = level
        let lines = preflightWarnings(memory)
        check(lines.count == 1 && lines[0].contains("pressure \(level)") && lines[0].contains("Activity Monitor"), "memory pressure \(level)")
    }
    for level in ["serious", "critical"] {
        var hot = fine; hot.thermal = level
        let lines = preflightWarnings(hot)
        check(lines.count == 1 && lines[0].contains("thermal state \(level)"), "thermal \(level)")
    }
    var nominal = fine; nominal.thermal = "nominal"
    check(preflightWarnings(nominal).isEmpty, "thermal nominal: no line")

    var slow = fine; slow.refreshHz = 60
    check(preflightWarnings(slow) == ["The main display runs at 60 Hz but can do 144 Hz; set it in System Settings > Displays."],
          "the display below its maximum")
    var variableTop = slow; variableTop.variableTopHz = 144
    check(preflightWarnings(variableTop).isEmpty, "a variable-refresh mode whose top is the maximum: no line")
    var variableLow = fine; variableLow.refreshHz = nil; variableLow.variableTopHz = 120
    check(preflightWarnings(variableLow).first?.contains("runs at 120 Hz but can do 144 Hz") == true, "a variable-refresh mode that tops out lower")
    check(preflightWarnings(PreflightInputs(refreshHz: 60)).isEmpty && preflightWarnings(PreflightInputs(maximumRefreshHz: 144)).isEmpty,
          "a rate not reported: no line")
    check(preflightWarnings(PreflightInputs(refreshHz: 0, maximumRefreshHz: 144)).isEmpty, "a rate of 0: no line")

    let all = PreflightInputs(lowPowerMode: true, memoryPressure: "critical", thermal: "serious", refreshHz: 60, maximumRefreshHz: 144)
    let shown = preflightWarnings(all)
    check(shown.count == preflightMaxLines && preflightMaxLines == 3, "all together: at most 3 lines")
    check(shown.count == 3 && shown[0].hasPrefix("Low Power Mode") && shown[1].hasPrefix("Memory") && shown[2].hasPrefix("The Mac is hot"),
          "the fixed order: Low Power Mode, memory, heat (the refresh rate is the one left out)")
    var noLow = all; noLow.lowPowerMode = false
    check(preflightWarnings(noLow).last?.hasPrefix("The main display") == true, "with one fewer, the refresh rate is shown")
    check(preflightWarnings(PreflightInputs(memoryPressure: "unknown", thermal: "unknown")).isEmpty, "unknown levels: no line")
    check(shown.allSatisfy { !$0.contains("!") && !$0.contains("\n") }, "one line each, no exclamation marks")
    check(LaunchFlags.parse(["--preview", "--preview-warn", "lowpower,refresh"])["--preview-warn"] == "lowpower,refresh", "the preview flag")
}

section("small screen: lines and a visible scroll bar only when the sections scroll") {
    check(sectionsOverflow(content: 1000, shown: sectionsShownHeight(content: 1000, screen: 900, fixed: 400)), "a short screen: they scroll")
    check(!sectionsOverflow(content: 600, shown: sectionsShownHeight(content: 600, screen: 1400, fixed: 400)) &&
          !sectionsOverflow(content: 600, shown: sectionsShownHeight(content: 600, screen: nil, fixed: 400)), "room enough, or no screen known: as before")
}

section("post-game cache commit, rotating backup and recovery") {
    let root = tmp.appendingPathComponent("merge")
    let store = MergeStore(cache: root, live: root.appendingPathComponent("live"))
    let saved = root.appendingPathComponent("saved"), result = root.appendingPathComponent("result")
    let a = Data(repeating: 1, count: 60), b = Data(repeating: 2, count: 80), c = Data(repeating: 3, count: 100)
    func same(_ file: URL, _ expected: Data) -> Bool { (try? Data(contentsOf: file)) == expected }
    func rejected(_ f: () throws -> Void) -> Bool { do { try f(); return false } catch { return true } }
    func agrees(_ data: Data) -> Bool {
        same(store.live, data) && same(store.installed, data) && same(store.hash, Data(sha16(data: data).utf8))
    }
    func install(_ next: Data, allowed: () -> Bool = { true }) throws {
        try next.write(to: result)
        let r = MergeStore.Receipt(before: try store.digest(store.installed), after: try store.digest(result),
                                   saved: try store.digest(saved), stamp: "v1")
        try store.install(candidate: result, saved: saved, receipt: r, allowed: allowed)
    }
    do {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try a.write(to: store.live); try a.write(to: store.installed)
        try Data(sha16(data: a).utf8).write(to: store.hash)
        try c.write(to: saved)
        check(rejected { try install(b, allowed: { false }) } && agrees(a), "running game blocks install")
        try install(b)
        let old = store.backup.appendingPathComponent("installed.blob")
        check(agrees(b) && same(old, a) && !store.pending, "all three files installed with rollback")
        check(same(store.backup.appendingPathComponent("dota-saved.blob"), c), "saved input preserved")
        try install(c)
        check(agrees(c) && same(old, b), "the previous good cache rotates")
        check(rejected { try store.restore(stamp: "different", allowed: { true }) } && agrees(c), "refuse stale rollback")
        try store.restore(stamp: "v1", allowed: { true })
        check(agrees(b) && !store.pending, "manual rollback is consistent")
        var calls = 0
        check(rejected { try install(c) { calls += 1; return calls < 3 } } && store.pending, "interrupt before live rename")
        try store.restore(stamp: "v1", allowed: { true })
        check(agrees(b) && !store.pending, "recover after interruption")
        try install(c)
        try a.write(to: old)
        check(rejected { try store.restore(stamp: "v1", allowed: { true }) } && agrees(c), "reject damaged backup")
        try a.write(to: store.live)
        check(rejected { try install(b) } && same(store.live, a) && same(store.installed, c), "respect a new game write")
    } catch { check(false, "post-game cache fixture: \(error)") }
}

print(failures == 0 ? "all \(checks) checks passed" : "\(failures) of \(checks) checks failed")
exit(failures == 0 ? 0 : 1)
