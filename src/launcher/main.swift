// Dota 2 Launcher Intel: a standalone app you open instead of pressing Play in Steam. It finds the
// Dota 2 install through Steam's own records (Core.swift, findGame), shows the state of the
// shader caches, does the work that is due while the game is still closed (a build, rebuild or update check only with
// "Build the shader caches automatically" on, off by default since 2026-11-29, Help.swift dueWorkStartsNow, or when Rebuild shaders
// is pressed; the put-backs of kept caches, seconds long, always) (with a progress bar for the whole work and
// its percent, also on the Dock icon: DockProgress.swift), and then asks Steam to start the game
// (steam://rungameid/570), so the game runs exactly as if started from Steam:
// when the caches are missing or no longer valid (a Dota, macOS or MoltenVK update): rebuild the pipeline
// cache and fill Apple's Metal cache from the installed game files (Invoker.swift; the first tier, about 12 minutes at the
// default shader quality, about half an hour at the higher one; the full set only when asked for, FullSet.swift; resumable).
// The app never runs the game itself except through Steam's Play. Nothing is loaded into the game in normal
// play and no game option is set. Measurements and limits: README.md.
//
// Optional: it also works as a Steam launch option ("<this program> %command%"); it then starts
// the command Steam passes instead of asking Steam.
// The game is started when you press Play; a setting (off by default) starts it automatically, at once, when the check
// finds nothing to do or the work has finished (Help.swift, autoStartNow). After a start the window stays (the settings
// stay reachable) and the app keeps running; when the game quits, the check runs again. While Dota 2 is already running,
// Play is disabled. The Dock icon's menu has Play (Skip and play while work runs; Help.swift, dockMenuItems).
// Closing the window hides it (the work goes on; the Dock icon shows it again); Quit ends the app. Quit and Skip and
// play ask first when a step that has run a while would start over (Help.swift, startOverConfirmation).
// Argument: --quiet (no window unless there is work; starts the game); --preview opens the window with no side
// effect, for review and screenshots (Launcher.startPreview).
// Without a window: --info (game and cache state), --rebuild, --repair, --derive; --prepare runs the export and
// rules only; --update, --fingerprint, --plan, --diff and --delta-run check the incremental rebuild (Update.swift);
// --tier-run measures the two steps of a tiered rebuild against scratch copies (Invoker.swift); --clean removes the
// shader caches the app built (CleanCache.swift).
// Log and data: ~/Library/Application Support/Dota2LauncherIntel/. Build: make
import Cocoa

var previewMode = false
final class Launcher: NSObject, NSApplicationDelegate {
    let command: [String]
    var forceRebuild = false // set by the Rebuild button
    var tryAgain = false     // set by "Try again": the due work once more despite a remembered failure
    let quiet: Bool
    var state = CacheState()
    var firstStartTimer: Timer? // the first-start watcher (watchFirstStart)
    var busy = false
    /// The game was asked to start and has not appeared yet (or its first start is watched): Play is off meanwhile, and a
    /// job that ends must not start it again. Cleared when the game is seen running, or after `launchWaitSeconds`.
    var launched = false
    var launchStarted: Date?
    /// Skip and play was pressed: the game starts once the stopped work has ended (playClicked, startWork).
    var skipped = false
    /// Dota 2 appeared while work ran and the work was stopped (gameStopsWork, Help.swift); cleared when work next begins.
    var stoppedForGame = false
    /// Option was held as the app opened: no automatic start in this run (Help.swift, autoStartNow). The window says
    /// so once, when the automatic start would have started the game.
    var optionAtLaunch = false
    var optionNoted = false

    var window: NSWindow!
    var statusValues: [NSTextField] = []
    var statusDots: [NSTextField] = []
    let bar = NSProgressIndicator()
    let detail = NSTextField(labelWithString: "")
    /// The small line under the text line: the percent while work runs (with the note of a resumed rebuild at first);
    /// while the window is idle with a rebuild due, where a stopped one stands or how long one takes.
    let progressLine = NSTextField(labelWithString: "")
    let autoBuild = NSButton(checkboxWithTitle: "Build the shader caches automatically", target: nil, action: nil)
    let autoStart = NSButton(checkboxWithTitle: "Start Dota 2 automatically", target: nil, action: nil)
    let quitAfterStart = NSButton(checkboxWithTitle: "Close the app after Dota starts", target: nil, action: nil)
    let rebuildButton = NSButton(title: "Rebuild shaders", target: nil, action: nil)
    let playButton = NSButton(title: "Play", target: nil, action: nil)
    let defaults = UserDefaults.standard

    init(command: [String], quiet: Bool) {
        self.command = command
        self.quiet = quiet
        // "Build the shader caches automatically" is off by default since 2026-11-29 (Help.swift, autoBuildKey)
        defaults.register(defaults: [autoBuildKey: autoBuildDefault, "autoStart": false, quitAfterStartKey: false])
    }

    /// What is due in `state`, for the decisions in Help.swift.
    var dueInputs: DueWorkInputs {
        return DueWorkInputs(putBack: state.levelPlan.isPutBack, restoreBlob: state.restoreBlob, rebuild: state.rebuildReason != nil,
                             updateDue: state.updateDue != nil, unavailable: state.unavailable != nil, heldBack: state.heldBack != nil)
    }

    /// Whether the due work runs now (Help.swift, dueWorkStartsNow): the two put-backs always (seconds); a build, rebuild,
    /// the rest or the update check only with "Build the shader caches automatically" on or when asked for (Rebuild
    /// shaders, Try again, Build the full set); a remembered failure only by "Try again" (Update.swift).
    var rebuildDue: Bool {
        dueWorkStartsNow(dueInputs, autoBuild: defaults.bool(forKey: autoBuildKey), requested: forceRebuild || tryAgain)
    }
    /// Started by Steam with the game command, or opened on its own (then Steam is asked to start the game).
    var viaSteamOption: Bool { !command.isEmpty }
    var gameRunning = false {
        didSet {
            if gameRunning && !oldValue && !quiet && !viaSteamOption { startTemperatureMonitor() }
        }
    }
    /// Set from Skip and play or Quit until the stopped work's file step has ended, and while the shader caches are
    /// removed (CleanCache.swift): the text line shows it, the buttons stay off and nothing new starts (counted as work by
    /// Quit, which waits for the file step).
    var stopping: String?
    /// Result of the last job, shown on the text line while nothing else is going on.
    var notice: String?
    var watcher: Timer?

