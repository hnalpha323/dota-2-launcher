// A separate, read-only process follows one Dota PID, even if the launcher closes.
// It never waits for work on the caches, and the cache worker never waits for it.
import Cocoa

let temperatureKey = "recordTemperatures"
var temperatureReports: URL { dataDir.appendingPathComponent("Temperature Reports", isDirectory: true) }
var recordTemperatures: Bool { UserDefaults.standard.object(forKey: temperatureKey) as? Bool ?? true }

func startTemperatureMonitor(waitForGame: Bool = false) {
    guard !previewMode, recordTemperatures else { return }
    let monitor = Process()
    monitor.executableURL = helper("TemperatureMonitor")
    monitor.arguments = [waitForGame ? "--wait" : "--watch", temperatureReports.path]
    monitor.standardInput = FileHandle.nullDevice
    monitor.standardOutput = FileHandle.nullDevice
    monitor.standardError = FileHandle.nullDevice
    monitor.terminationHandler = { task in
        let ok = task.terminationReason == .exit && task.terminationStatus == 0
        let result = task.terminationStatus
        if !ok { DispatchQueue.main.async { log("temperature monitor exited with status \(result). Check the reports folder for partial data.") } }
    }
    do {
        try monitor.run()
        log("temperature monitor: \(waitForGame ? "waiting for Dota" : "Dota detected")")
    } catch {
        log("temperature monitor unavailable: \(error.localizedDescription)")
    }
}

extension Launcher {
    @objc func showTemperatureReports(_ sender: Any?) {
        guard !previewMode else { return }
        do {
            try fm.createDirectory(at: temperatureReports, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            if !NSWorkspace.shared.open(temperatureReports) { throw CocoaError(.fileReadUnknown) }
        } catch {
            let alert = NSAlert(error: error)
            alert.messageText = "Could not open temperature reports"
            alert.runModal()
        }
    }
}

final class TemperatureFeature: WindowFeature {
    override class func register() {
        WindowRows.add(.advanced, group: "Temperature reports", column: .full, order: 20) { context in
            let row = rowSwitch("Record temperatures while Dota runs", tip: "Applies to the next session. No fan speeds or game settings are changed.", width: context.width)
            row.isOn = recordTemperatures
            row.isEnabled = !previewMode
            row.onChange = { sender in
                if !previewMode { UserDefaults.standard.set(sender.state == .on, forKey: temperatureKey) }
            }
            rowAddTrailingButton(to: row, title: "Show Reports") { [weak launcher = context.launcher] _ in
                launcher?.showTemperatureReports(nil)
            }.isEnabled = !previewMode
            let note = rowNote("The menu bar shows the hottest CPU core and the CPU speed limit. Each game session saves a local report and CSV when Dota quits.", lines: 2, width: context.width)
            return [row, note]
        }
    }
}
