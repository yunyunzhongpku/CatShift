import CoreGraphics
import Foundation

let stageSize = CGSize(width: 400, height: 240)

enum CatHandoverStyle: String {
    case rotation
    case friendly
    case feisty
    case nuzzle

    var duration: Double {
        switch self {
        case .feisty: 6.65
        case .nuzzle: 5.05
        case .friendly, .rotation: 3.45
        }
    }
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
    var cookieFlight: CGFloat?
    var crumbs: CGFloat = 0
    var affection: CGFloat = 0
    var doze: CGFloat = 0
    var sleepPhase: CGFloat = 0
    var leftKey: CGFloat = 0
    var rightKey: CGFloat = 0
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
    private(set) var resident: CatKind = .white
    private var rotationIndex = 0
    private var handover: (start: Double, style: CatHandoverStyle)?
    var currentStyle: CatHandoverStyle? { handover?.style }
    var isChangingShift: Bool { handover != nil }
    private var lastKey = -100.0
    private var lastTap = -100.0
    private var lastTreat = -100.0
    private var leftPaw = false
    private var lastActivity = 0.0
    private var wakingFrom: CGFloat = 0

    private func sleepDepth(at time: Double) -> CGFloat {
        let idle = time - lastActivity
        return max(ease(idle, 18, 22), wakingFrom * (1 - ease(idle, 0, 0.32)))
    }

    private mutating func wake(at time: Double) {
        wakingFrom = sleepDepth(at: time)
        lastActivity = time
    }

    @discardableResult
    mutating func requestHandover(at time: Double, style: CatHandoverStyle = .friendly) -> Bool {
        advance(to: time)
        guard handover == nil else { return false }
        let chosen: CatHandoverStyle
        if style == .rotation {
            let styles: [CatHandoverStyle] = [.friendly, .feisty, .nuzzle]
            chosen = styles[rotationIndex]
            rotationIndex = (rotationIndex + 1) % styles.count
        } else {
            chosen = style
        }
        handover = (time, chosen)
        wake(at: time)
        lastTreat = -100.0
        return true
    }

    mutating func advance(to time: Double) {
        guard let handover, time >= handover.start + handover.style.duration else { return }
        resident = resident.next
        self.handover = nil
        wake(at: time)
    }

    mutating func type(at time: Double) {
        guard handover == nil, time - lastKey >= 0.025 else { return }
        wake(at: time)
        lastKey = time
        leftPaw.toggle()
    }

    mutating func tap(at time: Double) {
        guard handover == nil else { return }
        lastTap = time
        wake(at: time)
    }

    @discardableResult
    mutating func offerTreat(at time: Double) -> Bool {
        advance(to: time)
        guard handover == nil, time - lastTreat >= 1.8 else { return false }
        lastTreat = time
        wake(at: time)
        return true
    }

