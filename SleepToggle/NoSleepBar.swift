import Cocoa

private enum SleepDisableState: Equatable {
    case sleepAllowed
    case sleepDisabled
    case unknown(String)

    var menuBarTitle: String {
        switch self {
        case .sleepAllowed:
            return "No Sleep: Off"
        case .sleepDisabled:
            return "No Sleep: On"
        case .unknown:
            return "No Sleep: ?"
        }
    }

    var description: String {
        switch self {
        case .sleepAllowed:
            return "Current state: sleep allowed"
        case .sleepDisabled:
            return "Current state: sleep disabled"
        case .unknown(let message):
            return "Current state: unknown (\(message))"
        }
    }

    var toggleTitle: String {
        switch self {
        case .sleepAllowed:
            return "Disable Sleep"
        case .sleepDisabled:
            return "Allow Sleep"
        case .unknown:
            return "Refresh State"
        }
    }

    var toggleValue: String? {
        switch self {
        case .sleepAllowed:
            return "1"
        case .sleepDisabled:
            return "0"
        case .unknown:
            return nil
        }
    }
}

private enum MenuBarIcon {
    static let statusItemLength: CGFloat = 28.0
    private static let iconSize = NSSize(width: 24, height: 18)

    static func image(for state: SleepDisableState, isChanging: Bool) -> NSImage {
        if isChanging {
            return changingImage()
        }

        switch state {
        case .sleepAllowed:
            return zzzImage()
        case .sleepDisabled:
            return gemImage()
        case .unknown:
            return unknownImage()
        }
    }

    private static func templateImage(draw: @escaping (NSRect) -> Bool) -> NSImage {
        let image = NSImage(size: iconSize, flipped: false, drawingHandler: draw)
        image.isTemplate = true
        return image
    }

    private static func zzzImage() -> NSImage {
        templateImage { _ in
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.alignment = .center

            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 10.6, weight: .semibold),
                .foregroundColor: NSColor.black,
                .paragraphStyle: paragraphStyle
            ]

            let text = "Zzz" as NSString
            text.draw(in: NSRect(x: 0.0, y: 3.0, width: iconSize.width, height: 12.0), withAttributes: attributes)

            return true
        }
    }

    private static func gemImage() -> NSImage {
        templateImage { _ in
            NSColor.black.setStroke()

            let outline = NSBezierPath()
            outline.move(to: NSPoint(x: 7.0, y: 12.2))
            outline.line(to: NSPoint(x: 9.7, y: 15.0))
            outline.line(to: NSPoint(x: 14.3, y: 15.0))
            outline.line(to: NSPoint(x: 17.0, y: 12.2))
            outline.line(to: NSPoint(x: 12.0, y: 3.0))
            outline.close()
            outline.lineWidth = 1.45
            outline.lineJoinStyle = .round
            outline.stroke()

            let topFacet = NSBezierPath()
            topFacet.move(to: NSPoint(x: 7.0, y: 12.2))
            topFacet.line(to: NSPoint(x: 17.0, y: 12.2))
            topFacet.move(to: NSPoint(x: 9.7, y: 15.0))
            topFacet.line(to: NSPoint(x: 12.0, y: 3.0))
            topFacet.move(to: NSPoint(x: 14.3, y: 15.0))
            topFacet.line(to: NSPoint(x: 12.0, y: 3.0))
            topFacet.lineWidth = 1.1
            topFacet.lineCapStyle = .round
            topFacet.stroke()

            return true
        }
    }

    private static func changingImage() -> NSImage {
        templateImage { _ in
            NSColor.black.setFill()

            for x in [5.0, 9.0, 13.0] {
                NSBezierPath(ovalIn: NSRect(x: x - 1.2, y: 8.0, width: 2.4, height: 2.4)).fill()
            }

            return true
        }
    }

    private static func unknownImage() -> NSImage {
        templateImage { _ in
            NSColor.black.setStroke()
            NSColor.black.setFill()

            let circle = NSBezierPath(ovalIn: NSRect(x: 3.6, y: 3.6, width: 10.8, height: 10.8))
            circle.lineWidth = 1.7
            circle.stroke()

            let dot = NSBezierPath(ovalIn: NSRect(x: 8.0, y: 4.7, width: 2.0, height: 2.0))
            dot.fill()

            let mark = NSBezierPath()
            mark.move(to: NSPoint(x: 7.1, y: 11.0))
            mark.curve(
                to: NSPoint(x: 9.0, y: 8.5),
                controlPoint1: NSPoint(x: 7.2, y: 12.4),
                controlPoint2: NSPoint(x: 10.8, y: 12.0)
            )
            mark.lineWidth = 1.6
            mark.lineCapStyle = .round
            mark.stroke()

            return true
        }
    }
}

private struct CommandResult {
    let status: Int32
    let output: String
    let error: String

    var combinedText: String {
        let parts = [output, error].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        return parts.filter { !$0.isEmpty }.joined(separator: "\n")
    }
}

