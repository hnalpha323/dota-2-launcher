// The collapsible sections of the launcher window, between the checkboxes and the Rebuild / Play
// buttons: "System Info", and "Advanced settings" when a feature adds rows to it (the release app adds "Build the full
// set", FullSet.swift).
// The window code does not know what is in them: each feature adds its rows from its own file.
//
// Adding rows (docs/MAINTAINING.md, "Adding a row to the window"):
//
//   final class MyFeature: WindowFeature {
//       override class func register() {
//           WindowRows.add(.advanced, group: "Monitor", column: .left, order: 10) { context in
//               [rowCheckbox("Something", tip: "...", width: context.width)]
//           }
//       }
//   }
//
// Every subclass of WindowFeature in the app is found when the window is built (no list to edit). A group is a bold title
// (none when "") with its rows stacked under it, in the left or right column of its section or across the
// whole width; `order` sorts the groups of one column. A section is shown only when it has a group.
// Whether a section is open is saved (UserDefaults, `openKey`) except in the inert preview (`--preview`, main.swift).
import Cocoa

enum WindowSection: Int, CaseIterable {
    case systemInfo, advanced

    var title: String { ["System Info", "Advanced settings"][rawValue] }
    /// Earlier builds saved the second section under "safeOptionsOpen"; that key is no longer read.
    var openKey: String { ["systemInfoOpen", "advancedSettingsOpen"][rawValue] }
}

enum RowColumn { case left, right, full }

/// What a group's builder gets: the width its rows should have and the launcher (for its text line and countdown).
struct RowContext {
    let width: CGFloat
    let launcher: Launcher
}

struct RowGroup {
    let section: WindowSection
    let title: String
    let column: RowColumn
    let order: Int
    let build: (RowContext) -> [NSView]
}

/// Posted by the window after it redrew its state (Launcher.refresh): a row whose look follows that state (enabled,
/// a status line) observes it.
extension Notification.Name { static let launcherRefreshed = Notification.Name("Dota2LauncherRefreshed") }

/// Subclass and override `register()` to add rows to the window (see the top of this file).
class WindowFeature: NSObject {
    class func register() {}
}

enum WindowRows {
    private(set) static var groups: [RowGroup] = []
    /// The window's width.
    static let width: CGFloat = 640 // 560 until 2026-12-02 (item 12: a switch, its label and a button on one line)

    /// Adds a group of rows. `build` runs once, when the window is built; each view it returns is one row
    /// (its frame height is the row's height, its width should be `context.width`).
    static func add(_ section: WindowSection, group title: String, column: RowColumn = .left,
                    order: Int = 0, build: @escaping (RowContext) -> [NSView]) {
        groups.append(RowGroup(section: section, title: title, column: column, order: order, build: build))
    }

    /// Calls `register()` once on every WindowFeature subclass in the app's own binary (Objective-C runtime:
    /// the class names of this image only, so no system class is touched).
    static func registerFeatures() {
        guard groups.isEmpty, let image = class_getImageName(WindowFeature.self) else { return }
        var count: UInt32 = 0
        guard let names = objc_copyClassNamesForImage(image, &count) else { return }
        defer { free(names) }
        // Sorted by name so the order of registration does not change between runs.
        let features = (0..<Int(count)).map { String(cString: names[$0]) }.sorted().compactMap { name -> WindowFeature.Type? in
            guard let cls = NSClassFromString(name), class_getSuperclass(cls) == WindowFeature.self else { return nil }
            return cls as? WindowFeature.Type
        }
        for feature in features { feature.register() }
    }

    static func visible(in section: WindowSection) -> [RowGroup] {
        groups.filter { $0.section == section }
            .sorted { $0.order == $1.order ? $0.title < $1.title : $0.order < $1.order }
    }

}

// MARK: - The panel

/// The sections, laid out top-down. Its height follows the open sections; `onResize` tells the window.
final class SectionsPanel: FlippedView {
    /// A section: a disclosure row (triangle, bold title) and the body under it while open.
    final class Fold {
        let disclosure = NSButton(title: "", target: nil, action: nil)
        let title: NSButton
        let body = FlippedView()
        let openKey: String
        var groupsHeight: CGFloat = 0
        var open = false
        init(title: String, openKey: String) {
            self.title = NSButton(title: title, target: nil, action: nil)
            self.openKey = openKey
        }
    }