    /// The running work's plan, step and overall fraction (Incremental.swift), reset when it ends.
    var tracker = RebuildTracker()
    /// A row job's own measure (no plan: `.measured`, `.replaying`), shown never going down; reset when work begins.
    var rowFraction = MonotonicFraction()
    var rowMeasured = false
    /// Moves the bar, the Dock bar and the percent while work runs (the export, the derivations and put-backs send no counts).
    var progressTimer: Timer?
    /// When the running work began (the permission to notify is asked for once it has run a while) and how it ended
    /// (for the notification, WorkAlert.swift; nil: no notification).
    var workStarted: Date?
    var lastWorkEnd: WorkEnd?
    /// What a resumed rebuild goes on from (resumeNotice), shown on the small line once, for `resumeNoteSeconds`.
    var resumeNote: String?
    var resumeNoteUntil = Date.distantPast
    var resumeNoted = false
    let resumeNoteSeconds: TimeInterval = 20
    /// "Quit anyway" / "Skip anyway" was pressed: going on does not ask again. The start-over sheet is up.
    var quitConfirmed = false
    var skipConfirmed = false
    var startOverShowing = false
    /// applicationShouldTerminate answered "later": its reply is on the way (a second Quit meanwhile adds no waiter).
    var terminatePending = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        if previewMode { startPreview(); return } // inert: no log line, work, check, automatic start or watcher
        log("---- launcher \(appVersion) start, \(command.count) command arguments")
        optionAtLaunch = NSEvent.modifierFlags.contains(.option) // read first: the key may be let go while the state is read
        if optionAtLaunch { log("Option held at launch: no automatic start this time") }
        state = readState()
        gameRunning = !viaSteamOption && isRunning("dota2")
        let workDue = !gameRunning && rebuildDue
        if quiet && !workDue && !gameRunning && (state.gameFound || viaSteamOption) {
            log("caches valid, --quiet: no window")
            launchGame()
            return // only reached when it stays open to show the first start's progress
        }
        if NSApp.activationPolicy() != .regular { NSApp.setActivationPolicy(.regular) } // the window is needed: the Dock icon too
        buildMenu()
        buildWindow()
        refresh()
        if !quiet { // the notification when work ends (WorkAlert.swift); its click shows the window
            WorkAlert.shared.showWindow = { [weak self] in self?.showWindow(nil) }
            WorkAlert.shared.attach()
        }
        if !viaSteamOption { startGameWatcher() } // keep an eye on whether the game is running (it may be started elsewhere)
        if workDue { startWork() } else { autoStartIfWanted(workFailed: false) }
    }

    /// Whether the app ends after the game was asked to start: only with --quiet (no window to keep). The launch option
    /// ends it in any case (execv: the process becomes the game, so Steam keeps tracking it).
    var stayOpen: Bool { !quiet }

    /// Every 2 s: whether Dota runs. A start on its way ends when the game appears (or after launchWaitSeconds); when the
    /// game quits, the check of the app's start runs again (startWork: work that is due, as when the app opens; the game is
    /// not started again by it).
    func startGameWatcher() {
        watcher?.invalidate()
        watcher = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            DispatchQueue.global(qos: .utility).async {
                let running = isRunning("dota2")
                DispatchQueue.main.async { self?.gameWatched(running) }
            }
        }
    }

    func gameWatched(_ running: Bool) {
        let quitNow = gameRunning && !running
        var changed = running != gameRunning
        gameRunning = running
        if launched, firstStartTimer == nil, let started = launchStarted {
            if running {
                launched = false; launchStarted = nil; changed = true
                if quitAfterStartIfWanted(startedByApp: true, running: true) { return }
            } else if Date().timeIntervalSince(started) > launchWaitSeconds {
                launched = false; launchStarted = nil; changed = true
                notice = "Dota 2 has not started after \(Int(launchWaitSeconds / 60)) minutes; Steam may be waiting for you. Press Play to try again."
                log("launch: the game did not appear within \(Int(launchWaitSeconds)) s")
            }
        }
        if gameStopsWork(running: running, busy: busy, launched: launched, stopping: stopping != nil) {
            stopWorkForGame()
            return
        }
        if quitNow && !busy && stopping == nil && !launched && window != nil {
            log("the game quit: checking the caches again")
            notice = nil
            startWork(afterGame: true)
            return
        }
        if changed { refresh() }
    }

    /// "Close the app after Dota starts" (Help.swift, quitAfterStartNow): quits once the game the app started is running.
    @discardableResult
    func quitAfterStartIfWanted(startedByApp: Bool, running: Bool) -> Bool {
        guard quitAfterStartNow(setting: defaults.bool(forKey: quitAfterStartKey), preview: previewMode, startedByApp: startedByApp,
                                gameRunning: running, watchingFirstStart: firstStartTimer != nil, busy: busy, stopping: stopping != nil)
        else { return false }
        log("the game is running: closing the app (Close the app after Dota starts)")
        NSApp.terminate(nil)
        return true
    }

    /// Stops the running work because Dota 2 was started: its helpers end, a running file step is finished, and the
    /// finished steps stay. The work's end (startWork) clears `stopping`.
    func stopWorkForGame() {
        log("Dota 2 was started during the work: stopping it (finished steps are kept)")
        stoppedForGame = true
        Work.stop()
        endProgress()
        dismissStartOver()
        stopping = "Dota 2 was started: stopping the shader work..."
        refresh()
    }

    /// The automatic start (Help.swift, autoStartNow): at once, at the check of the app's start and at the end of work.
    func autoStartIfWanted(workFailed: Bool) {
        let running = gameRunning || (!viaSteamOption && isRunning("dota2"))
        func wanted(_ option: Bool) -> Bool {
            autoStartNow(setting: defaults.bool(forKey: "autoStart"), preview: previewMode, gameRunning: running, stopping: stopping != nil,
                         launched: launched, canStart: state.gameFound || viaSteamOption, workFailed: workFailed, optionHeld: option)
        }
        // opened by the app's own update (--after-update): the user pressed Install, not Play; no automatic start this time
        guard wanted(optionAtLaunch) else {
            if optionAtLaunch && !optionNoted && wanted(false) { // it would have started the game now: say why it did not
                optionNoted = true
                log("automatic start skipped: Option held at launch")
                notice = autoStartSkippedNotice(after: notice)
                refresh()
            }
            return
        }
        log("automatic start")
        launchGame()
    }

    /// Closing the window only hides it, as on the Mac: running work, a running game's watch and the Dock bar go on; the Dock icon
    /// or Window > Show Window brings it back, and Quit (Cmd+Q, the app menu, the Dock) ends the app.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if window != nil && !window.isVisible { showWindow(nil) }
        return true
    }

    @objc func showWindow(_ sender: Any?) {
        guard window != nil else { return }
        bringToFront(window) // also from a hidden app or a minimised window (Sections.swift)
    }

    /// Quitting during work stops its helpers and waits for a file step that is running (seconds: Work.fileStep), off the
    /// main thread; its finished steps stay. When a step that has run a while would start over, it asks first (the
    /// start-over sheet; not at logout, restart or shutdown, and a signal never asks: main.swift's entry point).
    /// Logout, restart and shutdown are never held: no sheet, and the wait for a running file step is as short as for a
    /// signal (quitWait, Help.swift); the reply is sent in every case once that wait ends.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard busy || stopping != nil else { return .terminateNow }
        if terminatePending { return .terminateLater } // the reply of the first Quit is on the way
        let bySystem = quitBySystem() // the quit Apple event is only current now
        if stopping == nil && !quitConfirmed && !bySystem {
            if startOverShowing { showWindow(nil); return .terminateCancel } // its sheet is up: that answer comes first
            if let ask = startOverConfirmation(runningStep(), action: .quit) {
                confirmStartOver(ask) { [weak self] in
                    self?.quitConfirmed = true
                    NSApp.terminate(nil) // asked again: now without the sheet
                }
                return .terminateCancel
            }
        }
        Work.stop()
        endProgress()
        if stopping == nil { stopping = "Stopping the shader work..."; refresh() }
        terminatePending = true
        let wait = quitWait(bySystem: bySystem)
        DispatchQueue.global(qos: .userInitiated).async {
            // returns after at most `wait` seconds, whether the file step ended or not: the reply always follows
            Work.endFileSteps(timeout: wait, waiting: { DispatchQueue.main.async { self.showFinishingFileStep() } })
            DispatchQueue.main.async { sender.reply(toApplicationShouldTerminate: true) }
        }
        return .terminateLater
    }

    /// The text while Skip or Quit waits for a file step that is running (Work.endFileSteps).
    func showFinishingFileStep() {
        stopping = "Finishing a file step (it must not be cut; minutes at most on a slow disk)..."
        refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if busy && !launched && !previewMode { log("quit during work: helpers stopped") }
        Work.stop()
        DockProgress.clear()
        DockProgress.badge(nil)
    }

    /// Quit by logout, restart or shutdown (the quit Apple event's reason): no sheet then.
    func quitBySystem() -> Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent, event.eventClass == kCoreEventClass, event.eventID == kAEQuitApplication,
              let reason = event.attributeDescriptor(forKeyword: kAEQuitReason)?.enumCodeValue else { return false }
        return [kAELogOut, kAEReallyLogOut, kAEShowRestartDialog, kAEShowShutdownDialog, kAERestart, kAEShutDown].map { OSType($0) }.contains(reason)
    }

    /// The step that runs now, for the start-over sheet (nil: no work with known steps is running).
    func runningStep() -> RunningStep? {
        guard busy, !launched, let step = tracker.step, let started = tracker.stepStarted else { return nil }
        return RunningStep(step: step, seconds: Date().timeIntervalSince(started))
    }

    /// The start-over sheet (Help.swift, startOverConfirmation) on the window, shown first if it was closed. `confirmed`
    /// runs after "Quit anyway" / "Skip anyway"; "Keep working" (Return) changes nothing.
    func confirmStartOver(_ text: ConfirmText, confirmed: @escaping () -> Void) {
        showWindow(nil)
        if let sheet = window.attachedSheet { window.endSheet(sheet) } // an instruction sheet: this question comes first
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = text.title
        alert.informativeText = text.body
        alert.addButton(withTitle: text.cancel) // the first button: the default, Return
        alert.addButton(withTitle: text.confirm).hasDestructiveAction = true
        startOverShowing = true
        alert.beginSheetModal(for: window) { [weak self] response in
            self?.startOverShowing = false
            if response == .alertSecondButtonReturn { confirmed() }
        }
    }

    /// The work ended while the start-over sheet was up: its question no longer holds, so it goes (as Keep working).
    func dismissStartOver() {
        guard startOverShowing, let sheet = window?.attachedSheet else { return }
        window.endSheet(sheet, returnCode: .cancel)
    }

    func buildMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "About \(appName)", action: #selector(showAbout(_:)), keyEquivalent: "").target = self
        if !previewMode && !viaSteamOption {
            menu.addItem(withTitle: "Show Temperature Reports", action: #selector(showTemperatureReports(_:)), keyEquivalent: "").target = self
            menu.addItem(withTitle: "Undo Last Vulkan Merge…", action: #selector(undoLastMerge(_:)), keyEquivalent: "").target = self
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit \(appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let item = NSMenuItem()
        item.submenu = menu
        let windows = NSMenu(title: "Window")
        windows.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windows.addItem(withTitle: "Show Window", action: #selector(showWindow(_:)), keyEquivalent: "").target = self
        let windowItem = NSMenuItem()
        windowItem.submenu = windows
        NSApp.mainMenu = NSMenu()
        NSApp.mainMenu!.addItem(item)
        NSApp.mainMenu!.addItem(windowItem)
    }

    /// The standard About panel: icon, name, version and a link to the project page.
    @objc func undoLastMerge(_ sender: Any?) {
        guard !previewMode, !viaSteamOption else { return }
        func explain(_ text: String) {
            let alert = NSAlert()
            alert.messageText = text
            alert.runModal()
        }
        guard !busy, !launched, !gameRunning, !isRunning("dota2") else {
            explain("Quit Dota and wait for shader work to finish first.")
            return
        }
        guard fm.fileExists(atPath: mergeStore.backup.appendingPathComponent("receipt.json").path) else {
            explain("There is no previous Vulkan merge to undo.")
            return
        }
        let alert = NSAlert()
        alert.messageText = "Restore the previous Vulkan cache?"
        alert.informativeText = "This removes the entries added by the last merge. The original backup and Apple’s Metal cache stay in place."
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Restore")
        guard alert.runModal() == .alertSecondButtonReturn, !busy, !launched else { return }
        let held = acquireRebuildLock()
        guard let lock = held.lock else { explain(held.failure ?? "Cache is busy."); return }
        let failure = undoCacheMerge()
        lock.release()
        state = readState()
        notice = failure ?? "Restored the Vulkan cache from before the last merge."
        refresh()
        if let failure = failure { explain(failure) }
    }

    @objc func showAbout(_ sender: Any?) {
        let centered = NSMutableParagraphStyle()
        centered.alignment = .center
        let link = NSMutableAttributedString(string: projectPage.replacingOccurrences(of: "https://", with: ""), attributes: [
            .link: URL(string: projectPage)!, .font: NSFont.systemFont(ofSize: 11), .paragraphStyle: centered,
        ])
        // the third-party notices: the file a packaged app carries (make dist), else the project's copy
        link.append(NSAttributedString(string: "\n\n", attributes: [.font: NSFont.systemFont(ofSize: 11), .paragraphStyle: centered]))
        link.append(NSAttributedString(string: "Third-party software and licences", attributes: [
            .link: thirdPartyNoticesURL(), .font: NSFont.systemFont(ofSize: 11), .paragraphStyle: centered,
        ]))
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: appName, .applicationVersion: appVersion, .version: "", .credits: link,
            .applicationIcon: NSApp.applicationIconImage as Any,
            NSApplication.AboutPanelOptionKey(rawValue: "Copyright"): "MIT License. Not affiliated with Valve.",
        ])
        NSApp.activate(ignoringOtherApps: true)
    }

    /// The window: game build and the three status rows, progress bar and text line, the two settings' checkboxes, the
    /// sections (Sections.swift: System Info; Advanced settings with Build the full set, FullSet.swift), and the
    /// buttons. The part above the sections keeps its size; the window grows when a section opens.
    func buildWindow() {
        WindowRows.registerFeatures()
        let width = WindowRows.width
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: 288),
                          styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false // closing hides it (applicationShouldHandleReopen shows it again)
        window.title = previewMode ? appName + " (preview)" : appName
        let view = window.contentView!
        view.addSubview(top)
        func add(_ control: NSView, _ frame: NSRect) { control.frame = frame; top.addSubview(control) }
        let full = width - 40

        // The part above the sections (y from its bottom edge). Since 2026-12-02 no line with the build and About above
        // the rows (the build is the Game row's value, About is in the app menu), and a third checkbox.
        top.frame = NSRect(x: 0, y: 0, width: width, height: topBaseHeight)
        for (index, name) in statusRowLabels.enumerated() {
            let y = CGFloat(208 - index * 24)
            let dot = NSTextField(labelWithString: "\u{25CF}")
            add(dot, NSRect(x: 20, y: y, width: 16, height: 18))
            statusDots.append(dot)
            add(NSTextField(labelWithString: name), NSRect(x: 40, y: y, width: 110, height: 18))
            let value = NSTextField(labelWithString: "")
            value.textColor = .secondaryLabelColor
            value.lineBreakMode = .byTruncatingTail
            add(value, NSRect(x: 150, y: y, width: full - 130, height: 18))
            statusValues.append(value)
        }

        bar.isIndeterminate = false
        bar.minValue = 0
        bar.maxValue = 1
        add(bar, NSRect(x: 20, y: 128, width: full, height: 16))
        detail.lineBreakMode = .byTruncatingMiddle
        detail.isSelectable = true
        add(detail, NSRect(x: 20, y: 106, width: full, height: 18))
        // its own line, so the step text above can be cut in the middle without ever cutting the percent (first on it)
        progressLine.font = .systemFont(ofSize: 11)
        progressLine.textColor = .secondaryLabelColor
        progressLine.lineBreakMode = .byTruncatingTail
        add(progressLine, NSRect(x: 20, y: warningsTop, width: full, height: 16))

        let separator = NSBox()
        separator.boxType = .separator
        add(separator, NSRect(x: 20, y: 78, width: full, height: 1))
        // the three settings: "Build the shader caches automatically" (off by default since 2026-11-29; until then "Rebuild
        // shader caches automatically when needed", on by default, same key), "Start Dota 2 automatically" and, since
        // 2026-12-02, "Close the app after Dota starts" (Help.swift, quitAfterStartNow)
        autoBuild.toolTip = autoBuildTip
        autoStart.toolTip = autoStartTip
        quitAfterStart.toolTip = quitAfterStartTip
        for (index, pair) in [(autoBuild, autoBuildKey), (autoStart, "autoStart"), (quitAfterStart, quitAfterStartKey)].enumerated() {
            pair.0.state = defaults.bool(forKey: pair.1) ? .on : .off
            pair.0.target = self
            pair.0.action = #selector(settingChanged(_:))
            pair.0.identifier = NSUserInterfaceItemIdentifier(pair.1)
            add(pair.0, NSRect(x: 20, y: CGFloat(48 - index * 24), width: full, height: 20))
        }

        // In the preview, --preview-open 1 or 0 opens or closes every section (for screenshots).
        let forceOpen = previewMode ? launchFlags["--preview-open"].map { $0 == "1" } : nil
        sections = SectionsPanel(width: width, launcher: self, remember: !previewMode, forceOpen: forceOpen)
        sections.onResize = { [weak self] in self?.layoutWindow() }
        // in a scroll view: on a small screen the open sections are taller than the screen has room for (layoutWindow)
        sectionsScroll.documentView = sections
        sectionsScroll.drawsBackground = false
        sectionsScroll.borderType = .noBorder
        sectionsScroll.hasVerticalScroller = true
        sectionsScroll.autohidesScrollers = true
        sectionsScroll.scrollerStyle = .overlay
        view.addSubview(sectionsScroll)

        // Buttons: clear space above them and between them.
        rebuildButton.target = self
        rebuildButton.action = #selector(rebuildClicked(_:))
        // the bezels start and end where the text column does (Sections.swift, alignButton)
        alignButton(rebuildButton, x: textColumnLeft, y: 14, width: 146)
        playButton.target = self
        playButton.action = #selector(playClicked(_:))
        playButton.keyEquivalent = "\r"
        alignButton(playButton, x: width - textColumnLeft - 130, y: 14, width: 130)
        for button in [rebuildButton, playButton] { view.addSubview(button) }

        // the pre-flight warnings go between the small line and the separator: what is above moves up by their height
        topBase = top.subviews.filter { $0.frame.minY >= warningsTop }.map { ($0, $0.frame.minY) }
        NotificationCenter.default.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: window,
                                               queue: .main) { [weak self] _ in self?.updateWarnings() }

        layoutWindow()
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    let top = NSView()
    var sections: SectionsPanel!
    let sectionsScroll = NSScrollView()
    /// The line above the scroll area (always; outside it, so the scroll area's clipped edge never draws over it) and the
    /// one under it while the sections scroll (layoutWindow).
    let scrollTopLine = NSBox(), scrollBottomLine = NSBox()

    /// The pre-flight warnings (Help.swift, preflightWarnings): one line each under the small line, with a warning
    /// symbol, in the secondary colour; none when nothing is wrong, and then the window is as it was without them. Read
    /// again on every refresh and every 5 s while the window is visible and Dota 2 is not running (SystemSampler); while
    /// the game runs there are none. They never block or delay anything. In --preview, --preview-warn shows sample ones.
    var warningTexts: [String] = []
    var warningViews: [NSView] = []
    let warningSampler = SystemSampler()
    var warningPolling = false
    var previewWarnings: [String]?
    var topBase: [(NSView, CGFloat)] = [] // the part above the warnings and its y without them
    let topBaseHeight: CGFloat = 238
    let warningLineHeight: CGFloat = 18
    /// The small line's y: the warnings go under it, above the separator.
    let warningsTop: CGFloat = 88

    func updateWarnings(_ sample: SystemSample? = nil) {
        guard window != nil else { return }
        let poll = previewWarnings == nil && !gameRunning && window.occlusionState.contains(.visible)
        if poll != warningPolling {
            warningPolling = poll
            if poll { warningSampler.start(interval: 5, queue: .main) { [weak self] in self?.updateWarnings($0) } }
            else { warningSampler.stop() }
        }
        let warnings = previewWarnings ?? (gameRunning ? [] : preflightWarnings(preflightInputs(sample ?? SystemSampler.sample())))
        let lines = warnings + ["VAC treatment of externally built caches is unknown. Test offline."]
        guard lines != warningTexts else { return }
        warningTexts = lines
        warningViews.forEach { $0.removeFromSuperview() }
        warningViews = []
        let extra = CGFloat(lines.count) * warningLineHeight
        for (view, y) in topBase { view.frame.origin.y = y + extra }
        top.frame.size.height = topBaseHeight + extra
        func symbol(_ name: String, _ description: String) -> NSImage? {
            NSImage(systemSymbolName: name, accessibilityDescription: description)?
                .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 10, weight: .regular))
        }
        for (index, text) in lines.enumerated() {
            let y = warningsTop + extra - warningLineHeight * CGFloat(index + 1)
            let icon = NSImageView(frame: NSRect(x: 20, y: y + 1, width: 14, height: 14))
            icon.image = symbol("exclamationmark.triangle", "Warning")
            icon.contentTintColor = .secondaryLabelColor
            let label = NSTextField(labelWithString: text)
            label.font = .systemFont(ofSize: 11)
            label.textColor = .secondaryLabelColor
            label.lineBreakMode = .byTruncatingTail
            label.toolTip = text
            label.frame = NSRect(x: 38, y: y, width: top.frame.width - 58, height: 16)
            for view in [icon, label] { top.addSubview(view); warningViews.append(view) }
        }
        layoutWindow()
    }

    /// Stacks buttons, sections and the top part from the bottom up and sizes the window to them, keeping
    /// its top edge where it is. The window never gets taller than its screen has room for: the sections then scroll
    /// (a 14-inch display is 982 points high; both sections open with the experimental rows are about 1,000), and a
    /// window that would reach below the screen's usable area is moved up. In --preview,
    /// --preview-screen-height <points> stands in for the screen's usable height.
    func layoutWindow() {
        let buttonsBand: CGFloat = 52
        let chrome = window.frameRect(forContentRect: .zero).height // the title bar
        var visible = (window.screen ?? NSScreen.main)?.visibleFrame
        if previewMode, let forced = launchFlags["--preview-screen-height"].flatMap(Double.init), var v = visible {
            v.origin.y = v.maxY - CGFloat(forced); v.size.height = CGFloat(forced); visible = v
        }
        let shown = sectionsShownHeight(content: Double(sections.frame.height), screen: visible.map { Double($0.height) },
                                        fixed: Double(chrome + buttonsBand + 12 + top.frame.height))
        sections.frame.origin = .zero
        sectionsScroll.frame = NSRect(x: 0, y: buttonsBand, width: top.frame.width, height: CGFloat(shown))
        // the line above the scroll area always; only when the sections do not fit: a line under it too (the content is cut
        // there) and a scroll bar that shows without scrolling (legacy style: it sits in the window's right margin, right of the rows'
        // text column); when they fit, no lines and the overlay bar of before, which then never shows
        let overflows = sectionsOverflow(content: Double(sections.frame.height), shown: shown)
        let full = top.frame.width - 40
        scrollTopLine.frame = NSRect(x: 20, y: sectionsScroll.frame.maxY, width: full, height: 1)
        scrollBottomLine.frame = NSRect(x: 20, y: sectionsScroll.frame.minY - 1, width: full, height: 1)
        for line in [scrollTopLine, scrollBottomLine] where line.superview == nil {
            line.boxType = .separator
            window.contentView?.addSubview(line)
        }
        scrollBottomLine.isHidden = !overflows
        let style: NSScroller.Style = overflows ? .legacy : .overlay
        if sectionsScroll.scrollerStyle != style { sectionsScroll.scrollerStyle = style }
        sectionsScroll.autohidesScrollers = !overflows
        top.frame.origin = NSPoint(x: 0, y: sectionsScroll.frame.maxY + 12)
        let old = window.frame
        var frame = window.frameRect(forContentRect: NSRect(x: 0, y: 0, width: top.frame.width, height: top.frame.maxY))
        frame.origin = NSPoint(x: old.minX, y: old.maxY - frame.height)
        if let v = visible { // kept inside the screen's usable area (its top edge first when both cannot hold)
            if frame.minY < v.minY { frame.origin.y = v.minY }
            if frame.maxY > v.maxY { frame.origin.y = v.maxY - frame.height }
        }
        window.setFrame(frame, display: true, animate: window.isVisible)
    }

    /// `--preview`: the window for review and screenshots, with no side effect. Nothing is logged and no work,
    /// check, automatic start or game watcher starts; Rebuild and Play and the two settings' checkboxes do nothing
    /// (the ticks show the saved settings); whether a section is open is not saved.
    func startPreview() {
        state = readState()
        // --preview-warn lowpower,memory,thermal,refresh: those pre-flight warnings with sample values in place of the
        // sampled ones (Help.swift, preflightWarnings: its order and cap); without it the preview reads the Mac as the app does
        if let spec = launchFlags["--preview-warn"] {
            let names = Set(spec.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })
            var sample = PreflightInputs()
            if names.contains("lowpower") { sample.lowPowerMode = true }
            if names.contains("memory") { sample.memoryPressure = "warning" }
            if names.contains("thermal") { sample.thermal = "serious" }
            if names.contains("refresh") { sample.refreshHz = 60; sample.maximumRefreshHz = 144 }
            previewWarnings = preflightWarnings(sample)
        }
        buildMenu()
        buildWindow()
        refresh()
        for button in [rebuildButton, playButton] {
            button.onAction { [weak self] button in
                guard let self = self else { return }
                // an instruction is only a sheet (no side effect), so the preview shows it as the real button would
                if button === self.rebuildButton, let help = rebuildHelp(unavailable: self.state.unavailable, releasesPage: releasesPage) {
                    showHelp(help, on: self.window); return
                }
                // Skip and play over the sample work: its start-over sheet, as the real button would ask
                if button === self.playButton, self.busy, let ask = startOverConfirmation(self.runningStep(), action: .skip) {
                    self.confirmStartOver(ask) { self.detail.stringValue = "Preview: \"\(ask.confirm)\" is inert; nothing is stopped." }
                    return
                }
                self.detail.stringValue = "Preview: \"\(button.title)\" is inert; nothing is started."
            }
        }
        for box in [autoBuild, autoStart, quitAfterStart] { box.target = nil; box.action = nil }
        // --preview-work <fraction>[,<step>]: the window as if work ran at that overall fraction;
        // --preview-idle <step>[,<passes kept>]: idle with a rebuild that an earlier run stopped there
        if let spec = launchFlags["--preview-work"] { showPreviewWork(spec) }
        else if let spec = launchFlags["--preview-idle"] { showPreviewIdle(spec) }
        // --preview-firststart <fraction>: the first-start watcher's lines and bar at that fraction ("-": the game
        // still starting, no growth yet); no timer, the window stays a normal one, the Dock bar is not drawn
        if let spec = launchFlags["--preview-firststart"] {
            busy = true
            playButton.isEnabled = false
            let fraction = Double(spec).map { min(max($0, 0), 1) }
            let lines = firstStartLines(fraction)
            detail.stringValue = lines.text
            progressLine.stringValue = lines.small
            bar.isIndeterminate = false
            bar.doubleValue = fraction ?? 0
        }
        // --preview-option: the line shown when Option held at the app's opening skipped the automatic start
        if launchFlags["--preview-option"] != nil { notice = autoStartSkippedNotice(after: nil); refresh() }
        // --preview-notify done|fullset|putback|update|starting|failed: the text the notification at the end of
        // that work would have, on the text line (nothing is posted)
        if let which = launchFlags["--preview-notify"] {
            var end = WorkEnd(failure: nil, ran: .rebuild, seconds: 700)
            switch which {
            case "fullset": end.rest = true
            case "putback": end.ran = .putBack; end.seconds = 20
            case "update": end.ran = .update; end.seconds = 90
            case "failed": end.failure = "3 shader libraries failed to compile; caches left as they were"
            default: break
            }
            let text = workEndNotification(end, windowInFront: false, gameStarting: which == "starting") ?? "(none)"
            notice = "Notification (not posted): \(text)"
            refresh()
        }
        // --preview-help rebuild, fullset, clean or cleanbusy: that button's sheet at once, as if its condition held (for review
        // and screenshots of the text); quit or skip: the start-over sheet with sample values
        let forced: HelpText?
        switch launchFlags["--preview-help"] {
        case "rebuild": forced = rebuildHelp(unavailable: state.unavailable ?? "an example reason", releasesPage: releasesPage)
        case "fullset": forced = fullSetHelp(busy: false, gameRunning: true, quality: shaderQuality())
        case "clean", "cleanrestore", "cleanplain", "cleanbusy": // the confirmation of Remove the shader caches (three or two answers), or its refusal while Dota runs (CleanCache.swift)
            forced = nil
            let which = launchFlags["--preview-help"]!
            DispatchQueue.main.async { CleanCacheFeature.previewSheet(which, launcher: self) }
        case "quit", "skip":
            forced = nil
            let sample = RunningStep(step: .replay, seconds: 130)
            if let ask = startOverConfirmation(sample, action: launchFlags["--preview-help"] == "quit" ? .quit : .skip) {
                DispatchQueue.main.async { self.confirmStartOver(ask) { self.detail.stringValue = "Preview: \"\(ask.confirm)\" is inert; nothing is stopped." } }
            }
        default: forced = nil
        }
        if let help = forced { DispatchQueue.main.async { showHelp(help, on: self.window) } }
    }

    /// `--preview-work <fraction>[,<step>]` in `--preview`: the bar, the step text, the percent, the Dock bar
    /// and "Skip and play" of work at that overall fraction (0...1), inert: nothing runs, nothing is logged. The plan is
    /// the first tier at video.txt's shader quality; `<step>` puts the fraction into that step and picks the plan it
    /// belongs to: export, derive, replay, spreads, install (the first tier); rest-replay, rest-spreads, rest-install
    /// (the first tier and the rest); check-derive, delta-replay, delta-spreads (the update check with its delta);
    /// putback (a kept level put back), blob (the kept cache file put back). Counts in the step text are sample values.
    func showPreviewWork(_ spec: String) {
        let parts = spec.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let wanted = min(max(Double(parts.first ?? "") ?? 0.5, 0), 1)
        let name = parts.count > 1 ? parts[1] : ""
        let named = name == "blob" ? .putBack : RebuildStep(rawValue: name)
        let kind: RebuildPlanKind
        switch named {
        case .restReplay?, .restSpreads?, .restInstall?: kind = .tierThenRest
        case .checkDerive?, .deltaReplay?, .deltaSpreads?: kind = .delta
        case .putBack?: kind = name == "blob" ? .blob : .putBack
        default: kind = .firstTier
        }
        let plan = RebuildPlan(kind: kind, quality: shaderQuality())
        // the step the fraction falls into (or the one named, the fraction held inside it) and its own fraction
        let step = named.flatMap { plan.steps.contains($0) ? $0 : nil }
            ?? plan.steps.last { plan.before($0) <= wanted * plan.total } ?? plan.steps[0]
        let low = plan.before(step), weight = plan.weight(step)
        let own = min(max((wanted * plan.total - low) / max(weight, 1), 0), step.timed ? 0.9 : 1)
        let q1 = plan.quality > 0
        let passes = step == .deltaSpreads ? 35 : step == .restSpreads ? (q1 ? 189 : 199) : (q1 ? 157 : 189)
        let now = Date()
        busy = true
        tracker.begin(RebuildStepStart(plan: plan, step: step), at: now.addingTimeInterval(-own * weight))
        if step.compiles { tracker.measured(own) }
        let pass = "pass \(min(passes, Int(own * Double(passes)) + 1)) of \(passes)"
        let text: String
        switch step {
        case .export: text = kind == .putBack ? "Putting back the shader caches built earlier for these video settings..."
            : kind == .delta ? "Checking what the Dota update changed..." : "Preparing shaders: reading the game's files (only what changed)..."
        case .derive: text = "Preparing shaders: deriving the pipelines from the game files..."
        case .checkDerive: text = "Checking what the Dota update changed: deriving the pipelines..."
        case .replay: text = replayText(compiled: Int(own * (q1 ? 1_232_723 : 349_996)), total: q1 ? 1_232_723 : 349_996, note: "first part")
        case .spreads:
            text = replayText(compiled: Int(own * (q1 ? 3_873_735 : 1_100_000)), total: q1 ? 3_873_735 : 1_100_000, note: "first part, " + pass)
        case .restReplay: text = replayText(compiled: Int(own * (q1 ? 5_986_966 : 1_391_407)), total: q1 ? 5_986_966 : 1_391_407, note: "the rest")
        case .restSpreads:
            text = replayText(compiled: Int(own * (q1 ? 18_603_705 : 4_400_000)), total: q1 ? 18_603_705 : 4_400_000, note: "the rest, " + pass)
        case .deltaReplay: text = replayText(compiled: Int(own * 8_992), total: 8_992, note: "new pipelines")
        case .deltaSpreads: text = replayText(compiled: Int(own * 31_000), total: 31_000, note: pass)
        case .putBack: text = kind == .blob ? "Putting back the shader cache the last rebuild installed..."
            : "Putting back the shader caches built earlier for these video settings..."
        case .install, .restInstall: text = "Checking the shaders for the game's first start..."
        }
        refresh() // "Skip and play", Rebuild off
        detail.stringValue = text
        showProgress()
    }

    /// `--preview-idle <step>[,<passes kept>]` in `--preview`: the window idle with a rebuild due that an earlier
    /// run stopped at `<step>` (replay or spreads of the first tier; rest-replay or rest-spreads of the rest on top of an
    /// installed first tier), every step before it kept and, for passes, `<passes kept>` of them: the
    /// small line says where it stands ("Stopped at N%; going on ..."), from the same function as a real stop. Inert.
    func showPreviewIdle(_ spec: String) {
        let parts = spec.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let step = parts.first.flatMap { RebuildStep(rawValue: $0) } ?? .replay
        let passesKept = parts.count > 1 ? Int(parts[1]) ?? 0 : 0
        let plan = RebuildPlan(kind: step.isRest ? .tierThenRest : .firstTier, quality: shaderQuality())
        var kept = KeptSteps(stamp: "preview", metal: 0, hasBefore: true)
        for s in plan.steps.prefix(while: { $0 != step }) {
            if let marker = resumeMarker(s, kind: plan.kind) { kept.steps[marker] = s == .derive ? 1 : 0 } // "set" holds a count
        }
        if step.isPasses, let marker = resumeMarker(step, kind: plan.kind) { kept.steps[marker] = passesKept }
        state.rebuildReason = "an earlier rebuild was stopped (preview)"
        state.duePlan = plan
        state.resume = resumePoint(kept, stamp: "preview", metalNow: 0, plan: plan, checks: ResumeChecks(wantRest: step.isRest))
        refresh()
    }

    func setStatus(_ row: Int, _ status: StatusRow) {
        statusValues[row].stringValue = status.text
        statusValues[row].toolTip = status.text
        statusDots[row].textColor = statusColor(status.ok)
    }

    /// The window's status rows (Help.swift: gameStatusRow, shaderCacheStatusRow, metalStatusRow).
    var statusInputs: StatusInputs {
        StatusInputs(gameFound: state.gameFound, build: state.build, unavailable: state.unavailable, blobBytes: state.blobBytes,
                     heldBack: state.heldBack != nil, rebuildReason: state.rebuildReason, updateDue: state.updateDue != nil,
                     putBack: state.levelPlan.isPutBack, restDue: state.restDue, tierOnly: state.tierOnly != nil,
                     metalPresent: state.metalPresent)
    }

    func refresh() {
        updateWarnings()
        let status = statusInputs
        setStatus(0, gameStatusRow(status))
        setStatus(1, shaderCacheStatusRow(status))
        setStatus(2, metalStatusRow(status))
        // the same conditions as the Dock menu's items (Help.swift, playItem / rebuildItem); Rebuild is also enabled in a
        // copy that cannot rebuild: the click then shows how to get one that can
        let inputs = actionInputs()
        for (button, item) in [(rebuildButton, rebuildItem(inputs)), (playButton, playItem(inputs))] {
            button.title = item.title
            button.isEnabled = item.enabled
        }
        if let text = stopping { // Skip or Quit: waiting for the stopped work's file step
            detail.stringValue = text
            detail.toolTip = nil
            progressLine.stringValue = ""
            NotificationCenter.default.post(name: .launcherRefreshed, object: self)
            return
        }
        guard !busy else { return } // a running job writes the text line and the small line itself
        // a rebuild that is due (automatic rebuilds off, Try again, a stopped one): where a stopped one stands, or how
        // long one takes; empty when none is due or Dota runs
        let idle = idleLineText(duePlan: state.duePlan, resume: state.resume, canRebuild: state.gameFound && state.unavailable == nil,
                                gameRunning: gameRunning)
        progressLine.stringValue = idle ?? ""
        progressLine.toolTip = idle
        if !state.gameFound && !viaSteamOption {
            detail.stringValue = "Dota 2 was not found in any Steam library."
        } else if gameRunning {
            // after work stopped for the game, its result stays readable while the game runs
            detail.stringValue = (stoppedForGame ? notice : nil) ?? "Dota 2 is already running."
            detail.toolTip = detail.stringValue
        } else if launched {
            detail.stringValue = "Starting Dota 2 through Steam..."
        } else {
            detail.stringValue = notice ?? state.heldBack ?? state.levelText ?? state.tierText ?? stalenessWarning()
                ?? (state.unavailable == nil ? "Ready." : "This copy of the app cannot build the shader caches (\(state.unavailable!)). Press Rebuild shaders for the steps.")
            detail.toolTip = detail.stringValue
        }
        NotificationCenter.default.post(name: .launcherRefreshed, object: self) // rows that follow the state (Sections.swift)
    }

    // MARK: Work

    /// A watched game exit can merge the saved Vulkan cache and must never relaunch Dota.
    func startWork(afterGame: Bool = false) {
        Work.reset() // a Skip and play before stopped the earlier work; that work has ended (startWork runs only when idle)
        busy = true
        stoppedForGame = false
        DockProgress.badge(nil) // a failure's "!" until the next start
        refresh()
        let force = forceRebuild
        let requested = forceRebuild || tryAgain
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            let fresh = readState(forceRebuild: force) // off the main thread (hashes the cache file); assigned there
            let rebuildNext: Bool = DispatchQueue.main.sync {
                self.state = fresh
                self.refresh()
                let due = self.dueInputs
                let mainNow = dueWorkStartsNow(due, autoBuild: self.defaults.bool(forKey: autoBuildKey), requested: requested)
                return mainNow && self.busy && !self.stoppedForGame
            }
            let failure = rebuildNext ? self.runRebuild(forceRebuild: force, afterGame: afterGame) : nil
            let after = readState()
            DispatchQueue.main.async {
                if self.skipped { // Skip and play: the stopped work has ended; now the game starts
                    self.skipped = false
                    self.stopping = nil
                    self.workFinished(after)
                    if !self.terminatePending { self.launchGame() } // Quit after Skip and play: the app ends, no game
                    return
                }
                guard !self.launched else { return }
                if self.stoppedForGame && !self.terminatePending { self.stopping = nil }
                self.workFinished(after)
                // not after work that failed or was stopped (nothing due any more is no failure)
                if !afterGame { self.autoStartIfWanted(workFailed: failure != nil && failure != nothingDue) }
                self.notifyWorkEnd()
            }
        }
    }

    /// The notification when work ends while the window is not in front (Help.swift, workEndNotification): never with
    /// --quiet (no window to come back to) or in the preview (it runs no work).
    func notifyWorkEnd() {
        guard let end = lastWorkEnd else { return }
        lastWorkEnd = nil
        let inFront = window != nil && window.isVisible && !window.isMiniaturized && window.isKeyWindow && NSApp.isActive && !NSApp.isHidden
        guard !quiet, !previewMode, let text = workEndNotification(end, windowInFront: inFront, gameStarting: launched) else { return }
        WorkAlert.shared.post(end.ran == .blob && end.failure == nil ? (mergeNotice ?? text) : text)
    }

    func workFinished(_ after: CacheState) {
        forceRebuild = false
        tryAgain = false
        busy = false
        state = after
        bar.isIndeterminate = false
        bar.stopAnimation(nil)
        endProgress()
        dismissStartOver()
        refresh()
    }

    // MARK: Overall progress, percent, Dock

    /// Work begins: a new tracker, the progress timer (steps without counts move the bar by time). `start`: the part a
    /// stopped rebuild kept, when it will count (the idle line said "Stopped at N%"): the percent starts there.
    func beginProgress(startingAt start: Double = 0) {
        tracker = RebuildTracker(startingAt: start)
        rowFraction = MonotonicFraction()
        rowMeasured = false
        workStarted = Date()
        lastWorkEnd = nil
        resumeNote = nil
        resumeNoted = false
        progressLine.stringValue = ""
        progressTimer?.invalidate()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.showProgress() }
    }

    /// Every end of work: success, failure, a stop, Skip and play, nothing due, the game starting, Quit.
    func endProgress() {
        progressTimer?.invalidate()
        progressTimer = nil
        tracker = RebuildTracker()
        workStarted = nil
        resumeNote = nil
        DockProgress.clear()
    }

    /// The bar, the Dock bar and the percent from the tracker (once it knows the plan; before the first step start the
    /// bar is as beginProgress left it). The shown fraction never goes down (MonotonicFraction).
    func showProgress() {
        let now = Date()
        if !quiet, let started = workStarted { WorkAlert.shared.askIfDue(workSeconds: now.timeIntervalSince(started)) }
        guard stopping == nil, let fraction = tracker.shownFraction(at: now) else { return }
        bar.stopAnimation(nil)
        bar.isIndeterminate = false
        bar.doubleValue = fraction
        DockProgress.show(fraction)
        let text = progressLineText(fraction, note: now < resumeNoteUntil ? resumeNote : nil)
        if progressLine.stringValue != text { progressLine.stringValue = text; progressLine.toolTip = text }
    }

    /// One progress report of the rebuild, on the main thread.
    func showStep(_ step: RebuildProgress) {
        guard stopping == nil, busy else { return } // Skip or Quit: the window shows the stop now
        switch step {
        case .step(let start):
            let now = Date()
            tracker.begin(start, at: now)
            // what a resumed rebuild goes on from: decided by the first step after the export (and after the update
            // check's list, which always runs again, and a put-back, which keeps nothing), shown once
            if !resumeNoted && ![.export, .checkDerive, .putBack].contains(start.step) {
                resumeNoted = true
                if let note = resumeNotice(start) { resumeNote = note; resumeNoteUntil = now.addingTimeInterval(resumeNoteSeconds) }
            }
            showProgress()
        case .preparing(let text):
            detail.stringValue = text
            if tracker.plan == nil && !rowMeasured {
                // no measure for these steps (and none shown before in this work): a moving bar, no number
                bar.isIndeterminate = true
                bar.startAnimation(nil)
            }
        case .replaying(let compiled, let total, let note):
            let fraction = min(Double(compiled) / Double(max(total, 1)), 1)
            detail.stringValue = replayText(compiled: compiled, total: total, note: note)
            if tracker.plan != nil {
                tracker.measured(fraction)
                showProgress()
            } else {
                showRowFraction(fraction)
            }
        }
    }

    /// A row job's bar, Dock bar and percent (no plan): the fraction never goes down, and the percent is always on the
    /// small line, as for the rebuild.
    func showRowFraction(_ fraction: Double) {
        rowMeasured = true
        let f = rowFraction.update(fraction)
        bar.stopAnimation(nil)
        bar.isIndeterminate = false
        bar.doubleValue = f
        DockProgress.show(f)
        let text = percentText(f)
        if progressLine.stringValue != text { progressLine.stringValue = text; progressLine.toolTip = text }
    }

    /// The due work on this thread; returns its failure (nil: done; nothingDue: nothing was due under the lock).
    @discardableResult
    func runRebuild(forceRebuild: Bool, afterGame: Bool) -> String? {
        let snapshot: CacheState = DispatchQueue.main.sync {
            self.beginProgress(startingAt: self.state.resume?.fraction ?? 0)
            self.bar.doubleValue = 0
            self.detail.stringValue = self.state.levelText ?? self.state.tierText ?? "Compiling shaders..."
            return self.state
        }
        let started = Date()
        log("rebuild: \(snapshot.levelPlan.isPutBack ? snapshot.levelPlan.summary : snapshot.rebuildReason ?? snapshot.updateDue.map { "update check: \($0)" } ?? "?")")
        let result = runDueWork(forceRebuild: forceRebuild, afterGame: afterGame, approved: snapshot) { step in
            DispatchQueue.main.async { self.showStep(step) }
        }
        // a stop by the game watcher reads as such, not as a bare "stopped"
        let failure = result == "stopped" && DispatchQueue.main.sync(execute: { self.stoppedForGame }) ? gameStartedDuringWork : result
        let elapsed = Date().timeIntervalSince(started), seconds = Int(elapsed)
        let stillWanted = DispatchQueue.main.sync { self.busy }
        let ran = lastDueWork
        if let failure = failure {
            log(failure == nothingDue ? "rebuild: nothing due any more" : failure == otherWorkDue ? "rebuild: \(failure)"
                : "\(ran == .putBack || ran == .blob ? "put-back" : "rebuild") failed: \(failure)")
        } else {
            log("\(mergeNotice != nil ? "post-game check" : ran == .putBack || ran == .blob ? "put-back" : "rebuild") done in \(seconds) s; installed \(fileSize(liveBlob)) bytes")
        }
        guard stillWanted else { return failure ?? "stopped" } // the user pressed Skip: the game starts once this ends
        let text = (mergeNotice ?? deltaQuarantineNotice).flatMap { failure == nil ? $0 : nil }
            ?? dueWorkNotice(failure: failure, ran: ran, seconds: seconds, interruption: failure.map(isInterruption) ?? false)
        let end = WorkEnd(failure: failure, ran: ran, rest: snapshot.restDue, seconds: elapsed,
                          interruption: failure.map(isInterruption) ?? false)
        DispatchQueue.main.sync {
            self.lastWorkEnd = end
            self.endProgress() // the timer must not move the bar back after this
            if failure == nil { self.bar.doubleValue = 1 }
            if let failure = failure, !isInterruption(failure) { DockProgress.badge("!") } // cleared at the next start
            self.notice = text
            self.detail.stringValue = text
        }
        return failure
    }

    // MARK: Buttons, launch, the Dock menu

    @objc func settingChanged(_ sender: NSButton) {
        // takes effect at the next check (ticking "Start Dota 2 automatically" does not start the game now)
        defaults.set(sender.state == .on, forKey: sender.identifier!.rawValue)
        refresh()
    }

    @objc func rebuildClicked(_ sender: Any?) {
        guard !busy && stopping == nil else { return }
        if let help = rebuildHelp(unavailable: state.unavailable, releasesPage: releasesPage) { showHelp(help, on: window); return }
        // the work that is due (an update check stays one, a wanted rest the rest), also with building automatically off
        // and once despite a remembered failure; with nothing due, a rebuild from scratch (Help.swift, rebuildRequest)
        if rebuildRequest(dueInputs) == .dueWork { tryAgain = true } else { forceRebuild = true }
        startWork() // reads the state itself
    }

    @objc func playClicked(_ sender: Any?) {
        guard stopping == nil else { return } // Skip was pressed: the game starts once the file step has ended
        if !viaSteamOption && isRunning("dota2") { // checked again at the moment of the click
            gameRunning = true
            refresh()
            return
        }
        if busy {
            // a step that has run a while would start over: ask first (Help.swift, startOverConfirmation)
            if !skipConfirmed {
                if startOverShowing { return } // its sheet is up
                if let ask = startOverConfirmation(runningStep(), action: .skip) {
                    confirmStartOver(ask) { [weak self] in
                        self?.skipConfirmed = true
                        self?.playClicked(nil) // checked again: the work may have ended meanwhile
                    }
                    return
                }
            }
            log("work skipped by the user")
            busy = false
            skipped = true
            Work.stop() // the rebuild's helpers; it ends at its next step and keeps what it finished
            endProgress()
            stopping = "Stopping the shader work..."
            refresh()
            // the game starts when the stopped work has ended (startWork's end): a running file step is never cut, and since
            // the app stays open, nothing may be left holding the file steps' lock (Work.endFileSteps is for the app's end)
            return
        }
        launchGame()
    }

    /// Starts the game. Standalone it asks Steam and stays open (with --quiet it ends); after a rebuild with new shaders it
    /// shows how far the game's one-time compile is. Until 2026-11-27 the app ended right after asking Steam (or after
    /// the first-start watch). In launch-option mode the process becomes the game (execv).
    func launchGame() {
        guard !launched else { return }
        launched = true
        endProgress() // the Dock bar and badge go before the game starts (or the app becomes the game: execv)
        DockProgress.badge(nil)
        guard viaSteamOption else {
            // Standalone: let Steam start the game, exactly as its own Play button does.
            let url = "steam://rungameid/\(dotaAppID)"
            notice = nil
            log("launch: open \(url)")
            let before = metalLibraryBytes()
            if quiet { startTemperatureMonitor(waitForGame: true) }
            run("/usr/bin/open", [url])
            if let expected = pendingFirstStart() { watchFirstStart(expected: expected, base: before); return }
            if !stayOpen { exit(0) }
            launchStarted = Date()
            refresh()
            return
        }
        window?.orderOut(nil)
        becomeGame(command)
    }

    /// The game's first start after a rebuild compiles every new shader once before the menu
    /// appears (several minutes for a large cache). Shows the progress from the growth of Apple's
    /// library cache, then quits. Ends early when the cache stops growing while the game runs
    /// (nothing left to compile) or when the game quits; what was not compiled stays pending.
    func watchFirstStart(expected: Int, base: Int) {
        if window == nil { NSApp.setActivationPolicy(.regular); buildMenu(); buildWindow() } // (it started without a Dock icon)
        watcher?.invalidate()
        busy = true
        refresh()
        progressLine.stringValue = ""
        playButton.isEnabled = false
        // Steam and then the game come to the front while it loads; keep the progress above them.
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.orderFrontRegardless()
        bar.isIndeterminate = false
        bar.doubleValue = 0
        // the fraction is the library cache's growth over the growth the rebuild measured (firstStartFile), as a whole
        // percent that never goes down, like the work's (Help.swift, firstStartLines); until 2026-11-27 a time estimate
        showFirstStart(nil)
        log("first start: watching, about \(expected) bytes expected")
        let started = Date()
        var last = base, lastGrowth = Date(), seenGame = false
        var shown = MonotonicFraction()
        firstStartTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [self] _ in
            let now = metalLibraryBytes(), running = isRunning("dota2")
            if running && !seenGame { seenGame = true; gameRunning = true }
            if now > last { last = now; lastGrowth = Date() }
            let done = max(0, now - base)
            let fraction = min(Double(done) / Double(expected), 1)
            if done > 0 { showFirstStart(shown.update(fraction)) }
            let idle = Date().timeIntervalSince(lastGrowth), elapsed = Date().timeIntervalSince(started)
            var finished: String?
            if fraction >= 0.98 { finished = "compiled" }
            else if seenGame && done > 0 && idle > 20 { finished = "cache stopped growing" }
            else if seenGame && done == 0 && elapsed > 60 { finished = "nothing to compile" }
            else if seenGame && !running { finished = "game quit" }
            else if !seenGame && elapsed > 180 { finished = "game did not start" }
            guard let reason = finished else { return }
            firstStartTimer?.invalidate()
            let rest = expected - done
            setPendingFirstStart(reason == "game quit" || reason == "game did not start" ? rest : nil)
            log("first start: \(reason) after \(Int(elapsed)) s, \(done) of \(expected) bytes")
            DockProgress.clear()
            if !stayOpen { exit(0) }
            endFirstStartWatch(reason: reason, gameRunning: running)
        }
    }

    /// The watcher's bar, Dock bar, text line and percent (nil: no growth yet, no number).
    func showFirstStart(_ fraction: Double?) {
        let lines = firstStartLines(fraction)
        detail.stringValue = lines.text
        detail.toolTip = lines.text
        progressLine.stringValue = lines.small
        progressLine.toolTip = nil
        bar.doubleValue = fraction ?? 0
        if let f = fraction { DockProgress.show(f) } // the game's first compile on the Dock too; cleared at the watch's end
    }

    /// The first-start watch has ended and the app stays: the window back to a normal one, the game watcher again, and
    /// the check when the game has quit already.
    func endFirstStartWatch(reason: String, gameRunning running: Bool) {
        firstStartTimer = nil
        window.level = .normal
        window.collectionBehavior = []
        busy = false
        launched = false
        launchStarted = nil
        gameRunning = running
        bar.doubleValue = 0
        switch reason {
        case "game quit": notice = "Dota 2 quit before its first start had compiled every new shader; it compiles the rest at its next start."
        case "game did not start": notice = "Dota 2 has not started after 3 minutes; Steam may be waiting for you. Press Play to try again."
        default: notice = "Dota 2 compiled its new shaders once; later starts skip that."
        }
        if !viaSteamOption { startGameWatcher() }
        if reason == "game quit" { startWork(afterGame: true); return } // the check after the game, as gameWatched
        if quitAfterStartIfWanted(startedByApp: true, running: running) { return }
        refresh()
    }

    // MARK: The Dock menu

    /// The window's state for its buttons and the Dock menu (Help.swift).
    func actionInputs() -> WindowActionInputs {
        WindowActionInputs(gameFound: state.gameFound, viaSteamOption: viaSteamOption, gameRunning: gameRunning, busy: busy,
                           stopping: stopping != nil, launched: launched, heldBack: state.heldBack != nil)
    }

    /// The Dock icon's menu (Help.swift, dockMenuItems): Play, or Skip and play while work runs, under the button's
    /// conditions and through the button's code (owner, 2026-12-02: the other items went).
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        guard window != nil else { return nil }
        let menu = NSMenu()
        menu.autoenablesItems = false
        for item in dockMenuItems(actionInputs()) {
            let entry = NSMenuItem(title: item.title, action: #selector(dockItemChosen(_:)), keyEquivalent: "")
            entry.target = self
            entry.isEnabled = item.enabled
            entry.representedObject = item.action.rawValue
            menu.addItem(entry)
        }
        return menu
    }

    @objc func dockItemChosen(_ sender: NSMenuItem) {
        guard let key = sender.representedObject as? String, let action = WindowAction(rawValue: key) else { return }
        switch action {
        case .play: playButton.performClick(nil) // the button's own action (inert in --preview), checked again there
        case .rebuild: showWindow(nil); rebuildButton.performClick(nil)
        }
    }
}

