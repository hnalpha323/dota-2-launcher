// Read-only facts about the Mac and a sampler for watching it, from the launcher's own process.
// Nothing here touches the game process: no task_for_pid, no debugger, no reading its memory.
// The only per-process figure is proc_pid_rusage (footprint, CPU time), which the OS gives any
// process of the same user. Public APIs only (sysctl, Mach host statistics, IOKit, AppKit, Metal,
// MetalFX class methods). No values that identify the machine (serial numbers, UUIDs) are read.
//
//   readSystemFacts()          one-shot facts (chip, memory, GPU, MetalFX, displays)
//   SystemSampler.sample(pid:) one sample (memory pressure, compressed, swap, thermal, power,
//                              optional per-process footprint); cheap, safe to poll every second
//   --system / --system-json   prints both (main.swift)
//   SystemRows                 the System Info rows of the launcher window, read every 2 s while shown

import AppKit
import Foundation
import IOKit
import IOKit.ps
import Metal
#if canImport(MetalFX)
import MetalFX
#endif

// MARK: - One-shot facts

struct DisplayFacts: Codable {
    var id: UInt32              // CGDirectDisplayID: valid while connected, not a hardware identifier
    var name: String
    var isMain: Bool            // the display with the menu bar (CGMainDisplayID)
    var isBuiltIn: Bool
    var pixelWidth: Int         // the current mode in pixels (backing pixels, not points)
    var pixelHeight: Int
    var pointWidth: Int
    var pointHeight: Int
    var currentRefreshHz: Double?   // from the current display mode; nil when the mode reports 0 (adaptive panels)
    var maximumRefreshHz: Int       // NSScreen.maximumFramesPerSecond
    var minimumRefreshHz: Double?   // 1 / maximumRefreshInterval when it differs from the maximum
    var variableRefresh: Bool       // minimum and maximum refresh intervals differ (ProMotion, Adaptive-Sync)
    var proMotion: Bool             // built-in panel with variable refresh up to 120 Hz
}

struct SystemFacts: Codable {
    var macOSVersion: String
    var chip: String
    var physicalCores: Int
    var physicalMemoryBytes: UInt64
    var gpuName: String?
    var gpuRecommendedMaxWorkingSetBytes: UInt64?
    var gpuHasUnifiedMemory: Bool?
    var metalFXSpatial: Bool        // MTLFXSpatialScalerDescriptor.supportsDevice
    var metalFXTemporal: Bool       // MTLFXTemporalScalerDescriptor.supportsDevice
    var metalFXFrameInterpolation: Bool // MTLFXFrameInterpolatorDescriptor.supportsDevice (macOS 26+)
    var displays: [DisplayFacts]
}

func sysctlString(_ name: String) -> String? {
    var size = 0
    guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
    var buffer = [CChar](repeating: 0, count: size)
    guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
    return String(cString: buffer)
}

func sysctlInt(_ name: String) -> Int64? {
    var value: Int64 = 0
    var size = MemoryLayout<Int64>.size
    guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
    // Some entries are 32-bit; sysctl fills only `size` bytes (little endian), so the value holds.
    return size == 4 ? Int64(Int32(truncatingIfNeeded: value)) : value
}

func metalFXSupport(_ device: MTLDevice?) -> (spatial: Bool, temporal: Bool, interpolation: Bool) {
    guard let device = device else { return (false, false, false) }
    var result = (spatial: false, temporal: false, interpolation: false)
    #if canImport(MetalFX)
    if #available(macOS 13.0, *) {
        result.spatial = MTLFXSpatialScalerDescriptor.supportsDevice(device)
        result.temporal = MTLFXTemporalScalerDescriptor.supportsDevice(device)
    }
    // The macOS 26 frame interpolator is unavailable on this Intel target.
    #endif
    return result
}

func readDisplays() -> [DisplayFacts] {
    let main = CGMainDisplayID()
    return NSScreen.screens.compactMap { screen in
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
        let id = CGDirectDisplayID(number.uint32Value)
        let mode = CGDisplayCopyDisplayMode(id)
        let scale = screen.backingScaleFactor
        let pixelWidth = mode.map { $0.pixelWidth } ?? Int(screen.frame.width * scale)
        let pixelHeight = mode.map { $0.pixelHeight } ?? Int(screen.frame.height * scale)
        let current = mode.map { $0.refreshRate } ?? 0
        let variable = abs(screen.minimumRefreshInterval - screen.maximumRefreshInterval) > 1e-6
        let builtIn = CGDisplayIsBuiltin(id) != 0
        let maxHz = screen.maximumFramesPerSecond
        return DisplayFacts(
            id: id, name: screen.localizedName, isMain: id == main, isBuiltIn: builtIn,
            pixelWidth: pixelWidth, pixelHeight: pixelHeight,
            pointWidth: Int(screen.frame.width), pointHeight: Int(screen.frame.height),
            currentRefreshHz: current > 0 ? current : nil, maximumRefreshHz: maxHz,
            minimumRefreshHz: variable && screen.maximumRefreshInterval > 0 ? (1 / screen.maximumRefreshInterval).rounded() : nil,
            variableRefresh: variable, proMotion: builtIn && variable && maxHz >= 120)
    }
}