    static let left: CGFloat = 20, gutter: CGFloat = 24
    let launcher: Launcher
    let remember: Bool // save open / closed (not in the inert preview)
    private(set) var sections: [Fold] = []
    var onResize: () -> Void = {}

    var column: CGFloat { (frame.width - 2 * SectionsPanel.left - SectionsPanel.gutter) / 2 }
    var full: CGFloat { frame.width - 2 * SectionsPanel.left }

    init(width: CGFloat, launcher: Launcher, remember: Bool, forceOpen: Bool? = nil) {
        self.launcher = launcher
        self.remember = remember
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 0))
        for id in WindowSection.allCases {
            let groups = WindowRows.visible(in: id)
            guard !groups.isEmpty else { continue }
            let fold = Fold(title: id.title, openKey: id.openKey)
            fold.title.isBordered = false
            fold.title.font = .boldSystemFont(ofSize: 13)
            fold.title.alignment = .left
            fold.disclosure.bezelStyle = .disclosure
            fold.disclosure.setButtonType(.pushOnPushOff)
            for control in [fold.disclosure, fold.title] { control.target = self; control.action = #selector(toggle(_:)) }
            for view in [fold.disclosure, fold.title, fold.body] as [NSView] { addSubview(view) }
            fold.title.sizeToFit()
            fold.groupsHeight = build(fold, groups)
            fold.open = forceOpen ?? UserDefaults.standard.bool(forKey: fold.openKey) // closed by default
            sections.append(fold)
        }
        arrange()
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Fills the fold's body with its groups; returns their height.
    private func build(_ fold: Fold, _ groups: [RowGroup]) -> CGFloat {
        let left = SectionsPanel.left, full = self.full
        let column = (full - SectionsPanel.gutter) / 2, right = left + column + SectionsPanel.gutter
        let top: CGFloat = 4
        var leftY = top, rightY = top
        func place(_ group: RowGroup, x: CGFloat, width: CGFloat, y: inout CGFloat) {
            if y > top { y += 8 } // between groups
            if !group.title.isEmpty {
                let title = NSTextField(labelWithString: group.title)
                title.font = .boldSystemFont(ofSize: 13)
                title.sizeToFit()
                title.frame.origin = NSPoint(x: x, y: y)
                fold.body.addSubview(title)
                y += 24
            }
            let context = RowContext(width: width, launcher: launcher)
            for row in group.build(context) {
                row.frame.origin = NSPoint(x: x, y: y)
                fold.body.addSubview(row)
                y += row.frame.height
            }
        }
        for group in groups where group.column == .left { place(group, x: left, width: column, y: &leftY) }
        for group in groups where group.column == .right { place(group, x: right, width: column, y: &rightY) }
        var y = max(leftY, rightY)
        for group in groups where group.column == .full { place(group, x: left, width: full, y: &y) }
        return groups.isEmpty ? top : y + 4
    }

    /// Positions the rows and sets the panel's height: one 28-point row per section with its body under it when open.
    /// The line above the sections is the window's (main.swift, layoutWindow: scrollTopLine), outside the scroll area:
    /// until 2026-12-02 it was this panel's first point row, the scroll area's clipped edge, and it blinked there.
    private func arrange() {
        var y: CGFloat = 8
        let left = SectionsPanel.left
        for fold in sections {
            fold.disclosure.state = fold.open ? .on : .off
            fold.disclosure.frame = NSRect(x: left - 2, y: y, width: 20, height: 20)
            fold.title.frame = NSRect(x: left + 20, y: y + 1, width: fold.title.frame.width, height: 18)
            y += 28
            fold.body.isHidden = !fold.open
            fold.body.frame = NSRect(x: 0, y: y, width: frame.width, height: fold.groupsHeight)
            if fold.open { y += fold.groupsHeight }
        }
        setFrameSize(NSSize(width: frame.width, height: y + 2))
    }

    @objc private func toggle(_ sender: NSButton) {
        guard let fold = sections.first(where: { $0.disclosure === sender || $0.title === sender }) else { return }
        fold.open = !fold.open
        if remember { UserDefaults.standard.set(fold.open, forKey: fold.openKey) }
        arrange()
        onResize()
    }
}

// MARK: - Building blocks for rows