    func frame(at time: Double) -> StageFrame {
        if let handover {
            let elapsed = min(time - handover.start, handover.style.duration)
            switch handover.style {
            case .friendly, .rotation: return friendly(at: elapsed, clock: time, playful: true)
            case .feisty: return feisty(at: elapsed, clock: time)
            case .nuzzle: return nuzzle(at: elapsed, clock: time)
            }
        }

        let keyAge = time - lastKey
        let tapAge = time - lastTap
        let doze = sleepDepth(at: time)
        let blinkClock = (time + 1.6).truncatingRemainder(dividingBy: 5.3)
        let key = envelope(keyAge, -0.035, 0.075, 0.245)
        let greeting = envelope(tapAge, 0, 0.22, 1.0)
        let treatAge = time - lastTreat
        let catching = envelope(treatAge, 0.18, 0.48, 0.73)
        let chew = envelope(treatAge, 0.54, 0.75, 1.45)
        let flickClock = (time + (resident == .tabby ? 2 : 0)).truncatingRemainder(dividingBy: 7.7)
        let flick = envelope(flickClock, 5.2, 5.32, 5.55) - envelope(flickClock, 5.55, 5.68, 5.85) * 0.46
        let personality: CGFloat = resident == .tabby ? 0.72 : 1

        var cat = StageCat(kind: resident, anchor: CGPoint(x: 203, y: 166 - catching * 9))
        cat.pose.squash = CGFloat(sin(time * 2.4)) * 0.016 + key * 0.035 - catching * 0.035
        cat.pose.tail = CGFloat(sin(time * 2.0)) * (0.64 - doze * 0.42) * personality
        cat.pose.restingPaws = ease(time - lastActivity, 0.4, 2.2)
        cat.pose.loaf = doze
        cat.pose.blink = max(doze, envelope(blinkClock, 4.77, 4.86, 4.97))
        cat.pose.earFlick = flick * 0.24 * personality + key * 0.055
        cat.pose.headTilt = sin(CGFloat(time) * 1.17) * 0.025 - greeting * 0.17 - catching * 0.12 + doze * 0.12
        cat.pose.gaze = sin(CGFloat(time) * 0.82) * personality - catching
        cat.pose.lean = -0.02 + greeting * 0.035
        cat.pose.leftPaw = max(leftPaw ? key : key * 0.07, catching * 0.95)
        cat.pose.rightPaw = max(leftPaw ? key * 0.07 : key, greeting * 0.78)
        cat.pose.chew = chew * abs(sin(CGFloat(treatAge) * 16))
        if treatAge < 0.54 { cat.pose.mood = .curious }
        else if treatAge < 1.45 || tapAge < 0.92 { cat.pose.mood = .happy }
        else if keyAge < 0.24 { cat.pose.mood = .focused }
        else if doze > 0.5 { cat.pose.mood = .sleepy }

        let impact = envelope(keyAge, 0.08, 0.18, 0.31)
        return StageFrame(cats: [cat], steam: CGFloat(time.truncatingRemainder(dividingBy: 3)),
                          tap: greeting, cookieFlight: treatAge < 0.52 ? ramp(treatAge, 0, 0.52) : nil,
                          crumbs: chew, affection: max(greeting, chew * 0.78), doze: doze,
                          sleepPhase: CGFloat(time.truncatingRemainder(dividingBy: 3) / 3),
                          leftKey: leftPaw ? impact : 0, rightKey: leftPaw ? 0 : impact)
    }

    private func nuzzle(at time: Double, clock: Double) -> StageFrame {
        // Keep the entrance and the exit on the same marks as the paw greeting.
        let linger = CatHandoverStyle.nuzzle.duration - CatHandoverStyle.friendly.duration
        let poseTime = time - linger * ramp(time, 1.36, 1.79 + linger)
        var frame = friendly(at: poseTime, clock: clock)
        let snuggle = ease(time, 0.98, 1.54) * (1 - ease(time, 1.80 + linger, 2.10 + linger))
        let rub = sin(CGFloat(time - 1.15) * 7.2) * snuggle
        // A quick nose boop before the cheek press, then contented ears and tail.
        let boop = envelope(time, 1.02, 1.18, 1.36)
        let content = ease(time, 1.9, 2.5) * (1 - ease(time, 3.1, 3.5))
        let farewell = envelope(time, 3.72, 3.92, 4.18)
        for i in frame.cats.indices {
            frame.cats[i].pose.reach = 0
            frame.cats[i].pose.rightPaw = 0
            frame.cats[i].pose.profile += (1 - frame.cats[i].pose.profile) * snuggle * 0.46
            frame.cats[i].pose.headTilt = snuggle * (i == 0 ? 0.13 : -0.04) + rub * 0.055
            frame.cats[i].anchor.y += rub * (i == 0 ? 1.8 : -1.8)
            frame.cats[i].anchor.x += boop * (i == 0 ? 5 : -5)
            frame.cats[i].pose.headTilt += boop * (i == 0 ? 0.07 : -0.07)
            if snuggle > 0.3 { frame.cats[i].pose.mood = .happy }
        }
        frame.cats[0].pose.tail += content * 0.5
        frame.cats[1].pose.earFlick = envelope(time, 2.30, 2.48, 2.72) * 0.30
        frame.cats[1].pose.headTilt -= farewell * 0.07
        frame.spark = 0
        frame.bell = 0
        frame.affection = ease(time, 1.31, 1.66) * (1 - ease(time, 1.80 + linger, 2.22 + linger))
        return frame
    }