/// One-shot facts about this Mac.
func readSystemFacts() -> SystemFacts {
    let device = MTLCopyAllDevices().first { $0.name.contains("5500M") }
    let cores = Int(sysctlInt("hw.physicalcpu") ?? 0)
    let fx = metalFXSupport(device)
    return SystemFacts(
        macOSVersion: ProcessInfo.processInfo.operatingSystemVersionString,
        chip: sysctlString("machdep.cpu.brand_string") ?? "unknown",
        physicalCores: cores,
        physicalMemoryBytes: ProcessInfo.processInfo.physicalMemory,
        gpuName: device?.name, gpuRecommendedMaxWorkingSetBytes: device?.recommendedMaxWorkingSetSize,
        gpuHasUnifiedMemory: device?.hasUnifiedMemory,
        metalFXSpatial: fx.spatial, metalFXTemporal: fx.temporal, metalFXFrameInterpolation: fx.interpolation,
        displays: readDisplays())
}

// MARK: - Sampler

enum MemoryPressure: String, Codable { case normal, warning, critical, unknown }
enum ThermalLevel: String, Codable { case nominal, fair, serious, critical, unknown }
enum PowerSource: String, Codable { case ac, battery, ups, unknown }

struct ProcessSample: Codable {
    var pid: Int32
    var footprintBytes: UInt64          // ri_phys_footprint, what Activity Monitor calls Memory
    var lifetimeMaxFootprintBytes: UInt64
    var residentBytes: UInt64
    var cpuTimeSeconds: Double          // user + system since the process started (differences give CPU %)
}

struct SystemSample: Codable {
    var time: Date
    var uptimeSeconds: Double           // ProcessInfo.systemUptime, for intervals between samples
    var memoryPressure: MemoryPressure  // kern.memorystatus_vm_pressure_level
    var compressedBytes: UInt64         // memory held by the compressor (compressor_page_count)
    var freeBytes: UInt64               // free_count, which includes speculative pages (vm_stat lists them apart)
    var swapUsedBytes: UInt64
    var swapTotalBytes: UInt64
    var thermal: ThermalLevel
    var powerSource: PowerSource
    var lowPowerMode: Bool
    var process: ProcessSample?         // nil without a pid, or when the process is gone / not readable
}

/// Polled by the caller (`sample`), or on a timer (`start`). Holds no state besides the timer, so a
/// later session can log each sample from the handler (for example one line of JSON per second).
final class SystemSampler {
    private var timer: DispatchSourceTimer?

    static func sample(pid: Int32? = nil) -> SystemSample {
        let vm = vmStatistics()
        let swap = swapUsage()
        let info = ProcessInfo.processInfo
        return SystemSample(
            time: Date(), uptimeSeconds: info.systemUptime,
            memoryPressure: memoryPressure(),
            compressedBytes: vm.compressed, freeBytes: vm.free,
            swapUsedBytes: swap.used, swapTotalBytes: swap.total,
            thermal: thermalLevel(info.thermalState),
            powerSource: powerSource(),
            lowPowerMode: info.isLowPowerModeEnabled,
            process: pid.flatMap(processSample))
    }