/// A status dot's colour (the window's status rows and the experimental rows' status lines): true green, false orange,
/// nil grey.
func statusColor(_ ok: Bool?) -> NSColor { ok == nil ? .tertiaryLabelColor : (ok! ? .systemGreen : .systemOrange) }

class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

/// A checkbox row (24 points). The checkbox is `row.control`.
func rowCheckbox(_ title: String, tip: String? = nil, width: CGFloat) -> ControlRow<NSButton> {
    let box = NSButton(checkboxWithTitle: title, target: nil, action: nil)
    box.frame = NSRect(x: 0, y: 0, width: width, height: 20)
    box.toolTip = tip
    return ControlRow(box, height: 24, width: width)
}

/// A switch row (26 points): the switch, then its label (clicking the label flips it too). The switch is `row.control`;
/// `row.onChange` runs after each flip. The experimental options use it since 2026-12-02 (until then checkboxes).
final class SwitchRow: FlippedView {
    let control = NSSwitch()
    let label: NSTextField
    var onChange: (NSSwitch) -> Void = { _ in }
    init(_ title: String, tip: String?, width: CGFloat) {
        label = NSTextField(labelWithString: title)
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 26))
        control.controlSize = .small
        control.sizeToFit()
        control.frame.origin = NSPoint(x: 2, y: (24 - control.frame.height) / 2)
        control.target = self
        control.action = #selector(flipped(_:))
        control.toolTip = tip
        label.toolTip = tip
        label.sizeToFit()
        label.frame.origin = NSPoint(x: control.frame.maxX + 8, y: (24 - label.frame.height) / 2)
        label.frame.size.width = min(label.frame.width, width - label.frame.minX - 30)
        for v in [control, label] as [NSView] { addSubview(v) }
        control.setAccessibilityLabel(title)
    }
    required init?(coder: NSCoder) { fatalError() }
    var isOn: Bool {
        get { control.state == .on }
        set { control.state = newValue ? .on : .off }
    }
    var isEnabled: Bool {
        get { control.isEnabled }
        set { control.isEnabled = newValue; label.textColor = newValue ? .labelColor : .disabledControlTextColor }
    }
    @objc private func flipped(_ sender: NSSwitch) { onChange(sender) }
    override func mouseDown(with event: NSEvent) { // a click on the label flips the switch, as a checkbox's title does
        guard control.isEnabled, label.frame.contains(convert(event.locationInWindow, from: nil)) else { return super.mouseDown(with: event) }
        control.state = control.state == .on ? .off : .on
        onChange(control)
    }
}

func rowSwitch(_ title: String, tip: String? = nil, width: CGFloat) -> SwitchRow { SwitchRow(title, tip: tip, width: width) }

/// A push button at the right end of a switch's line (since 2026-12-02: the experimental rows' actions sit next to their
/// switch, item 12); the label is shortened so it never runs under the button. Returns the button.
@discardableResult
func rowAddTrailingButton(to row: SwitchRow, title: String, minWidth: CGFloat = 0, action: @escaping (NSButton) -> Void) -> NSButton {
    let button = NSButton(title: title, target: nil, action: nil)
    button.bezelStyle = .rounded
    button.sizeToFit()
    let width = max(button.frame.width + 8, minWidth)
    // the bezel ends where the Shaders buttons' does (rowButtons)
    alignButton(button, x: row.frame.width - (textColumnLeft - SectionsPanel.left) - width, y: -4, width: width)
    button.onAction(action)
    row.addSubview(button)
    row.label.frame.size.width = min(row.label.frame.width, button.frame.minX - row.label.frame.minX - 34) // room for a "?"
    return button
}

/// The "?" help button after a switch's label (as rowAddHelpButton for a checkbox).
func rowAddHelpButton(to row: SwitchRow, tip: String, action: @escaping (NSButton) -> Void) {
    let help = NSButton(title: "", target: nil, action: nil)
    help.bezelStyle = .helpButton
    help.controlSize = .small
    help.sizeToFit()
    help.frame.origin = NSPoint(x: row.label.frame.maxX + 6, y: row.label.frame.midY - help.frame.height / 2)
    help.toolTip = tip
    help.setAccessibilityLabel(tip)
    help.onAction(action)
    row.addSubview(help)
}

