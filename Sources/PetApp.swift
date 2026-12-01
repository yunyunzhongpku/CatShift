import AppKit
import CoreGraphics

/// Receives a generic animation pulse on the main run loop. The event payload
/// never reaches the animation or leaves this callback.
private final class KeyboardPulseMonitor {
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var lastPulse: TimeInterval = -.infinity
    private let pulse: () -> Void

    var isRunning: Bool { tap != nil }

    init(pulse: @escaping () -> Void) {
        self.pulse = pulse
    }

    func start() -> Bool {
        if isRunning { return true }
        let mask = CGEventMask(1) << CGEventType.keyDown.rawValue
        let callback: CGEventTapCallBack = { _, type, event, context in
            if let context {
                let monitor = Unmanaged<KeyboardPulseMonitor>.fromOpaque(context).takeUnretainedValue()
                monitor.handle(type)
            }
            return Unmanaged.passUnretained(event)
        }

        guard let eventTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .tailAppendEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }

        guard let runLoopSource = CFMachPortCreateRunLoopSource(nil, eventTap, 0) else {
            CFMachPortInvalidate(eventTap)
            return false
        }

        tap = eventTap
        source = runLoopSource
        lastPulse = -.infinity
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: eventTap, enable: true)
        return true
    }

    func stop() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap {
            CFMachPortInvalidate(tap)
        }
        source = nil
        tap = nil
    }

    private func handle(_ type: CGEventType) {
        switch type {
        case .keyDown:
            let now = ProcessInfo.processInfo.systemUptime
            guard now - lastPulse >= 0.065 else { return }
            lastPulse = now
            pulse()
        case .tapDisabledByTimeout:
            if let tap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
        case .tapDisabledByUserInput:
            // Defer invalidation until the system callback has returned.
            DispatchQueue.main.async { [weak self] in self?.stop() }
        default:
            break
        }
    }
}