    private func friendly(at time: Double, clock: Double, playful: Bool = false) -> StageFrame {
        var old = StageCat(kind: resident, anchor: CGPoint(x: 203, y: 166))
        var next = StageCat(kind: resident.next, anchor: CGPoint(x: 399, y: 167), facing: -1)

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
        // Playful variant: the newcomer offers a paw first, the resident half-lifts
        // and hesitates, then taps. The touch holds a beat before a soft spring back.
        let hesitate = playful ? envelope(time, 1.12, 1.28, 1.46) * 0.38 : 0
        let reachOld: CGFloat
        let reachNext: CGFloat
        let recoil: CGFloat
        if playful {
            let hold = 1 - ease(time, 1.76, 1.96)
            let spring = envelope(time, 1.92, 2.00, 2.12) * 0.07
            reachOld = max(hesitate, ease(time, 1.44, 1.60) * hold) - spring
            reachNext = ease(time, 1.30, 1.56) * hold - spring
            recoil = envelope(time, 1.76, 1.86, 2.04)
        } else {
            reachOld = envelope(time, 1.12, 1.60, 1.91)
            reachNext = reachOld
            recoil = envelope(time, 1.64, 1.74, 2.0)
        }
        old.anchor.x += reachOld * 3
        next.anchor.x -= reachNext * 4
        old.pose.rightPaw = reachOld
        next.pose.rightPaw = reachNext
        old.pose.reach = reachOld
        next.pose.reach = reachNext
        old.pose.lean += reachOld * 0.08 - recoil * 0.12
        next.pose.lean += reachNext * 0.035 - recoil * 0.09
        old.pose.squash = recoil * 0.07
        next.pose.squash = recoil * 0.08
        old.pose.blink = envelope(time, 1.73, 1.80, 1.88)
        next.pose.blink = envelope(time, 1.69, 1.78, 1.90)

        // One leaves stage left, the new shift settles behind the keyboard.
        // Playful variant: the exit pauses midway for a glance back at the desk.
        let glance = playful ? envelope(time, 2.24, 2.40, 2.62) : 0
        let exit = playful
            ? ease(time, 1.88, 2.28) * (3.0 / 7) + ease(time, 2.50, 2.94) * (4.0 / 7)
            : ease(time, 1.88, 2.94)
        let exitSteps = playful ? exit : ramp(time, 1.88, 2.90)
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

        old.pose.profile = ease(time, 1.91, 2.24)
        next.pose.profile = (1 - ease(time, 0.91, 1.42)) + envelope(time, 2.01, 2.26, 2.82)
        old.pose.headTilt = -envelope(time, 0.12, 0.6, 1.18) * 0.14
        next.pose.earFlick = recoil * 0.25
        if playful {
            // Dip the head toward the offered paw, then turn back at the pause:
            // three-quarter face, wide eyes toward the desk, one ear flicking.
            old.pose.headTilt += hesitate * 0.34 - glance * 0.12
            old.pose.profile *= 1 - glance * 0.48
            old.pose.gaze = -glance
            old.pose.earFlick = glance * 0.22
            if glance > 0.35 { old.pose.mood = .curious }
        }

        let spark = envelope(time, 1.53, 1.70, 2.15)
        let bell = envelope(time, 1.53, 1.62, 2.0) * CGFloat(sin((time - 1.53) * 49))
        return StageFrame(cats: [old, next], bell: bell, spark: spark,
                          steam: CGFloat(clock.truncatingRemainder(dividingBy: 3)))
    }