func becomeGame(_ steamCommand: [String]) -> Never {
    // The Steam hand-off replaces this process. Let the helper wait for the real game.
    startTemperatureMonitor(waitForGame: true)
    let program = steamCommand // Pass Steam’s exact command through without modifying arguments or libraries.
    log("launch: \(program.joined(separator: " "))")
    var arguments: [UnsafeMutablePointer<CChar>?] = program.map { strdup($0) }
    arguments.append(nil)
    // the app ignores SIGINT / SIGTERM to catch them in dispatch sources; an ignored signal stays ignored across
    // execv, so the game gets the default handling back first
    signal(SIGINT, SIG_DFL)
    signal(SIGTERM, SIG_DFL)
    execv(program[0], &arguments)
    log("could not start the game: \(String(cString: strerror(errno)))")
    exit(1)
}

/// Whether another copy of the app runs (a process named like this one's program, not this process), found without
/// AppKit or LaunchServices: asking those would register this process as an app (see the hand-over below).
func otherCopyOfAppRuns() -> Bool {
    let name = (CommandLine.arguments.first.map { ($0 as NSString).lastPathComponent }) ?? "Dota2Launcher"
    let own = String(ProcessInfo.processInfo.processIdentifier)
    return run("/usr/bin/pgrep", ["-x", name]).output.split(whereSeparator: \.isNewline).contains { $0.trimmingCharacters(in: .whitespaces) != own }
}