    /// Calls `handler` on `queue` every `interval` seconds; `pid` is read on each tick so it can change.
    func start(interval: TimeInterval, queue: DispatchQueue = .global(qos: .utility),
               pid: @escaping () -> Int32? = { nil }, handler: @escaping (SystemSample) -> Void) {
        stop()
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: interval, leeway: .milliseconds(100))
        timer.setEventHandler { handler(SystemSampler.sample(pid: pid())) }
        timer.resume()
        self.timer = timer
    }

    func stop() { timer?.cancel(); timer = nil }
    deinit { stop() }

    static func memoryPressure() -> MemoryPressure {
        switch sysctlInt("kern.memorystatus_vm_pressure_level") {
        case 1: return .normal
        case 2: return .warning
        case 4: return .critical
        default: return .unknown
        }
    }

    static func vmStatistics() -> (compressed: UInt64, free: UInt64) {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return (0, 0) }
        let page = UInt64(vm_kernel_page_size)
        return (UInt64(stats.compressor_page_count) * page, UInt64(stats.free_count) * page)
    }

    static func swapUsage() -> (used: UInt64, total: UInt64) {
        var usage = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        guard sysctlbyname("vm.swapusage", &usage, &size, nil, 0) == 0 else { return (0, 0) }
        return (usage.xsu_used, usage.xsu_total)
    }

    static func thermalLevel(_ state: ProcessInfo.ThermalState) -> ThermalLevel {
        switch state {
        case .nominal: return .nominal
        case .fair: return .fair
        case .serious: return .serious
        case .critical: return .critical
        @unknown default: return .unknown
        }
    }

    static func powerSource() -> PowerSource {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let type = IOPSGetProvidingPowerSourceType(blob)?.takeUnretainedValue() as String? else { return .unknown }
        switch type {
        case kIOPMACPowerKey: return .ac
        case kIOPMBatteryPowerKey: return .battery
        case kIOPMUPSPowerKey: return .ups
        default: return .unknown
        }
    }

    /// Public per-process figures (proc_pid_rusage); works for processes of the same user.
    static func processSample(_ pid: Int32) -> ProcessSample? {
        var usage = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &usage) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(pid, RUSAGE_INFO_V4, $0)
            }
        }
        guard result == 0 else { return nil }
        var timebase = mach_timebase_info_data_t()
        mach_timebase_info(&timebase) // ri_*_time are in Mach absolute time units
        let nanos = Double(usage.ri_user_time + usage.ri_system_time) * Double(timebase.numer) / Double(timebase.denom)
        return ProcessSample(pid: pid, footprintBytes: usage.ri_phys_footprint,
                             lifetimeMaxFootprintBytes: usage.ri_lifetime_max_phys_footprint,
                             residentBytes: usage.ri_resident_size, cpuTimeSeconds: nanos / 1e9)
    }
}

// MARK: - Text and JSON (--system, --system-json)

private func gib(_ bytes: UInt64) -> String { String(format: "%.1f GB", Double(bytes) / 1_073_741_824) }
private func mib(_ bytes: UInt64) -> String { String(format: "%.0f MB", Double(bytes) / 1_048_576) }

func systemReportText(_ facts: SystemFacts, _ sample: SystemSample) -> String {
    var lines = [
        "macOS: \(facts.macOSVersion)",
        "chip: \(facts.chip), \(facts.physicalCores) physical cores",
        "memory: \(gib(facts.physicalMemoryBytes))" +
            (facts.gpuRecommendedMaxWorkingSetBytes.map { ", GPU recommended working set \(gib($0))" } ?? ""),
        "GPU: \(facts.gpuName ?? "none")\(facts.gpuHasUnifiedMemory == true ? " (unified memory)" : "")",
        "MetalFX: spatial \(facts.metalFXSpatial ? "yes" : "no"), temporal \(facts.metalFXTemporal ? "yes" : "no"), " +
            "frame interpolation \(facts.metalFXFrameInterpolation ? "yes" : "no")",
    ]
    for display in facts.displays {
        var text = "display\(display.isMain ? " (main)" : ""): \(display.name), \(display.pixelWidth)x\(display.pixelHeight) pixels" +
            " (\(display.pointWidth)x\(display.pointHeight) points)"
        text += ", \(display.currentRefreshHz.map { String(format: "%.0f Hz now", $0) } ?? "current rate not reported")"
        text += ", up to \(display.maximumRefreshHz) Hz"
        if display.variableRefresh { text += display.proMotion ? ", ProMotion" : ", variable refresh" }
        if let low = display.minimumRefreshHz { text += String(format: " (down to %.0f Hz)", low) }
        lines.append(text)
    }
    lines.append("sample: memory pressure \(sample.memoryPressure.rawValue), compressed \(gib(sample.compressedBytes)), " +
        "free \(mib(sample.freeBytes)), swap \(gib(sample.swapUsedBytes)) of \(gib(sample.swapTotalBytes)), " +
        "thermal \(sample.thermal.rawValue), power \(sample.powerSource.rawValue), Low Power Mode \(sample.lowPowerMode ? "on" : "off")")
    if let process = sample.process {
        lines.append(String(format: "process %d: footprint %@ (peak %@), resident %@, CPU time %.1f s", process.pid,
                            mib(process.footprintBytes), mib(process.lifetimeMaxFootprintBytes), mib(process.residentBytes), process.cpuTimeSeconds))
    }
    return lines.joined(separator: "\n")
}

func systemReportJSON(_ facts: SystemFacts, _ sample: SystemSample) -> String {
    struct Report: Codable { var facts: SystemFacts; var sample: SystemSample }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    encoder.dateEncodingStrategy = .iso8601
    guard let data = try? encoder.encode(Report(facts: facts, sample: sample)) else { return "{}" }
    return String(decoding: data, as: UTF8.self)
}

// MARK: - The facts of the window's pre-flight warnings (Help.swift, preflightWarnings)