/// A status line with a dot before it (`lines` lines of small text), as the window's status rows: `setStatus` sets the
/// text and the dot's colour (statusColor: green, orange, grey).
final class StatusNoteRow: FlippedView {
    let dot = NSTextField(labelWithString: "\u{25CF}")
    let text: NSTextField
    init(lines: Int, width: CGFloat) {
        text = NSTextField(wrappingLabelWithString: "")
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: CGFloat(16 * lines + 2)))
        dot.font = .systemFont(ofSize: 11)
        dot.frame = NSRect(x: 0, y: 0, width: 14, height: 16)
        text.font = .systemFont(ofSize: 11)
        text.textColor = .secondaryLabelColor
        text.maximumNumberOfLines = lines
        text.lineBreakMode = .byWordWrapping
        text.frame = NSRect(x: 16, y: 0, width: width - 16, height: CGFloat(16 * lines))
        for v in [dot, text] { addSubview(v) }
    }
    required init?(coder: NSCoder) { fatalError() }
    func setStatus(_ value: String, ok: Bool?) {
        text.stringValue = value
        text.toolTip = value
        dot.textColor = statusColor(ok)
    }
}

/// A round "?" button right after a checkbox's title (the standard help button), for steps that would otherwise need a
/// push button of their own. The checkbox is shrunk to its title so the button sits next to it.
func rowAddHelpButton(to row: ControlRow<NSButton>, tip: String, action: @escaping (NSButton) -> Void) {
    let box = row.control
    let fitted = box.fittingSize.width
    box.frame.size.width = min(fitted, row.frame.width - 30)
    let help = NSButton(title: "", target: nil, action: nil)
    help.bezelStyle = .helpButton
    help.controlSize = .small
    help.sizeToFit()
    help.frame.origin = NSPoint(x: box.frame.maxX + 6, y: box.frame.midY - help.frame.height / 2)
    help.toolTip = tip
    help.setAccessibilityLabel(tip)
    help.onAction(action)
    row.addSubview(help)
}

/// A label and a popup (28 points). The popup is `row.control`; `items` may be empty when a binder fills it.
func rowPopup(_ title: String, _ items: [String] = [], selected: Int = 0, tip: String? = nil, width: CGFloat) -> ControlRow<NSPopUpButton> {
    let popup = NSPopUpButton(frame: NSRect(x: 118, y: -1, width: width - 114, height: 25), pullsDown: false)
    popup.addItems(withTitles: items)
    if !items.isEmpty { popup.selectItem(at: selected) }
    popup.toolTip = tip
    let row = ControlRow(popup, height: 28, width: width)
    let label = NSTextField(labelWithString: title)
    label.frame = NSRect(x: 0, y: 3, width: 120, height: 18)
    label.lineBreakMode = .byTruncatingTail
    label.toolTip = tip
    row.addSubview(label)
    return row
}

/// One line of small text (16 points per line).
func rowNote(_ text: String, color: NSColor = .secondaryLabelColor, lines: Int = 1, width: CGFloat) -> ControlRow<NSTextField> {
    let field = NSTextField(wrappingLabelWithString: text)
    field.font = .systemFont(ofSize: 11)
    field.textColor = color
    field.maximumNumberOfLines = lines
    field.lineBreakMode = lines == 1 ? .byTruncatingTail : .byWordWrapping
    field.frame = NSRect(x: 0, y: 0, width: width, height: CGFloat(16 * lines))
    return ControlRow(field, height: CGFloat(16 * lines + 2), width: width)
}

/// Where the window's text starts: its labels sit at x 20 and draw their text 2 points in.
let textColumnLeft: CGFloat = 22

/// Places a push button so that its bezel starts at `x` and is `width` wide: how far the bezel sits inside the frame
/// differs between macOS versions (the button's alignment insets; 0 on macOS 27, measured).
func alignButton(_ button: NSButton, x: CGFloat, y: CGFloat, width: CGFloat) {
    let inset = button.alignmentRectInsets
    button.frame = NSRect(x: x - inset.left, y: y, width: width + inset.left + inset.right, height: 32)
}

