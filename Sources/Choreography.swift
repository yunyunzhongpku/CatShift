import CoreGraphics
import Foundation

let stageSize = CGSize(width: 400, height: 240)
let handoverDuration = 3.45

enum CatHandoverStyle: String {
    case friendly
    case feisty
}

struct StageCat {
    var kind: CatKind
    var anchor: CGPoint
    var facing: CGFloat = 1
    var pose = CatPose()
    var opacity: CGFloat = 1
}

struct StageFrame {
    var cats: [StageCat]
    var bell: CGFloat = 0
    var spark: CGFloat = 0
    var steam: CGFloat = 0
    var tap: CGFloat = 0
    var hissLeft: CGFloat = 0
    var hissRight: CGFloat = 0
}

func blend(_ start: CGFloat, _ end: CGFloat, _ amount: CGFloat) -> CGFloat {
    start + (end - start) * amount
}

private func ramp(_ time: Double, _ start: Double, _ end: Double) -> CGFloat {
    CGFloat(min(1, max(0, (time - start) / (end - start))))
}

private func ease(_ time: Double, _ start: Double, _ end: Double) -> CGFloat {
    let t = ramp(time, start, end)
    return t * t * (3 - 2 * t)
}

private func envelope(_ time: Double, _ begin: Double, _ peak: Double, _ end: Double) -> CGFloat {
    ease(time, begin, peak) * (1 - ease(time, peak, end))
}

struct PetChoreography {
    private(set) var resident: CatKind = .ginger
    private var handover: (start: Double, style: CatHandoverStyle)?
    private var lastKey = -100.0
    private var lastTap = -100.0
    private var leftPaw = false
    private var lastActivity = 0.0

    @discardableResult
    mutating func requestHandover(at time: Double, style: CatHandoverStyle = .friendly) -> Bool {
        advance(to: time)
        guard handover == nil else { return false }
        handover = (time, style)
        lastActivity = time
        return true
    }

    mutating func advance(to time: Double) {
        guard let handover, time >= handover.start + handoverDuration else { return }
        resident = resident.other
        self.handover = nil
        lastActivity = time
    }

    mutating func type(at time: Double) {
        guard handover == nil, time - lastKey >= 0.025 else { return }
        lastActivity = time
        lastKey = time
        leftPaw.toggle()
    }

    mutating func tap(at time: Double) {
        guard handover == nil else { return }
        lastTap = time
        lastActivity = time
    }

    func frame(at time: Double) -> StageFrame {
        if let handover {
            let elapsed = min(time - handover.start, handoverDuration)
            switch handover.style {
            case .friendly: return friendly(at: elapsed, clock: time)
            case .feisty: return feisty(at: elapsed, clock: time)
            }
        }

        let keyAge = time - lastKey
        let tapAge = time - lastTap
        let resting = time - lastActivity > 20
        let blinkClock = (time + 1.6).truncatingRemainder(dividingBy: 5.3)
        let key = envelope(keyAge, -0.035, 0.075, 0.245)
        let greeting = envelope(tapAge, 0, 0.16, 0.55)
        let blink = resting ? 0.95 : envelope(blinkClock, 4.77, 4.86, 4.97)

        var cat = StageCat(kind: resident, anchor: CGPoint(x: 203, y: 166))
        cat.pose.squash = CGFloat(sin(time * (resting ? 2.2 : 3.2))) * 0.021 + key * 0.035
        cat.pose.tail = CGFloat(sin(time * 2.1)) * (resting ? 0.13 : 0.40)
        cat.pose.blink = blink
        cat.pose.lean = -0.05 + greeting * 0.08
        cat.pose.leftPaw = leftPaw ? key : key * 0.07
        cat.pose.rightPaw = leftPaw ? key * 0.07 : key
        if tapAge < 0.68 { cat.pose.mood = .happy }
        else if keyAge < 0.24 { cat.pose.mood = .focused }
        else if resting { cat.pose.mood = .sleepy }

        return StageFrame(cats: [cat], steam: CGFloat(time.truncatingRemainder(dividingBy: 3)),
                          tap: greeting)
    }