// MARK: - Without a window (maintenance and tests)

/// The no-window work (--rebuild, --update) has no window to watch for the game: this does, every
/// 2 s as the window's watcher. When Dota 2 appears the helpers end and the work stops at its next step (finished steps
/// are kept), as in the window.
func stopWorkWhenGameAppears() {
    DispatchQueue.global(qos: .utility).async {
        while !Work.stopped {
            Thread.sleep(forTimeInterval: 2)
            if isRunning("dota2") {
                log("Dota 2 was started during the work: stopping it (finished steps are kept)")
                Work.stop()
            }
        }
    }
}

let usage = "usage: Dota2Launcher [--quiet] [game command...]   (the window)\n" +
    "       Dota2Launcher --preview   (the window with no side effect: nothing starts; for review)\n" +
    "       Dota2Launcher --info | --rebuild   (no window; the rebuild derives the pipelines from the game files and\n" +
    "       installs the first tier: duration depends on the Mac; the full set is the window's\n" +
    "       \"Build the full set\")\n" +
    "       Dota2Launcher --prepare   (Invoker export and rules only: no replay, nothing installed)\n" +
    "       Dota2Launcher --undo-merge   (restore the verified cache from before the last merge)\n" +
    "       Dota2Launcher --merge-after-game   (process a changed game save without launching Dota)\n" +
    "       Dota2Launcher --repair   (put back the shader cache the last rebuild installed, if it changed)\n" +
    "       Dota2Launcher --clean [remove]   (remove the shader caches the app built: its file in the game, Apple's Metal\n" +
    "       cache for Dota, the app's caches folder; the game's own file from before goes back, not with remove; not while\n" +
    "       Dota or shader work runs; CleanCache.swift)\n" +
    "       Dota2Launcher --derive <folder>   (Invoker's database, member lists and the tier table's relearning data,\n" +
    "       kept there; for experiments)\n" +
    "       Dota2Launcher --system | --system-json [pid]   (Mac facts and one sample; SystemInfo.swift)\n" +
    "       Dota2Launcher --update   (no window: do what is due, as the window would: update check or rebuild)\n" +
    "       Dota2Launcher --fingerprint   (the stamp stored and of now, and which fields differ; nothing runs)\n" +
    "       Dota2Launcher --plan [--no-export]   (what the app would do after an update, and why; installs nothing)\n" +
    "       Dota2Launcher --diff <installed-set.txt> <derive folder> [<out folder>]   (new and gone pipelines, the\n" +
    "       delta's spread schedule; with <out folder> also its lists)\n" +
    "       Dota2Launcher --delta-run <replay helper> <base blob> <derive folder> <installed-set.txt> <out blob>\n" +
    "       (level 3 against scratch copies, for test V1; Update.swift)\n" +
    "       Dota2Launcher --tier-run <replay helper> <derive folder> <out folder> [--first-only]   (the first tier, then\n" +
    "       the rest, against scratch copies, for measurements; Invoker.swift)\n" +
    "       Folders, for tests (before or after a command): --data <dir> --game-dir <dir> --steam-dir <dir>\n" +
    "       --metal-cache <dir>; removing the shader caches needs all four or none\n" +
    "       With --preview: --preview-open 0|1, --preview-work <fraction>[,<step>], --preview-idle <step>[,<passes>],\n" +
    "       --preview-firststart <fraction>|-, --preview-option, --preview-notify <which>, --preview-help <which>,\n" +
    "       --preview-screen-height <points> (the screen's usable height: the sections scroll when they do not fit),\n" +
    "       --preview-warn lowpower,memory,thermal,refresh (sample pre-flight warnings)"

