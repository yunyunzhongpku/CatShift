import AppKit
import QuartzCore

@MainActor
final class PetStageView: NSView, NSViewToolTipOwner {
    var onContextMenu: ((NSEvent) -> Void)?
    var handoverStyle: CatHandoverStyle = .friendly

    private var choreography = PetChoreography()
    private let started = CACurrentMediaTime()
    private var timer: Timer?
    private let practiceRhythm = [0.0, 0.12, 0.27, 0.44, 0.56, 0.74]
    private var practiceStarted: Double?
    private var practiceBeat = 0
    private var clickPoint: NSPoint?
    private var screenPress = NSPoint.zero
    private var windowOrigin = NSPoint.zero
    private var dragged = false

    override var isFlipped: Bool { true }

    override init(frame: NSRect) {
        super.init(frame: frame)
        setAccessibilityRole(.group)
        setAccessibilityLabel("猫交班桌宠")
        setAccessibilityHelp("点击猫咪打招呼，点桌上的键盘试打，点铃铛交班。右键打开菜单。")
        addToolTip(NSRect(x: 293, y: 154, width: 29, height: 28), owner: self, userData: nil)
        addToolTip(NSRect(x: 144, y: 161, width: 118, height: 20), owner: self, userData: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        timer?.invalidate()
        timer = nil
        guard window != nil else { return }
        let ticker = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        ticker.tolerance = 0.004
        RunLoop.main.add(ticker, forMode: .common)
        timer = ticker
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        drawStage(ctx, frame: choreography.frame(at: clock))
    }

    func beginHandover() {
        if choreography.requestHandover(at: clock, style: handoverStyle) {
            practiceStarted = nil
            needsDisplay = true
        }
    }

    func tap() {
        choreography.tap(at: clock)
        needsDisplay = true
    }

    func typingPulse() {
        choreography.type(at: clock)
        needsDisplay = true
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override var mouseDownCanMoveWindow: Bool { false }

    override func mouseDown(with event: NSEvent) {
        clickPoint = convert(event.locationInWindow, from: nil)
        screenPress = NSEvent.mouseLocation
        windowOrigin = window?.frame.origin ?? .zero
        dragged = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard clickPoint != nil, let window else { return }
        let cursor = NSEvent.mouseLocation
        let delta = NSPoint(x: cursor.x - screenPress.x, y: cursor.y - screenPress.y)
        if hypot(delta.x, delta.y) >= 3 { dragged = true }
        if dragged {
            window.setFrameOrigin(NSPoint(x: windowOrigin.x + delta.x, y: windowOrigin.y + delta.y))
        }
    }

    override func mouseUp(with event: NSEvent) {
        defer { clickPoint = nil }
        guard !dragged, let clickPoint else { return }
        if NSRect(x: 293, y: 150, width: 32, height: 34).contains(clickPoint) {
            beginHandover()
        } else if NSRect(x: 144, y: 161, width: 118, height: 20).contains(clickPoint) {
            practiceStarted = clock
            practiceBeat = 0
        } else if NSRect(x: 75, y: 48, width: 250, height: 158).contains(clickPoint) {
            tap()
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        onContextMenu?(event)
    }

    func view(_ view: NSView, stringForToolTip tag: NSView.ToolTipTag, point: NSPoint,
              userData data: UnsafeMutableRawPointer?) -> String {
        point.x > 285 ? "点铃铛交班" : "点键盘试打几下"
    }

    private var clock: Double { CACurrentMediaTime() - started }

    private func tick() {
        guard window?.isVisible == true else { return }
        let now = clock
        choreography.advance(to: now)
        if let start = practiceStarted, now - start >= practiceRhythm[practiceBeat] {
            choreography.type(at: now)
            practiceBeat += 1
            if practiceBeat == practiceRhythm.count { practiceStarted = nil }
        }
        needsDisplay = true
    }
}