    private func feisty(at time: Double, clock: Double) -> StageFrame {
        var old = StageCat(kind: resident, anchor: CGPoint(x: 203, y: 166))
        var next = StageCat(kind: resident.next, anchor: CGPoint(x: 403, y: 167), facing: -1)
        let creep = ease(time, 0.06, 1.24)
        let steps = ramp(time, 0.04, 1.25)
        let brace = ease(time, 0.50, 1.13) * (1 - ease(time, 4.78, 5.25))
        let challenge = ease(time, 0.94, 1.40) * (1 - ease(time, 2.46, 2.94))
        let answer = ease(time, 2.61, 3.05) * (1 - ease(time, 4.48, 4.98))

        next.opacity = ease(time, 0.06, 0.35)
        next.anchor.x = blend(403, 288, creep) - answer * 9 + challenge * 4
        next.anchor.y -= abs(CGFloat(sin(steps * 6 * .pi))) * 4 * (1 - ease(time, 1.04, 1.25))
        next.pose.walk = steps < 1 ? steps * 6 * .pi : 0
        next.pose.lean = 0.07 + answer * 0.16 - challenge * 0.14
        next.pose.squash = brace * 0.10 + answer * 0.06
        next.pose.tail = 0.65 * blend(sin(CGFloat(clock) * 4), sin(CGFloat(time) * 12), answer)
        next.pose.mood = time > 0.75 ? .grumpy : .focused

        old.anchor.x -= ease(time, 0.40, 1.05) * 46 - challenge * 7 + answer * 4
        old.pose.lean = -0.05 + brace * 0.13 + challenge * 0.19 - answer * 0.13
        old.pose.squash = brace * 0.12 + answer * 0.10
        old.pose.tail = brace * sin(CGFloat(clock) * 5.8)
        old.pose.mood = time > 0.64 ? .grumpy : .curious

        old.pose.voice = challenge * (0.76 + 0.24 * sin(time * 10))
        next.pose.voice = answer * (0.73 + 0.27 * sin(time * 7.4))
        if challenge > 0.12 { old.pose.mood = .hissing }
        if answer > 0.12 { next.pose.mood = .hissing }

        // The first cat jumps back, tosses its head to save face, then backs away.
        let startled = envelope(time, 4.60, 4.87, 5.14)
        let compose = envelope(time, 5.16, 5.28, 5.52)
        let exitSteps = ramp(time, 5.30, 6.00)
        old.anchor.x -= ease(time, 4.60, 5.00) * 10 + ease(time, 5.30, 6.04) * 229
        old.anchor.y -= startled * 12 + abs(CGFloat(sin(exitSteps * 7 * .pi))) * 4
        old.pose.walk = exitSteps < 1 ? -exitSteps * 7 * .pi : 0
        if startled > 0.35 { old.pose.mood = .curious }
        old.pose.blink = envelope(time, 4.87, 4.95, 5.07)
        old.opacity = 1 - ease(time, 5.67, 6.07)

        let march = ease(time, 5.16, 6.42)
        let stamp = envelope(time, 5.83, 6.13, 6.47)
        next.anchor.x -= march * 85
        next.anchor.y = blend(next.anchor.y, 166, march) + stamp * 3.1
        next.pose.lean = blend(next.pose.lean, -0.05, march)
        next.pose.squash += stamp * 0.10
        next.pose.leftPaw = envelope(time, 6.09, 6.29, 6.64)
        if time > 5.89 { next.facing = 1 }
        // The winner watches the retreat with one smug slow blink before settling.
        if time > 6.06 { next.pose.mood = time > 6.48 ? .happy : .focused }
        next.pose.blink = envelope(time, 6.12, 6.26, 6.46)

        old.pose.profile = ease(time, 0.31, 1.18)
        next.pose.profile = 1 - ease(time, 5.34, 6.16)
        old.pose.arch = brace + challenge * 0.3
        next.pose.arch = brace + answer * 0.3
        old.pose.headTilt = challenge * 0.13 - startled * 0.23
        next.pose.headTilt = answer * 0.15
        // Heads bob with the caterwauling; the landing gets a quick head toss.
        old.pose.headTilt += sin(CGFloat(time) * 10) * 0.06 * challenge
            + sin(CGFloat(time - 5.16) * 20) * compose * 0.14
        next.pose.headTilt += sin(CGFloat(time) * 7.4) * 0.05 * answer
        let bell = startled * 0.48 * sin(CGFloat(time - 4.60) * 47)
        return StageFrame(cats: [old, next], bell: bell,
                          steam: CGFloat(clock.truncatingRemainder(dividingBy: 3)),
                          hissLeft: challenge, hissRight: answer)
    }
}