/// Push buttons side by side (34 points); each runs its closure.
func rowButtons(_ buttons: [(String, (NSButton) -> Void)], width: CGFloat) -> FlippedView {
    let row = FlippedView(frame: NSRect(x: 0, y: 0, width: width, height: 34))
    let count = CGFloat(max(buttons.count, 1)), gap: CGFloat = 8
    let inText: CGFloat = textColumnLeft - SectionsPanel.left // a row starts at the labels' x
    let each = (width - 2 * inText - gap * (count - 1)) / count
    for (index, (title, action)) in buttons.enumerated() {
        let button = NSButton(title: title, target: nil, action: nil)
        alignButton(button, x: inText + CGFloat(index) * (each + gap), y: -2, width: each)
        button.onAction(action)
        row.addSubview(button)
    }
    return row
}

/// One push button flush left with a note above it (the bezel's left edge where the note's text starts), `width` wide.
/// Returns the row and its button.
func rowFlushLeftButton(_ title: String, width: CGFloat, action: @escaping (NSButton) -> Void) -> (row: FlippedView, button: NSButton?) {
    let row = rowButtons([(title, action)], width: width)
    let button = row.subviews.compactMap { $0 as? NSButton }.first
    if let button = button { alignButton(button, x: textColumnLeft - SectionsPanel.left, y: -2, width: width) }
    return (row, button)
}

/// Shows `window` in front: the app unhidden, the window out of the Dock if it was minimised, key and front.
func bringToFront(_ window: NSWindow) {
    if NSApp.isHidden { NSApp.unhide(nil) }
    if window.isMiniaturized { window.deminiaturize(nil) }
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
}

/// An instruction as a sheet on the window: the one pattern for every instruction the window gives (the texts and
/// the conditions that decide whether one is needed are in Help.swift; call this only when the condition returned
/// one). OK closes it (the default button); a link button, when the text has one, opens that page.
/// A line of text to take along (the launch option): shown whole, selectable, with a Copy button that puts it on the
/// clipboard and says so, without closing the sheet.
func copyLine(_ text: String, width: CGFloat = 420) -> NSView {
    let button = NSButton(title: "Copy", target: nil, action: nil)
    button.bezelStyle = .rounded
    button.sizeToFit()
    let buttonWidth = max(button.frame.width, 74)
    let field = NSTextField(wrappingLabelWithString: text)
    field.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
    field.isSelectable = true
    field.lineBreakMode = .byCharWrapping
    field.preferredMaxLayoutWidth = width - buttonWidth - 10
    let textHeight = max(field.sizeThatFits(NSSize(width: width - buttonWidth - 10, height: 1000)).height, 16)
    let height = max(textHeight, button.frame.height)
    let view = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))
    field.frame = NSRect(x: 0, y: (height - textHeight) / 2, width: width - buttonWidth - 10, height: textHeight)
    button.frame = NSRect(x: width - buttonWidth, y: (height - button.frame.height) / 2, width: buttonWidth, height: button.frame.height)
    button.onAction { button in
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        button.title = "Copied"
    }
    view.addSubview(field)
    view.addSubview(button)
    return view
}

/// With `help.laterTitle` the sheet has two answers: `done` runs after the first button (e.g. "Done, it's set"), the
/// second only closes it.
func showHelp(_ help: HelpText, on window: NSWindow?, done: (() -> Void)? = nil) {
    let alert = NSAlert()
    alert.alertStyle = .informational
    alert.messageText = help.title
    alert.informativeText = help.body
    alert.addButton(withTitle: help.okTitle)
    if let later = help.laterTitle { alert.addButton(withTitle: later) }
    else if let title = help.linkTitle, help.linkURL != nil { alert.addButton(withTitle: title) }
    if let text = help.copyText { alert.accessoryView = copyLine(text) }
    let answered: (NSApplication.ModalResponse) -> Void = { response in
        if help.laterTitle != nil { if response == .alertFirstButtonReturn { done?() }; return }
        guard response == .alertSecondButtonReturn, let link = help.linkURL, let url = URL(string: link) else { return }
        NSWorkspace.shared.open(url)
    }
    // a sheet needs a visible window: one closed by the user (it only hides, main.swift), minimised or of a hidden app is
    // shown first
    if let window = window, !window.isVisible || window.isMiniaturized || NSApp.isHidden { bringToFront(window) }
    if let window = window, window.attachedSheet == nil { alert.beginSheetModal(for: window, completionHandler: answered) }
    else { answered(alert.runModal()) }
}

