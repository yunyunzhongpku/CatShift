import AppKit
import QuartzCore

@MainActor
final class PetStageView: NSView, NSViewToolTipOwner {
    var onContextMenu: ((NSEvent) -> Void)?
    var handoverStyle: CatHandoverStyle = .rotation

    var residentName: String { choreography.resident.title }
    var schedulesShifts = false {
        didSet { nextShift = clock + shiftInterval }
    }
    private let shiftInterval: TimeInterval = 15 * 60
    private var nextShift: TimeInterval = .infinity
    private var hoverGaze: CGFloat = 0
    private var currentGaze: CGFloat = 0
    var soundEnabled = false {
        didSet { if !soundEnabled { silence() } }
    }
    private var sounds: [String: NSSound] = [:]
    private var cues: [(at: Double, sound: String)] = []

    private func silence() {
        cues.removeAll()
        for sound in sounds.values where sound.isPlaying { sound.stop() }
    }

    private func play(_ name: String) {
        guard soundEnabled, window?.isVisible == true else { return }
        if sounds[name] == nil, let url = Bundle.main.url(forResource: name, withExtension: "wav") {
            sounds[name] = NSSound(contentsOf: url, byReference: false)
        }
        guard let sound = sounds[name] else { return }
        if sound.isPlaying { sound.stop() }
        sound.play()
    }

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
        // AppKit uses these same stage coordinates for drawing, tooltips and mouse hits.
        bounds = NSRect(origin: .zero, size: stageSize)
        setAccessibilityRole(.group)
        setAccessibilityLabel("猫交班桌宠")
        setAccessibilityHelp("点猫咪摸头，点鱼饼干投喂，点键盘试打，点铃铛交班。右键打开菜单。")
        addToolTip(NSRect(x: 117, y: 161, width: 25, height: 19), owner: self, userData: nil)
        addToolTip(NSRect(x: 293, y: 154, width: 29, height: 28), owner: self, userData: nil)
        addToolTip(NSRect(x: 144, y: 161, width: 118, height: 20), owner: self, userData: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

    private var gazeArea: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let gazeArea { removeTrackingArea(gazeArea) }
        let area = NSTrackingArea(rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseMoved,
                                                         .mouseEnteredAndExited], owner: self)
        addTrackingArea(area)
        gazeArea = area
    }

    override func mouseMoved(with event: NSEvent) {
        let x = convert(event.locationInWindow, from: nil).x
        hoverGaze = max(-1, min(1, (x - 203) / 65))
    }

    override func mouseExited(with event: NSEvent) { hoverGaze = 0 }

    private func restartShiftClock() {
        nextShift = clock + shiftInterval
        hoverGaze = 0
        currentGaze = 0
    }

    func setSceneVisible(_ visible: Bool) {
        timer?.invalidate()
        timer = nil
        silence()
        practiceStarted = nil
        guard visible else { return }
        restartShiftClock()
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
        var frame = choreography.frame(at: clock)
        if frame.cats.count == 1 {
            frame.cats[0].pose.gaze += currentGaze * 2.2
            frame.cats[0].pose.headTilt += currentGaze * 0.065 * (1 - frame.doze)
        }
        drawStage(ctx, frame: frame)
    }

    func beginHandover() {
        if choreography.requestHandover(at: clock, style: handoverStyle) {
            practiceStarted = nil
            cues.removeAll()
            if soundEnabled {
                switch choreography.currentStyle {
                case .friendly: cues = [(clock + 1.60, "chime")]
                case .feisty: cues = [(clock + 0.90, "duel")]
                case .nuzzle: cues = [(clock + 1.02, "nuzzle")]
                default: break
                }
            }
            nextShift = clock + shiftInterval
            needsDisplay = true
        }
    }

    func tap() {
        choreography.tap(at: clock)
        if soundEnabled, !choreography.isChangingShift, !cues.contains(where: { $0.sound == "crunch" }) {
            cues = [(clock + 0.10, "pet")]
        }
        needsDisplay = true
    }

    func offerTreat() {
        if choreography.offerTreat(at: clock) {
            if soundEnabled { cues = [(clock + 0.52, "crunch")] }
            needsDisplay = true
        }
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
        } else if NSRect(x: 117, y: 161, width: 25, height: 19).contains(clickPoint) {
            offerTreat()
        } else if NSRect(x: 144, y: 161, width: 118, height: 20).contains(clickPoint) {
            guard !choreography.isChangingShift else { return }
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
        if point.x > 285 { return "点铃铛交班" }
        return point.x < 144 ? "给猫一块鱼饼干" : "点键盘试打几下"
    }

    private var clock: Double { CACurrentMediaTime() - started }

    private func tick() {
        guard window?.isVisible == true else { return }
        let now = clock
        while let cue = cues.first, now >= cue.at {
            cues.removeFirst()
            if now - cue.at < 0.18 { play(cue.sound) }
        }
        currentGaze += (hoverGaze - currentGaze) * 0.16
        choreography.advance(to: now)
        if schedulesShifts && now >= nextShift { beginHandover() }
        if let start = practiceStarted, now - start >= practiceRhythm[practiceBeat] {
            choreography.type(at: now)
            practiceBeat += 1
            if practiceBeat == practiceRhythm.count { practiceStarted = nil }
        }
        needsDisplay = true
    }
}