func verifyChoreography() {
    var pet = PetChoreography()
    precondition(pet.frame(at: 0).cats.first?.kind == .white)
    pet.type(at: 0.8)
    precondition(pet.frame(at: 0.88).cats[0].pose.leftPaw > 0.95)
    pet.type(at: 1.12)
    precondition(pet.frame(at: 1.20).cats[0].pose.rightPaw > 0.95)
    precondition(pet.requestHandover(at: 2))
    precondition(!pet.requestHandover(at: 2.1, style: .feisty))
    precondition(pet.frame(at: 3.68).spark > 0.75)
    // Playful paw greeting: hesitate, hold the touch, pause the exit for a glance.
    let hesitation = pet.frame(at: 3.28)
    precondition(hesitation.cats[0].pose.rightPaw > 0.25 && hesitation.cats[1].pose.rightPaw < 0.1)
    precondition(pet.frame(at: 3.68).cats.allSatisfy { $0.pose.reach > 0.95 })
    let glanceBack = pet.frame(at: 4.40)
    precondition(glanceBack.cats[0].pose.mood == .curious && glanceBack.cats[0].pose.profile < 0.7)
    precondition(pet.frame(at: 4.30).cats[0].anchor.x == pet.frame(at: 4.48).cats[0].anchor.x)
    precondition(pet.frame(at: 4.97).cats.first?.opacity == 0)
    pet.advance(to: 5.46)
    precondition(pet.frame(at: 5.46).cats.count == 1 && pet.resident == .tabby)
    precondition(pet.requestHandover(at: 5.6, style: .feisty))
    let firstHiss = pet.frame(at: 7.04)
    let reply = pet.frame(at: 8.90)
    precondition(firstHiss.hissLeft > 0.9 && firstHiss.cats[0].pose.mood == .hissing)
    precondition(reply.hissRight > 0.9 && reply.cats[1].pose.mood == .hissing && reply.spark == 0)
    pet.advance(to: 10)
    precondition(pet.isChangingShift)
    // The landing pauses for a head toss; the winner watches with a slow blink.
    precondition(pet.frame(at: 10.76).cats[0].anchor.x == pet.frame(at: 10.88).cats[0].anchor.x)
    let smug = pet.frame(at: 11.86)
    precondition(smug.cats[1].pose.blink > 0.9 && smug.cats[1].pose.mood == .focused)
    pet.advance(to: 12.26)
    precondition(pet.resident == .white)
    precondition(pet.offerTreat(at: 13))
    precondition(!pet.offerTreat(at: 13.1))
    precondition(pet.frame(at: 13.26).cookieFlight != nil)
    precondition(pet.frame(at: 13.8).crumbs > 0)
    precondition(pet.frame(at: 15).cookieFlight == nil)
    precondition(pet.requestHandover(at: 15, style: .nuzzle))
    precondition(!pet.offerTreat(at: 16))
    let cuddle = pet.frame(at: 17.45)
    precondition(cuddle.affection > 0.9 && cuddle.cats.allSatisfy { $0.pose.mood == .happy })
    // Nose boop before the press, contented ear during it, a nod at parting.
    precondition(pet.frame(at: 16.18).cats[0].pose.headTilt > 0.09)
    precondition(pet.frame(at: 17.48).cats[1].pose.earFlick > 0.25)
    precondition(pet.frame(at: 18.92).cats[1].pose.headTilt < -0.05)
    pet.advance(to: 20.06)
    precondition(pet.resident == .tabby && pet.frame(at: 44).doze == 1)
    pet.tap(at: 44)
    precondition(pet.frame(at: 44.2).doze < 0.5 && pet.frame(at: 44.2).affection > 0.5)
    precondition(pet.frame(at: 44.33).doze == 0)

    for (index, expected) in [CatHandoverStyle.friendly, .feisty, .nuzzle].enumerated() {
        let start = 45.0 + Double(index) * 7
        precondition(pet.requestHandover(at: start, style: .rotation))
        precondition(pet.currentStyle == expected)
        pet.advance(to: start + expected.duration)
    }
    precondition(pet.resident == .white)
}