/// The text of the replay's progress, for the window and the command line: short enough for the window's line with the
/// rest's eight-digit counts at level 1 (the line is cut in the middle, which would hide the pass number).
func replayText(compiled: Int, total: Int, note: String) -> String {
    "Compiling shaders\(note.isEmpty ? "" : " (\(note))"): \(grouped(min(compiled, total))) of about \(grouped(total))"
}

/// 1,234,567: counts in the window's and the command line's progress text (one formatter: called per progress report).
func grouped(_ n: Int) -> String { groupedFormatter.string(from: NSNumber(value: n)) ?? String(n) }
private let groupedFormatter: NumberFormatter = {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.locale = Locale(identifier: "en_US_POSIX")
    f.usesGroupingSeparator = true
    f.groupingSeparator = ","
    f.groupingSize = 3
    return f
}()

/// The rebuild lock for a command that writes the app's shared state (the export, the caches), held until it exits;
/// another copy holding it ends the command with runDueWork's words.
var commandLock: RebuildLock?
func lockForCommand() {
    let held = acquireRebuildLock()
    guard let lock = held.lock else { print(held.failure ?? "the rebuild lock is not available"); exit(1) }
    commandLock = lock
}

func commandLine(_ action: String) -> Never {
    let needsState = ["--info", "--rebuild", "--repair", "--update"].contains(action)
    let state = needsState ? readState(forceRebuild: action == "--rebuild") : CacheState()
    if needsState && action != "--info" && !state.gameFound { print("Dota 2 was not found (looked at \(game.path))"); exit(1) }
    switch action {
    case "--info":
        print("launcher \(appVersion), data in \(dataDir.path)")
        print("game: \(state.gameFound ? "build \(state.build) at \(game.path)" : "not found (looked at \(game.path))")")
        print("shader cache: " + (state.gameFound ? "\(state.blobBytes) bytes; \(state.rebuildReason.map { "rebuild due: \($0)" } ?? "valid")" +
              (state.rebuildReason == nil ? state.tierOnly.map { "; \(tierOnlyText($0))" } ?? "" : "") : "-"))
        print("metal cache: \(state.metalPresent ? "present" : "empty"), libraries \(metalLibraryBytes()) bytes")
        print("rebuild: \(rebuildWayName)\(state.unavailable.map { "; cannot run: \($0)" } ?? "")")
        if let due = state.updateDue { print("update check: due, \(due)") }
        print("shader quality: \(shaderQuality()) in video.txt; caches for \(storedStamp()?.set("quality") ?? "-"); kept for another level: \(keptLevelsText())")
        if state.levelPlan != .same { print("settings change: \(state.levelPlan.summary)") }
        if let held = state.heldBack { print("held back: \(held)") }
        if let point = state.resume { print("stopped rebuild: \(stoppedText(point)) (read from the kept steps; the window's idle line)") }
        let header = installedSetHeader()
        if !header.isEmpty { print("installed list: \(header["pipelines"] ?? "?") pipelines, full rebuild \(header["full"] ?? "?"), \(header["added_since_full"] ?? "0") added since") }
        print("first tier: \(firstTierInfo())")
        if let last = (try? String(contentsOf: updatesFile, encoding: .utf8))?.split(separator: "\n").dropFirst().last {
            let f = last.split(separator: "\t")
            if f.count > 7 { print("last update: Dota \(f[1]) -> \(f[2]), level \(f[3]), \(f[6]) new pipelines, \(f[5]) shader files changed") }
        }
        print("engine table: \(engineTableText())")
        print("first start: \(pendingFirstStart().map { "pending, the game compiles about \($0) bytes of new shaders once" } ?? "nothing pending")")
        exit(0)
    case "--rebuild", "--update":
        stopWorkWhenGameAppears()
        if action == "--update" && !state.restoreBlob && !state.levelPlan.isPutBack && state.rebuildReason == nil && state.updateDue == nil { print("nothing due"); exit(0) }
        if action == "--update", let held = state.heldBack { print(held); exit(1) }
        var last = -1000
        let failure = runDueWork(forceRebuild: action == "--rebuild") { step in
            switch step {
            case .preparing(let text): print(text)
            case .replaying(let compiled, let total, let note):
                if last < 0 || (compiled == 0 && last > 0) || compiled - last >= 100_000 { print(replayText(compiled: compiled, total: total, note: note)); last = compiled }
            case .step: break // the window's overall bar only
            }
        }
        if failure == nothingDue { print("nothing due"); exit(0) }
        print(failure.map { "\(action == "--update" ? "update" : "rebuild") failed: \($0)" }
              ?? (action == "--update" ? "done; shader cache \(fileSize(liveBlob)) bytes; stamp: \(storedStamp()?.text ?? "-")" : "rebuilt; installed \(fileSize(liveBlob)) bytes"))
        exit(failure == nil ? 0 : 1)
    case "--prepare": // Invoker without the replay: export (changed entries only) and the rules, no writes to the game
        if let reason = invokerUnavailable() { print("Invoker unavailable: \(reason)"); exit(2) }
        lockForCommand()
        let started = Date()
        if let failure = updateInvokerExport() { print(failure); exit(1) }
        print("export up to date in \(Int(Date().timeIntervalSince(started))) s: \(invokerExport.path)")
        let work = fm.temporaryDirectory.appendingPathComponent("dota-launcher-prepare-\(ProcessInfo.processInfo.processIdentifier)")
        defer { try? fm.removeItem(at: work) }
        try? fm.createDirectory(at: work, withIntermediateDirectories: true)
        let result = run(synthTool.path, ["derive", invokerExport.path, invokerConventions.path, work.path, "--quality", String(shaderQuality()), "--modules-only"])
        print(result.output.trimmingCharacters(in: .whitespacesAndNewlines))
        print("stamp: \(currentStamp(macos: macOSBuild(), list: storedStamp()?.set("list")).text)")
        exit(result.status == 0 ? 0 : 1)
    case "--undo-merge", "--merge-after-game":
        guard launchFlags.partialFolders == nil else { print("Redirect all four folders together for a cache test."); exit(2) }
        guard !isRunning("dota2") else { print("Quit Dota 2 first."); exit(1) }
        if action == "--undo-merge" {
            lockForCommand()
            if let failure = undoCacheMerge() { print(failure); exit(1) }
            print("Previous shader cache restored.")
            exit(0)
        }
        let fresh = readState()
        guard fresh.restoreBlob else { print("No changed game cache eligible for merging."); exit(0) }
        stopWorkWhenGameAppears()
        let failure = runDueWork(afterGame: true, approved: fresh) { if case .preparing(let text) = $0 { print(text) } }
        print(failure ?? mergeNotice ?? "Done")
        exit(failure == nil ? 0 : 1)
    case "--repair": // the blob changed since the rebuild: put back the kept copy (seconds), no rebuild
        guard state.restoreBlob else { print(state.rebuildReason.map { "nothing to put back; \($0)" } ?? "shader cache unchanged since the rebuild"); exit(state.rebuildReason == nil ? 0 : 1) }
        lockForCommand()
        let failure = rebuildCaches(state: state) { if case .preparing(let text) = $0 { print(text) } }
        print(failure ?? "shader cache put back (\(fileSize(liveBlob)) bytes)")
        exit(failure == nil ? 0 : 1)
    case "--derive": // Invoker's database and member lists into the folder given next, kept (for experiments)
        guard let dir = arguments.first else { print("usage: Dota2Launcher --derive <folder>"); exit(2) }
        if let reason = invokerUnavailable() { print("Invoker unavailable: \(reason)"); exit(2) }
        lockForCommand()
        if let failure = updateInvokerExport() { print(failure); exit(1) }
        let work = URL(fileURLWithPath: dir)
        try? fm.createDirectory(at: work, withIntermediateDirectories: true)
        let set = buildInvokerSet(work: work, tierDump: true) { print($0) }
        print(set.database.map { "\(set.pipelines) pipelines: \($0.path)" } ?? "failed: \(set.note)")
        exit(set.database == nil ? 1 : 0)
    case "--clean": // the window's "Remove the shader caches" (CleanCache.swift), with the same refusals
        if let refused = launchFlags.partialFolders { print("--clean: \(refused)"); exit(2) }
        guard fm.fileExists(atPath: moltenVK.path) else { print("Dota 2 was not found (looked at \(game.path))"); exit(1) }
        if let help = cleanCacheHelp(busy: false, gameRunning: isRunning("dota2")) { print("\(help.title). \(help.intro ?? "")"); exit(1) }
        guard !cleanPlan(readCleanInputs()).isEmpty else { print(cleanCacheNotice(removed: 0, failure: nil, stampGone: true)); exit(0) }
        // `--clean remove`: the game's own file from before is not put back (the window's "Remove" when it is kept)
        let result = cleanShaderCaches(choice: arguments.first == "remove" ? .removeAll : .restoreGameFile) { print("removed: \(cleanStepText($0))") }
        if let help = result.refused { print("\(help.title): \(help.steps.first ?? "")"); exit(1) }
        print(cleanCacheNotice(removed: result.done.count, failure: result.failure, stampGone: result.stampGone))
        exit(result.failure == nil ? 0 : 1)
    case "--fingerprint", "--plan", "--diff", "--delta-run", "--tier-run":
        incrementalCommand(action)
    default:
        print(usage)
        exit(2)
    }
}