/// One sample and the main display (the one with the menu bar, where the game opens) as the warnings need them;
/// "unknown" levels and a rate the mode does not report stay nil (no warning).
func preflightInputs(_ sample: SystemSample) -> PreflightInputs {
    var inputs = PreflightInputs(lowPowerMode: sample.lowPowerMode,
                                 memoryPressure: sample.memoryPressure == .unknown ? nil : sample.memoryPressure.rawValue,
                                 thermal: sample.thermal == .unknown ? nil : sample.thermal.rawValue)
    let main = CGMainDisplayID()
    if let display = readDisplays().first(where: { $0.isMain }) {
        inputs.refreshHz = display.currentRefreshHz.map { Int($0.rounded()) }
        inputs.maximumRefreshHz = display.maximumRefreshHz > 0 ? display.maximumRefreshHz : nil
    }
    let screen = NSScreen.screens.first {
        ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == main
    }
    if let screen = screen, abs(screen.minimumRefreshInterval - screen.maximumRefreshInterval) > 1e-6, screen.minimumRefreshInterval > 0 {
        inputs.variableTopHz = Int((1 / screen.minimumRefreshInterval).rounded())
    }
    return inputs
}

// MARK: - The System Info section of the launcher window

/// The "System Info" rows (Sections.swift): Display, Memory, Pressure and Thermal, read again every
/// 2 seconds while they are shown (nothing is read while the section is closed).
final class SystemInfoFeature: WindowFeature {
    override class func register() {
        WindowRows.add(.systemInfo, group: "", column: .full) { context in [SystemRows(width: context.width)] }
    }
}

final class SystemRows: FlippedView {
    static let rows = ["Display", "Memory", "Pressure", "Thermal"]
    private var values: [String: NSTextField] = [:]
    private lazy var facts = readSystemFacts()
    private let sampler = SystemSampler()
    private var sampling = false

    init(width: CGFloat) {
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: CGFloat(SystemRows.rows.count * 22)))
        for (index, name) in SystemRows.rows.enumerated() {
            let y = CGFloat(index * 22)
            let label = NSTextField(labelWithString: name)
            label.frame = NSRect(x: 0, y: y, width: 110, height: 18)
            let value = NSTextField(labelWithString: "")
            value.textColor = .secondaryLabelColor
            value.lineBreakMode = .byTruncatingTail
            value.frame = NSRect(x: 110, y: y, width: width - 110, height: 18)
            values[name] = value
            for view in [label, value] { addSubview(view) }
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    // Sample only while shown: the section's body is hidden while it is closed.
    override func viewDidMoveToWindow() { updateSampling() }
    override func viewDidHide() { updateSampling() }
    override func viewDidUnhide() { updateSampling() }
    private func updateSampling() {
        let shown = window != nil && !isHiddenOrHasHiddenAncestor
        guard shown != sampling else { return }
        sampling = shown
        if shown {
            update(SystemSampler.sample())
            sampler.start(interval: 2, queue: .main) { [weak self] in self?.update($0) }
        } else {
            sampler.stop()
        }
    }

    private func update(_ sample: SystemSample) {
        func set(_ name: String, _ text: String) { values[name]?.stringValue = text; values[name]?.toolTip = text }
        // The display the window is on (it can move), else the main one; re-read for rate changes.
        let screenID = (window?.screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
        let displays = readDisplays()
        if let display = displays.first(where: { $0.id == screenID }) ?? displays.first(where: { $0.isMain }) {
            var text = "\(display.pixelWidth)x\(display.pixelHeight)"
            text += display.currentRefreshHz.map { String(format: " @ %.0f Hz", $0) } ?? ""
            if display.currentRefreshHz.map({ Int($0.rounded()) }) != display.maximumRefreshHz { text += ", up to \(display.maximumRefreshHz) Hz" }
            if display.variableRefresh { text += display.proMotion ? ", ProMotion" : ", variable refresh" }
            set("Display", text)
        } else {
            set("Display", "unknown")
        }
        set("Memory", "\(gib(facts.physicalMemoryBytes))" + (facts.gpuRecommendedMaxWorkingSetBytes.map { ", GPU recommended working set \(gib($0))" } ?? ""))
        set("Pressure", "\(sample.memoryPressure.rawValue), \(gib(sample.compressedBytes)) compressed" +
            (sample.swapUsedBytes == 0 ? "" : ", swap \(gib(sample.swapUsedBytes))"))
        let power = ["ac": "power adapter", "battery": "battery", "ups": "UPS"][sample.powerSource.rawValue] ?? "power unknown"
        set("Thermal", "\(sample.thermal.rawValue), \(power)\(sample.lowPowerMode ? ", Low Power Mode" : "")")
    }
}