    private func friendly(at time: Double, clock: Double) -> StageFrame {
        var old = StageCat(kind: resident, anchor: CGPoint(x: 203, y: 166))
        var next = StageCat(kind: resident.other, anchor: CGPoint(x: 399, y: 167), facing: -1)

        // The newcomer pads up to the desk while the current cat pauses.
        let approach = ease(time, 0.05, 1.34)
        let nextSteps = ramp(time, 0.04, 1.34)
        let turn = ease(time, 0.28, 0.88)
        let oldMove = ease(time, 0.45, 1.27)
        next.opacity = ease(time, 0.02, 0.31)
        next.anchor.x = blend(399, 281, approach)
        next.anchor.y -= abs(CGFloat(sin(nextSteps * 7 * .pi))) * 5 * (1 - ease(time, 1.10, 1.34))
        next.pose.walk = nextSteps < 1 ? nextSteps * 7 * .pi : 0
        next.pose.tail = CGFloat(sin(clock * 3.9)) * 0.55
        old.anchor.x -= oldMove * 24
        old.pose.lean = blend(-0.05, 0.12, turn)
        old.pose.tail = CGFloat(sin(clock * 3.7)) * 0.4
        next.pose.lean = 0.06
        old.pose.mood = .curious
        next.pose.mood = .happy

        // Both lift a paw. The bell sounds visually at their moment of contact.
        let reach = envelope(time, 1.12, 1.60, 1.91)
        let recoil = envelope(time, 1.64, 1.74, 2.0)
        old.anchor.x += reach * 3
        next.anchor.x -= reach * 4
        old.pose.rightPaw = reach
        next.pose.rightPaw = reach
        old.pose.reach = reach
        next.pose.reach = reach
        old.pose.lean += reach * 0.08 - recoil * 0.12
        next.pose.lean += reach * 0.035 - recoil * 0.09
        old.pose.squash = recoil * 0.07
        next.pose.squash = recoil * 0.08
        old.pose.blink = envelope(time, 1.73, 1.80, 1.88)
        next.pose.blink = envelope(time, 1.69, 1.78, 1.90)

        // One leaves stage left, the new shift settles behind the keyboard.
        let exit = ease(time, 1.88, 2.94)
        let exitSteps = ramp(time, 1.88, 2.90)
        old.anchor.x -= exit * 232
        old.anchor.y -= abs(CGFloat(sin(exitSteps * 7 * .pi))) * 5 * (1 - ease(time, 2.76, 2.9))
        old.pose.walk = exitSteps < 1 ? exitSteps * 7 * .pi : 0
        if time > 1.88 { old.facing = -1 }
        if time > 1.60 { old.pose.mood = .happy }
        old.opacity = 1 - ease(time, 2.63, 2.96)

        let settle = ease(time, 2.02, 3.19)
        let settleBounce = envelope(time, 2.83, 3.06, 3.42)
        next.anchor.x -= settle * 78
        next.anchor.y = blend(next.anchor.y, 166, settle)
        next.anchor.y += settleBounce * 3.4
        next.pose.squash += settleBounce * 0.10
        next.pose.lean *= 1 - ease(time, 2.29, 2.69)
        next.pose.lean -= settle * 0.05
        next.pose.leftPaw = envelope(time, 3.06, 3.19, 3.43) * 0.8
        if time > 2.71 { next.facing = 1 }
        if time > 3.01 { next.pose.mood = .focused }

        let spark = envelope(time, 1.53, 1.70, 2.15)
        let bell = envelope(time, 1.53, 1.62, 2.0) * CGFloat(sin((time - 1.53) * 49))
        return StageFrame(cats: [old, next], bell: bell, spark: spark,
                          steam: CGFloat(clock.truncatingRemainder(dividingBy: 3)))
    }