/// The no-window flags of the incremental rebuild (docs/incremental-rebuild.md): every level can be checked
/// without the game. Only `--update` (above) installs anything.
func incrementalCommand(_ action: String) -> Never {
    let started = Date()
    func elapsed() -> String { String(format: "%.2f s", Date().timeIntervalSince(started)) }
    switch action {
    case "--fingerprint":
        let stored = storedStamp()
        let now = currentStamp(macos: macOSBuild(), list: stored?.set("list"))
        let cost = elapsed()
        print("stored: \(stored.map { ($0.legacy ? "(version 1) " : "") + $0.text } ?? "none")")
        print("now:    \(now.text)")
        if let stored = stored {
            let changes = now.changes(from: stored)
            print("changed: \(changes.isEmpty ? "nothing" : changes.joined(separator: "; "))")
            print("decision: \(!stored.envChanges(now).isEmpty ? "full rebuild (env)" : changes.isEmpty && !stored.legacy ? "nothing" : "update check (hint or set)")")
        }
        print("fingerprint read in \(cost) (launch cost; the export listing and the renderer SHA-256 run only in the update check)")
        let baseline = EngineBaseline.parse((try? String(contentsOf: engineKnownFile, encoding: .utf8)) ?? "")
        let sha = rendererSHA256()
        for name in rendererLibraries {
            print("renderer \(name): \(sha[name].map { String($0.prefix(16)) } ?? "missing"), table learned with \(baseline.renderer[name].map { String($0.prefix(16)) } ?? "?")")
        }
        exit(0)
    case "--plan":
        let noExport = arguments.first == "--no-export"
        let state = readState()
        guard state.gameFound else { print("plan: nothing (Dota 2 was not found)"); exit(1) }
        print("shader quality: \(shaderQuality()) in video.txt; installed caches for \(storedStamp()?.set("quality") ?? "-")" +
              "; kept for another level: \(keptLevelsText())")
        if let text = state.levelText { print("window: \(text)") }
        if state.levelPlan.isPutBack { print("plan: \(state.levelPlan.summary) (export at this level checked against them first)"); exit(0) }
        if state.restoreBlob { print("plan: put back the kept cache file (\(state.rebuildReason ?? ""))"); exit(0) }
        print("first tier: \(firstTierInfo())")
        if state.restDue, let text = state.tierText {
            print("window: \(text)")
            print("plan: build the rest of the set (\(tierEstimate(quality: shaderQuality()).rest), wanted) and install the full set; the kept steps are used when they are there")
            exit(0)
        }
        if let reason = state.rebuildReason {
            let mode = currentRebuildMode()
            print("plan: full rebuild (\(reason)); \(rebuildEstimate(quality: shaderQuality(), mode: mode)) at shader quality \(shaderQuality())" +
                  (mode == .firstTier ? " (the first tier; the full set is optional)" : "")); exit(0)
        }
        guard let stored = storedStamp(), state.updateDue != nil || noExport else { print("plan: nothing"); exit(0) }
        if let reason = invokerUnavailable() { print("cannot check: \(reason)"); exit(2) }
        lockForCommand()
        let oldManifest = try? String(contentsOf: invokerManifest, encoding: .utf8)
        if noExport { print("export: not run (--no-export); the manifest on disk is taken as it is") }
        else if let failure = updateInvokerExport() { print(failure); exit(1) }
        let work = fm.temporaryDirectory.appendingPathComponent("dota-launcher-plan-\(ProcessInfo.processInfo.processIdentifier)")
        defer { try? fm.removeItem(at: work) }
        let found = findUpdate(stored: stored, oldManifest: oldManifest, work: work) { print($0) }
        let r = found.record
        print("update \(r.from) -> \(r.to): entries changed \(r.entriesChanged)")
        if let d = found.diff {
            print("diff: \(d.newGraphics.count) new graphics, \(d.newCompute.count) new compute, \(d.goneCount) gone, \(d.quarantinedLeftOut) quarantined left out; " +
                  "modules \(r.modulesNew) new, \(r.modulesGone) gone; list \(found.current?.count ?? 0)")
        }
        print("plan: \(found.plan.summary)")
        print("checked in \(elapsed())")
        exit(0)
    case "--diff":
        guard arguments.count >= 2, let installed = PipelineSet.read(URL(fileURLWithPath: arguments[0])) else {
            print("usage: Dota2Launcher --diff <installed-set.txt> <derive folder with set.txt and groups.tsv> [<out folder>]"); exit(2)
        }
        let dir = URL(fileURLWithPath: arguments[1])
        guard let current = PipelineSet.read(dir.appendingPathComponent("set.txt")), let groups = readGroups(dir.appendingPathComponent("groups.tsv")) else {
            print("\(dir.path): no set.txt or groups.tsv (fozsynth derive ... --set <dir>/set.txt)"); exit(1)
        }
        let diff = diffSets(installed: installed, current: current)
        print("installed \(installed.count), now \(current.count): \(diff.newGraphics.count) new graphics, \(diff.newCompute.count) new compute, " +
              "\(diff.goneGraphics.count) gone graphics, \(diff.goneCompute.count) gone compute")
        guard let placed = deltaPlaces(groups, members: Set(diff.newGraphics)) else { print("groups.tsv has no group ids (an older fozsynth)"); exit(1) }
        let passes = spreadSchedule(placed)
        let largest = (0..<4).map { c in placed.map { Int($0.place[c]) }.max() ?? 0 }
        print("delta places: largest m \(largest[0]), f \(largest[1]), b \(largest[2]), v \(largest[3]); \(passes.count) spread passes: " +
              passes.map { "\($0.name)(\($0.hashes.count))" }.joined(separator: " "))
        print("plan for this diff: \(decideAfterDiff(diff, newListCount: current.count, header: installed.header, newModules: 0, deadModules: 0, modules: 1, deltaEnabled: true).summary)")
        if arguments.count >= 3 {
            let out = URL(fileURLWithPath: arguments[2])
            try? fm.createDirectory(at: out, withIntermediateDirectories: true)
            func put(_ name: String, _ lines: [String]) { try? (lines.joined(separator: "\n") + (lines.isEmpty ? "" : "\n")).write(to: out.appendingPathComponent(name), atomically: true, encoding: .utf8) }
            put("new.txt", diff.newGraphics.map(hex16) + diff.newCompute.map { "c " + hex16($0) })
            put("gone.txt", diff.goneGraphics.map(hex16) + diff.goneCompute.map { "c " + hex16($0) })
            put("delta-groups.tsv", placed.map { r in ([hex16(r.hash)] + (0..<4).map { String(r.place[$0]) }).joined(separator: "\t") })
            for p in passes { put("pass-\(p.name).txt", p.hashes.map(hex16)) }
            put("schedule.txt", passes.map(\.name))
            print("written to \(out.path): new.txt, gone.txt, delta-groups.tsv, schedule.txt and \(passes.count) pass-<name>.txt (fozsynth whitelist turns each into a .foz)")
        }
        exit(0)
    case "--delta-run":
        // the replay helper first: for test V1 a copy with a test bundle identifier, so the game's cache is untouched
        guard arguments.count >= 5, fm.isExecutableFile(atPath: arguments[0]) else {
            print("usage: Dota2Launcher --delta-run <replay helper> <base blob> <derive folder> <installed-set.txt> <out blob>"); exit(2)
        }
        let replayerPath = arguments.removeFirst()
        let base = URL(fileURLWithPath: arguments[0]), dir = URL(fileURLWithPath: arguments[1]), out = URL(fileURLWithPath: arguments[3])
        guard realPath(out) != realPath(liveBlob) else { print("refusing to write the game's own cache file"); exit(2) }
        guard let installed = PipelineSet.read(URL(fileURLWithPath: arguments[2])), let current = PipelineSet.read(dir.appendingPathComponent("set.txt")),
              let groups = readGroups(dir.appendingPathComponent("groups.tsv")), fm.fileExists(atPath: dir.appendingPathComponent("invoker.foz").path) else {
            print("need <installed-set.txt> and, in the derive folder, set.txt, groups.tsv and invoker.foz (--spv)"); exit(1)
        }
        let diff = diffSets(installed: installed, current: current)
        let work = out.deletingLastPathComponent().appendingPathComponent(out.lastPathComponent + ".work")
        try? fm.createDirectory(at: work, withIntermediateDirectories: true)
        print("delta: \(diff.newGraphics.count) new graphics pipelines (\(diff.newCompute.count) new compute are not replayed by a delta)")
        var last = -1000
        let result = deltaBuild(replayer: URL(fileURLWithPath: replayerPath), base: base, database: dir.appendingPathComponent("invoker.foz"),
                                groups: groups, new: diff.newGraphics, output: out, work: work, steps: nil, progress: { step in
            switch step {
            case .preparing(let text): print(text)
            case .replaying(let compiled, let total, let note):
                if last < 0 || (compiled == 0 && last > 0) || compiled - last >= 20_000 { print(replayText(compiled: compiled, total: total, note: note)); last = compiled }
            case .step: break // the window's overall bar only
            }
        }, quarantine: { hashes, pairs in print("quarantine: \(pairs.count) shader pairs, \(hashes.count) pipelines: \(pairs)") })
        try? fm.removeItem(at: work)
        print(result.failure.map { "delta failed: \($0)" } ?? "delta done: \(result.replayed.count) pipelines replayed, \(result.passes) spread passes, \(fileSize(out)) bytes, \(elapsed())")
        exit(result.failure == nil ? 0 : 1)
    case "--tier-run":
        // the two steps of a tiered rebuild (tierBuild, then deltaBuild as the rest) against scratch copies: nothing is
        // installed, the app's data is not read; for measurements with a test replay helper (its own Metal cache)
        // the replay helper first: a copy with a test bundle identifier, so the game's cache is untouched
        guard arguments.count >= 3, fm.isExecutableFile(atPath: arguments[0]) else {
            print("usage: Dota2Launcher --tier-run <replay helper> <derive folder> <out folder> [--first-only]"); exit(2)
        }
        let replayerPath = arguments.removeFirst()
        let dir = URL(fileURLWithPath: arguments[0]), out = URL(fileURLWithPath: arguments[1])
        try? fm.createDirectory(at: out, withIntermediateDirectories: true)
        guard realPath(out) != realPath(liveCacheDir) else { print("refusing to write into the game's cache folder"); exit(2) }
        guard let set = PipelineSet.read(dir.appendingPathComponent("set.txt")), let groups = readGroups(dir.appendingPathComponent("groups.tsv")),
              fm.fileExists(atPath: dir.appendingPathComponent("invoker.foz").path) else {
            print("need set.txt, groups.tsv and invoker.foz in the derive folder"); exit(1)
        }
        guard let split = tierSplit(set: set, tier: TierList.read(dir.appendingPathComponent("tier.txt"))) else {
            print("no usable first tier in \(dir.path)/tier.txt (fozsynth derive --tier): the set would be built in one step"); exit(1)
        }
        let work = out.appendingPathComponent("work")
        try? fm.createDirectory(at: work, withIntermediateDirectories: true)
        var last = -1000
        let show: (RebuildProgress) -> Void = { step in
            switch step {
            case .preparing(let text): print(text)
            case .replaying(let compiled, let total, let note):
                if last < 0 || (compiled == 0 && last > 0) || compiled - last >= 100_000 { print(replayText(compiled: compiled, total: total, note: note)); last = compiled }
            case .step: break // the window's overall bar only
            }
        }
        let replayer = URL(fileURLWithPath: replayerPath), database = dir.appendingPathComponent("invoker.foz")
        let tierBlob = out.appendingPathComponent("tier.blob")
        print("first tier: \(split.first.graphics.count) graphics + \(split.first.compute.count) compute of \(set.count); rest \(split.rest.count)")
        let t1 = Date()
        let first = tierBuild(replayer: replayer, database: database, groups: groups, tier: split.first.graphics, output: tierBlob, work: work, steps: nil, progress: show)
        if let failure = first.failure { print("first tier failed: \(failure)"); exit(1) }
        print("first tier done: \(first.passes) spread passes, \(fileSize(tierBlob)) bytes, \(Int(Date().timeIntervalSince(t1))) s")
        if arguments.count >= 3 && arguments[2] == "--first-only" { try? fm.removeItem(at: work); exit(0) }
        let t2 = Date()
        let rest = deltaBuild(replayer: replayer, base: tierBlob, database: database, groups: groups, new: split.rest, output: out.appendingPathComponent("full.blob"),
                              work: work, steps: nil, progress: show, quarantine: { _, _ in }, stepName: "rest", searchFailures: false, label: "the rest")
        try? fm.removeItem(at: work)
        print(rest.failure.map { "rest failed: \($0)" } ?? "rest done: \(rest.replayed.count) pipelines, \(rest.passes) spread passes, " +
              "\(fileSize(out.appendingPathComponent("full.blob"))) bytes, \(Int(Date().timeIntervalSince(t2))) s; both steps \(elapsed())")
        exit(rest.failure == nil ? 0 : 1)
    default:
        exit(2)
    }
}
var signalSources: [DispatchSourceSignal] = []