private final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: MenuBarIcon.statusItemLength)
    private let menu = NSMenu()
    private let stateItem = NSMenuItem(title: "Current state: checking...", action: nil, keyEquivalent: "")
    private let toggleItem = NSMenuItem(title: "Toggle", action: #selector(toggleSleepSetting), keyEquivalent: "")
    private var timer: Timer?
    private var currentState: SleepDisableState = .unknown("not checked yet")
    private var isChangingState = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureMenu()
        refreshState()

        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.refreshState()
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(refreshState),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    func menuWillOpen(_ menu: NSMenu) {
        refreshState()
    }

    private func configureMenu() {
        menu.delegate = self

        if let button = statusItem.button {
            button.title = ""
            button.image = MenuBarIcon.image(for: currentState, isChanging: false)
            button.imagePosition = .imageOnly
            button.imageScaling = .scaleProportionallyDown
            button.toolTip = "NoSleepBar"
            button.setAccessibilityLabel(currentState.menuBarTitle)
        }

        stateItem.isEnabled = false

        toggleItem.target = self
        let refreshItem = NSMenuItem(title: "Refresh", action: #selector(refreshState), keyEquivalent: "r")
        refreshItem.target = self

        let quitItem = NSMenuItem(title: "Quit NoSleepBar", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self

        menu.addItem(stateItem)
        menu.addItem(.separator())
        menu.addItem(toggleItem)
        menu.addItem(refreshItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func refreshState() {
        apply(state: Self.readSleepDisableState())
    }

    @objc private func toggleSleepSetting() {
        guard let value = currentState.toggleValue else {
            refreshState()
            return
        }

        isChangingState = true
        toggleItem.title = "Changing..."
        toggleItem.isEnabled = false
        updateStatusButton(for: currentState)

        let script = "do shell script \"/usr/bin/pmset -a disablesleep \(value)\" with administrator privileges"

        DispatchQueue.global(qos: .userInitiated).async {
            let result = Self.changeSleepDisableState(to: value, fallbackAdminScript: script)

            DispatchQueue.main.async {
                self.isChangingState = false
                self.refreshState()

                if result.status != 0 {
                    let message = result.combinedText.isEmpty ? "The admin command was cancelled or failed." : result.combinedText
                    self.showError("Could not update sleep setting", detail: message)
                }
            }
        }
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    private func apply(state: SleepDisableState) {
        currentState = state
        updateStatusButton(for: state)
        stateItem.title = state.description
        toggleItem.title = isChangingState ? "Changing..." : state.toggleTitle
        toggleItem.isEnabled = !isChangingState
    }

    private func updateStatusButton(for state: SleepDisableState) {
        guard let button = statusItem.button else {
            return
        }

        button.title = ""
        button.image = MenuBarIcon.image(for: state, isChanging: isChangingState)
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleProportionallyDown
        button.toolTip = state.description
        button.setAccessibilityLabel(state.menuBarTitle)
    }

    private func showError(_ title: String, detail: String) {
        NSApplication.shared.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    private static func readSleepDisableState() -> SleepDisableState {
        let result = runProcess("/usr/bin/pmset", arguments: ["-g"])

        guard result.status == 0 else {
            let message = result.combinedText.isEmpty ? "pmset exited with status \(result.status)" : result.combinedText
            return .unknown(message)
        }

        return parseSleepDisableState(from: result.output)
    }

    private static func changeSleepDisableState(to value: String, fallbackAdminScript: String) -> CommandResult {
        let sudoResult = runProcess("/usr/bin/sudo", arguments: ["-n", "/usr/bin/pmset", "-a", "disablesleep", value])

        if sudoResult.status == 0 {
            return sudoResult
        }

        return runProcess("/usr/bin/osascript", arguments: ["-e", fallbackAdminScript])
    }

    private static func parseSleepDisableState(from output: String) -> SleepDisableState {
        for line in output.split(separator: "\n") {
            let normalizedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            let hasSleepDisabledKey = normalizedLine.range(of: "SleepDisabled", options: .caseInsensitive) != nil
            let hasDisableSleepKey = normalizedLine.range(of: "disablesleep", options: .caseInsensitive) != nil

            guard hasSleepDisabledKey || hasDisableSleepKey else {
                continue
            }

            let fields = normalizedLine.split { character in
                character == " " || character == "\t"
            }

            guard let value = fields.last else {
                continue
            }

            if value == "1" {
                return .sleepDisabled
            }

            if value == "0" {
                return .sleepAllowed
            }
        }

        let trimmedOutput = output.trimmingCharacters(in: .whitespacesAndNewlines)
        let message = trimmedOutput.isEmpty ? "pmset returned no output" : "SleepDisabled was not present in pmset output"
        return .unknown(message)
    }

    private static func runProcess(_ executable: String, arguments: [String]) -> CommandResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        do {
            try process.run()
        } catch {
            return CommandResult(status: -1, output: "", error: error.localizedDescription)
        }

        process.waitUntilExit()

        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: outputData, encoding: .utf8) ?? ""
        let error = String(data: errorData, encoding: .utf8) ?? ""

        return CommandResult(status: process.terminationStatus, output: output, error: error)
    }
}

@main
private enum NoSleepBarApp {
    private static var appDelegate: AppDelegate?

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        appDelegate = delegate

        app.setActivationPolicy(.accessory)
        app.delegate = delegate
        app.run()
    }
}