/// A confirmation of a row's as a sheet on the window (the text and its condition in Help.swift, `ConfirmText`): the
/// cancel button first (the default, Return), the destructive one second; `confirmed` runs only after the second. A
/// closed, minimised or hidden window is shown first; an instruction sheet that is up is closed (this question comes
/// first). The start-over sheet of Quit and Skip has its own presenter (Launcher.confirmStartOver).
func showConfirm(_ text: ConfirmText, on window: NSWindow?, confirmed: @escaping () -> Void) {
    let alert = NSAlert()
    alert.alertStyle = .warning
    alert.messageText = text.title
    alert.informativeText = text.body
    alert.addButton(withTitle: text.cancel)
    alert.addButton(withTitle: text.confirm).hasDestructiveAction = true
    guard let window = window else { if alert.runModal() == .alertSecondButtonReturn { confirmed() }; return }
    if !window.isVisible || window.isMiniaturized || NSApp.isHidden { bringToFront(window) }
    if let sheet = window.attachedSheet { window.endSheet(sheet) }
    alert.beginSheetModal(for: window) { response in if response == .alertSecondButtonReturn { confirmed() } }
}

/// A confirmation with a third answer (`text.alternative`, e.g. Remove the shader caches with the game's own file kept):
/// the cancel button first (the default), the alternative second, the destructive `confirm` third. `chosen` gets 1 for
/// `confirm` and 2 for the alternative; nothing for cancel. Without an alternative it is showConfirm.
func showChoice(_ text: ConfirmText, on window: NSWindow?, chosen: @escaping (Int) -> Void) {
    guard let alternative = text.alternative else { showConfirm(text, on: window) { chosen(1) }; return }
    let alert = NSAlert()
    alert.alertStyle = .warning
    alert.messageText = text.title
    alert.informativeText = text.body
    alert.addButton(withTitle: text.cancel)
    alert.addButton(withTitle: alternative)
    alert.addButton(withTitle: text.confirm).hasDestructiveAction = true
    let answered: (NSApplication.ModalResponse) -> Void = { response in
        if response == .alertThirdButtonReturn { chosen(1) } else if response == .alertSecondButtonReturn { chosen(2) }
    }
    guard let window = window else { answered(alert.runModal()); return }
    if !window.isVisible || window.isMiniaturized || NSApp.isHidden { bringToFront(window) }
    if let sheet = window.attachedSheet { window.endSheet(sheet) }
    alert.beginSheetModal(for: window, completionHandler: answered)
}

/// Two short status lines side by side under a row of two buttons (each under its button), `lines` lines each.
func rowTwoNotes(lines: Int, width: CGFloat) -> (row: FlippedView, left: NSTextField, right: NSTextField) {
    let gap: CGFloat = 8, inText = textColumnLeft - SectionsPanel.left
    let half = (width - 2 * inText - gap) / 2
    let row = FlippedView(frame: NSRect(x: 0, y: 0, width: width, height: CGFloat(16 * lines + 2)))
    func field(_ x: CGFloat) -> NSTextField {
        let f = NSTextField(wrappingLabelWithString: "")
        f.font = .systemFont(ofSize: 11)
        f.textColor = .secondaryLabelColor
        f.maximumNumberOfLines = lines
        f.lineBreakMode = .byWordWrapping
        f.frame = NSRect(x: x, y: 0, width: half + inText, height: CGFloat(16 * lines))
        row.addSubview(f)
        return f
    }
    return (row, field(0), field(inText + half + gap - inText))
}

/// A row holding one main control (`control`), for builders that wire it after creating the row.
final class ControlRow<Control: NSView>: FlippedView {
    let control: Control
    init(_ control: Control, height: CGFloat, width: CGFloat) {
        self.control = control
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: height))
        addSubview(control)
    }
    required init?(coder: NSCoder) { fatalError() }
}

private final class ClosureTarget: NSObject {
    let action: (NSButton) -> Void
    init(_ action: @escaping (NSButton) -> Void) { self.action = action }
    @objc func run(_ sender: NSButton) { action(sender) }
}
private var closureTargetKey = 0

extension NSButton {
    /// Runs `action` on click; the closure is kept as long as the button.
    func onAction(_ action: @escaping (NSButton) -> Void) {
        let target = ClosureTarget(action)
        objc_setAssociatedObject(self, &closureTargetKey, target, .OBJC_ASSOCIATION_RETAIN)
        self.target = target
        self.action = #selector(ClosureTarget.run(_:))
    }
}