// MARK: - Entry point

// Ctrl-C or SIGTERM (window or command line) stops the rebuild's helper processes too; they would outlive the app.
for sig in [SIGINT, SIGTERM] {
    signal(sig, SIG_IGN)
    let source = DispatchSource.makeSignalSource(signal: sig, queue: .global())
    source.setEventHandler {
        Work.stop(); Work.endFileSteps(timeout: 20)
        if !previewMode { log("interrupted (signal \(sig)): helpers stopped") } // the preview logs nothing
        exit(130)
    }
    source.resume()
    signalSources.append(source)
}
if let error = launchFlags.error { FileHandle.standardError.write("\(error)\n\(usage)\n".data(using: .utf8)!); exit(2) }
// flags with values: AppKit must not take a value for a document to open
if launchFlags.any { UserDefaults.standard.register(defaults: ["NSTreatUnknownArgumentsAsOpen": "NO"]) }
var arguments = launchFlags.rest
var quiet = false
while let first = arguments.first, first.hasPrefix("--") {
    arguments.removeFirst()
    switch first {
    case "--quiet": quiet = true
    case "--preview": // the window with no side effect (Launcher.startPreview); no window restoration either
        previewMode = true
        UserDefaults.standard.register(defaults: ["ApplePersistenceIgnoreState": true])
    case "--info", "--rebuild", "--prepare", "--derive", "--repair", "--merge-after-game", "--undo-merge", "--clean", "--update", "--fingerprint", "--plan", "--diff", "--delta-run", "--tier-run":
        commandLine(first)
    case "--system", "--system-json": // read-only Mac facts and one sample, optionally of a process (SystemInfo.swift)
        let facts = readSystemFacts()
        let sample = SystemSampler.sample(pid: arguments.first.flatMap { Int32($0) })
        print(first == "--system" ? systemReportText(facts, sample) : systemReportJSON(facts, sample)); exit(0)
    case "--help": print(usage); exit(0)
    default: FileHandle.standardError.write("unknown option \(first)\n\(usage)\n".data(using: .utf8)!); exit(2)
    }
}
// The hand-over before the interface exists. Steam started this copy as the game's launch option: the user pressed
// Play already (in Steam, or in an open window of the app, which asked Steam). With nothing due, or with that other
// copy open, this process becomes the game at once. It must do so before AppKit is touched: a process that has
// registered as an app keeps that registration across execv, and the game then sits in the Dock under this app's
// name and icon next to the open copy (seen 2026-12-02). Only Steam's own Play with work due and no copy open goes on
// to the window below, to run or skip that work.
if !arguments.isEmpty && !previewMode {
    let state = readState()
    let due = DueWorkInputs(putBack: state.levelPlan.isPutBack, restoreBlob: state.restoreBlob, rebuild: state.rebuildReason != nil,
                            updateDue: state.updateDue != nil, unavailable: state.unavailable != nil, heldBack: state.heldBack != nil)
    let workDue = dueWorkStartsNow(due, autoBuild: UserDefaults.standard.bool(forKey: autoBuildKey), requested: false)
    let otherCopyOpen = otherCopyOfAppRuns()
    if launchOptionStartsAtOnce(viaSteamOption: true, otherCopyOpen: otherCopyOpen, workDue: workDue) {
        log("---- launcher \(appVersion) start, \(arguments.count) command arguments")
        log("started by Steam's launch option (\(otherCopyOpen ? "the app is open" : "nothing is due")): becoming the game at once, no window")
        becomeGame(arguments)
    }
}
let app = NSApplication.shared
// Started by Steam as the game's launch option, or with --quiet, the app may hand over to the game without ever showing
// a window: it starts without a Dock icon (an icon made here would stay in the Dock for the whole game, because the
// process becomes the game's launcher), and gets one only when its window is needed (applicationDidFinishLaunching).
app.setActivationPolicy(arguments.isEmpty && !quiet ? .regular : .accessory)
let launcher = Launcher(command: arguments, quiet: quiet)
app.delegate = launcher
app.run()