    private func feisty(at time: Double, clock: Double) -> StageFrame {
        var old = StageCat(kind: resident, anchor: CGPoint(x: 203, y: 166))
        var next = StageCat(kind: resident.other, anchor: CGPoint(x: 403, y: 167), facing: -1)
        let creep = ease(time, 0.06, 1.24)
        let steps = ramp(time, 0.04, 1.25)
        let brace = envelope(time, 0.50, 1.13, 2.23)
        let challenge = envelope(time, 1.22, 1.44, 1.67)
        let answer = envelope(time, 1.58, 1.83, 2.13)

        next.opacity = ease(time, 0.06, 0.35)
        next.anchor.x = blend(403, 280, creep) - answer * 9 + challenge * 4
        next.anchor.y -= abs(CGFloat(sin(steps * 6 * .pi))) * 4 * (1 - ease(time, 1.04, 1.25))
        next.pose.walk = steps < 1 ? steps * 6 * .pi : 0
        next.pose.lean = 0.07 + answer * 0.16 - challenge * 0.14
        next.pose.squash = brace * 0.10 + answer * 0.06
        next.pose.tail = 0.65 * sin(CGFloat(clock) * (4 + answer * 8))
        next.pose.mood = time > 0.75 ? .grumpy : .focused

        old.anchor.x -= ease(time, 0.40, 1.05) * 17 - challenge * 9 + answer * 10
        old.pose.lean = -0.05 + brace * 0.13 + challenge * 0.19 - answer * 0.13
        old.pose.squash = brace * 0.12 + answer * 0.10
        old.pose.tail = brace * sin(CGFloat(clock) * 12)
        old.pose.mood = time > 0.64 ? .grumpy : .curious

        if time >= 1.28 && time < 1.61 { old.pose.mood = .hissing }
        if time >= 1.64 && time < 2.05 { next.pose.mood = .hissing }

        // The first cat jumps back and backs away while keeping an eye on the newcomer.
        let startled = envelope(time, 1.76, 1.94, 2.21)
        let exitSteps = ramp(time, 1.98, 2.95)
        old.anchor.x -= ease(time, 1.90, 3.02) * 239
        old.anchor.y -= startled * 12 + abs(CGFloat(sin(exitSteps * 7 * .pi))) * 4
        old.pose.walk = exitSteps < 1 ? -exitSteps * 7 * .pi : 0
        old.pose.blink = envelope(time, 1.89, 1.96, 2.02)
        old.opacity = 1 - ease(time, 2.62, 3.01)

        let march = ease(time, 2.16, 3.22)
        let stamp = envelope(time, 2.66, 2.99, 3.29)
        next.anchor.x -= march * 77
        next.anchor.y = blend(next.anchor.y, 166, march) + stamp * 3.1
        next.pose.lean = blend(next.pose.lean, -0.05, march)
        next.pose.squash += stamp * 0.10
        next.pose.leftPaw = envelope(time, 2.93, 3.11, 3.44)
        if time > 2.70 { next.facing = 1 }
        if time > 2.89 { next.pose.mood = .happy }

        let bell = answer * 0.48 * sin(CGFloat(time - 1.58) * 47)
        return StageFrame(cats: [old, next], bell: bell,
                          steam: CGFloat(clock.truncatingRemainder(dividingBy: 3)),
                          hissLeft: challenge, hissRight: answer)
    }
}

func verifyChoreography() {
    var pet = PetChoreography()
    precondition(pet.frame(at: 0).cats.first?.kind == .ginger)
    pet.type(at: 0.8)
    precondition(pet.frame(at: 0.88).cats[0].pose.leftPaw > 0.95)
    pet.type(at: 1.12)
    precondition(pet.frame(at: 1.20).cats[0].pose.rightPaw > 0.95)
    precondition(pet.requestHandover(at: 2))
    precondition(!pet.requestHandover(at: 2.1, style: .feisty))
    precondition(pet.frame(at: 3.68).spark > 0.75)
    precondition(pet.frame(at: 4.97).cats.first?.opacity == 0)
    pet.advance(to: 5.46)
    precondition(pet.frame(at: 5.46).cats.count == 1 && pet.resident == .ink)
    precondition(pet.requestHandover(at: 5.6, style: .feisty))
    let firstHiss = pet.frame(at: 7.04)
    let reply = pet.frame(at: 7.43)
    precondition(firstHiss.hissLeft > 0.9 && firstHiss.cats[0].pose.mood == .hissing)
    precondition(reply.hissRight > 0.9 && reply.cats[1].pose.mood == .hissing && reply.spark == 0)
    pet.advance(to: 10)
    precondition(pet.resident == .ginger)
}