@MainActor
private final class CatShiftDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let handoverStylePreference = "handoverStyle"
    private static let typingPreference = "followGlobalTyping"
    private static let handoverStyleTag = 4
    private let panelSize = NSSize(width: stageSize.width * 0.8, height: stageSize.height * 0.8)
    private let stage: PetStageView
    private let panel: NSPanel
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private lazy var trayMenu = makeMenu()
    private lazy var contextMenu = makeMenu()
    private lazy var keyboard = KeyboardPulseMonitor { [weak self] in
        guard let self, panel.isVisible else { return }
        stage.typingPulse()
    }

    private var wantsTyping: Bool {
        get { UserDefaults.standard.bool(forKey: Self.typingPreference) }
        set { UserDefaults.standard.set(newValue, forKey: Self.typingPreference) }
    }

    private var typingMenuChecked: Bool { panel.isVisible ? keyboard.isRunning : wantsTyping }

    override init() {
        let frame = NSRect(origin: .zero, size: panelSize)
        stage = PetStageView(frame: frame)
        panel = NSPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let storedStyle = UserDefaults.standard.string(forKey: Self.handoverStylePreference)
        stage.handoverStyle = storedStyle.flatMap(CatHandoverStyle.init(rawValue:)) ?? .rotation
        stage.schedulesShifts = UserDefaults.standard.bool(forKey: "automaticShifts")
        stage.soundEnabled = UserDefaults.standard.bool(forKey: "sceneSounds")
        panel.acceptsMouseMovedEvents = true
        panel.title = "猫交班"
        panel.contentView = stage
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isMovableByWindowBackground = true
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.animationBehavior = .none
        panel.isReleasedWhenClosed = false
        stage.onContextMenu = { [weak self] event in
            guard let self else { return }
            NSMenu.popUpContextMenu(contextMenu, with: event, for: stage)
        }

        if let button = statusItem.button {
            if let image = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "猫交班") {
                image.isTemplate = true
                button.image = image
            } else {
                button.title = "猫"
            }
            button.toolTip = "猫交班"
        }
        statusItem.menu = trayMenu

        moveToCorner()
        revealPanel()
    }

    func applicationWillTerminate(_ notification: Notification) {
        keyboard.stop()
    }

    func menuWillOpen(_ menu: NSMenu) {
        menu.item(withTag: 7)?.state = stage.soundEnabled ? .on : .off
        menu.item(withTag: 5)?.state = stage.schedulesShifts ? .on : .off
        menu.item(withTag: 6)?.title = "值班中 · " + stage.residentName
        menu.item(withTag: 1)?.title = panel.isVisible ? "隐藏桌宠" : "显示桌宠"
        menu.item(withTag: 2)?.state = typingMenuChecked ? .on : .off
        menu.item(withTag: 3)?.state = panel.ignoresMouseEvents ? .on : .off
        if let styleMenu = menu.item(withTag: Self.handoverStyleTag)?.submenu {
            updateHandoverStyleChecks(in: styleMenu)
        }
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self

        func add(_ title: String, action: Selector, tag: Int = 0) {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            item.target = self
            item.tag = tag
        }

        let resident = menu.addItem(withTitle: "值班中 · " + stage.residentName, action: nil, keyEquivalent: "")
        resident.tag = 6
        add("喂一块鱼饼干", action: #selector(offerTreat))
        add("交个班", action: #selector(handover))
        addHandoverStyles(to: menu)
        add("互动音效", action: #selector(toggleSound), tag: 7)
        add("每 15 分钟自动交班", action: #selector(toggleSchedule), tag: 5)
        menu.addItem(.separator())
        add("隐藏桌宠", action: #selector(toggleVisibility), tag: 1)
        add("移回屏幕右下角", action: #selector(resetPosition))
        add("鼠标穿透", action: #selector(toggleMousePassThrough), tag: 3)
        menu.addItem(.separator())
        add("跟随全局打字", action: #selector(toggleKeyboard), tag: 2)
        menu.item(withTag: 2)?.toolTip = "猫只响应敲击节奏。开启后会记住选择，隐藏桌宠时暂停。"
        menu.addItem(.separator())
        add("退出猫交班", action: #selector(quit))
        return menu
    }

    private func addHandoverStyles(to menu: NSMenu) {
        let parent = menu.addItem(withTitle: "交班方式", action: nil, keyEquivalent: "")
        parent.tag = Self.handoverStyleTag
        parent.toolTip = "所选方式在下次交班时生效。"
        let styles = NSMenu(title: parent.title)
        let choices: [(style: CatHandoverStyle, title: String, symbol: String)] = [
            (.rotation, "跟着猫咪轮换", "arrow.triangle.2.circlepath"),
            (.friendly, "友好碰爪", "hand.raised"),
            (.feisty, "凶凶对峙", "flame"),
            (.nuzzle, "脸颊贴贴", "heart"),
        ]
        for choice in choices {
            let item = styles.addItem(
                withTitle: choice.title,
                action: #selector(selectHandoverStyle(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = choice.style.rawValue
            item.image = NSImage(systemSymbolName: choice.symbol, accessibilityDescription: nil)
        }
        parent.submenu = styles
        updateHandoverStyleChecks(in: styles)
    }

    private func updateHandoverStyleChecks(in menu: NSMenu) {
        for item in menu.items {
            item.state = (item.representedObject as? String) == stage.handoverStyle.rawValue ? .on : .off
        }
    }

    @objc private func selectHandoverStyle(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? String,
              let style = CatHandoverStyle(rawValue: value) else { return }
        stage.handoverStyle = style
        UserDefaults.standard.set(style.rawValue, forKey: Self.handoverStylePreference)
        if let menu = sender.menu {
            updateHandoverStyleChecks(in: menu)
        }
    }

    private func moveToCorner() {
        let cursor = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(cursor) } ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return }
        let margin: CGFloat = 12
        panel.setFrameOrigin(NSPoint(
            x: max(visible.minX, visible.maxX - panelSize.width - margin),
            y: visible.minY + margin
        ))
    }

    private func revealPanel() {
        let wasHidden = !panel.isVisible
        if wasHidden { stage.setSceneVisible(true) }
        if !NSScreen.screens.contains(where: { $0.visibleFrame.intersects(panel.frame) }) {
            moveToCorner()
        }
        panel.orderFrontRegardless()
        if wasHidden && wantsTyping && !keyboard.isRunning && CGPreflightListenEventAccess() {
            _ = keyboard.start()
        }
    }

    @objc private func handover() {
        revealPanel()
        stage.beginHandover()
    }

    @objc private func toggleVisibility() {
        if panel.isVisible {
            keyboard.stop()
            stage.setSceneVisible(false)
            panel.orderOut(nil)
        } else {
            revealPanel()
        }
    }

    @objc private func offerTreat() {
        revealPanel()
        stage.offerTreat()
    }

    @objc private func toggleSound() {
        stage.soundEnabled.toggle()
        UserDefaults.standard.set(stage.soundEnabled, forKey: "sceneSounds")
    }

    @objc private func toggleSchedule() {
        stage.schedulesShifts.toggle()
        UserDefaults.standard.set(stage.schedulesShifts, forKey: "automaticShifts")
    }

    @objc private func toggleMousePassThrough() {
        panel.ignoresMouseEvents.toggle()
    }

    @objc private func resetPosition() {
        moveToCorner()
        revealPanel()
    }

    @objc private func toggleKeyboard() {
        if typingMenuChecked {
            wantsTyping = false
            keyboard.stop()
            return
        }

        guard CGPreflightListenEventAccess() || CGRequestListenEventAccess() else {
            showMessage(
                "打字跟随需要输入监控",
                detail: """
                在「系统设置 → 隐私与安全性 → 输入监控」允许猫交班，再从菜单开启。如果列表里没有猫交班，可点「＋」手动加入此 App，重新打开后再开启。
                桌宠和交班动画可以直接使用。
                """
            )
            return
        }

        if !keyboard.start() {
            showMessage(
                "当前无法启用打字跟随",
                detail: "macOS 未能开启键盘事件监听。你可以继续使用桌宠和交班动画。"
            )
        } else {
            wantsTyping = true
            revealPanel()
        }
    }

    private func showMessage(_ title: String, detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.addButton(withTitle: "好")
        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
        alert.runModal()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

@MainActor
func launchPet() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = CatShiftDelegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) {
        app.run()
    }
}
