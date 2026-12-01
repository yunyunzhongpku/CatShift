import CoreGraphics
import Foundation

enum CatKind: CaseIterable {
    case ginger, ink, seal

    var title: String {
        switch self {
        case .ginger: "橘灯"
        case .ink: "墨团"
        case .seal: "奶盖"
        }
    }

    var next: CatKind {
        switch self {
        case .ginger: .ink
        case .ink: .seal
        case .seal: .ginger
        }
    }
}

enum CatMood { case calm, focused, curious, grumpy, hissing, happy, sleepy }

struct CatPose {
    var lean: CGFloat = 0
    var squash: CGFloat = 0
    var walk: CGFloat = 0
    var tail: CGFloat = 0
    var blink: CGFloat = 0
    var leftPaw: CGFloat = 0
    var rightPaw: CGFloat = 0
    var reach: CGFloat = 0
    var profile: CGFloat = 0
    var arch: CGFloat = 0
    var loaf: CGFloat = 0
    var headTilt: CGFloat = 0
    var earFlick: CGFloat = 0
    var gaze: CGFloat = 0
    var chew: CGFloat = 0
    var mood: CatMood = .calm
}

private struct Coat {
    let fur, shadow, cream, pattern, ear, iris, collar: UInt32
    init(_ kind: CatKind) {
        switch kind {
        case .ginger:
            (fur, shadow, cream, pattern, ear, iris, collar) =
                (0xEEA153, 0xD98749, 0xFFF0CE, 0xB85E37, 0xF2AB91, 0x917544, 0x468E80)
        case .ink:
            (fur, shadow, cream, pattern, ear, iris, collar) =
                (0x414456, 0x343447, 0xFFF0DA, 0x626478, 0xC48691, 0xB7C774, 0xD98F67)
        case .seal:
            (fur, shadow, cream, pattern, ear, iris, collar) =
                (0xF5E2C3, 0xDCC3A6, 0xFFF4DB, 0x756057, 0xDBA297, 0x86C5D4, 0x9187AD)
        }
    }
}

// The overlay pass reuses the exact same pose transform, so paws can cross the desk edge.
func drawCat(
    _ context: CGContext, kind: CatKind, at anchor: CGPoint, facing: CGFloat = 1,
    pose: CatPose, pawsOnly: Bool = false
) {
    let artist = CatDrawing(ctx: context, kind: kind, pose: pose, coat: Coat(kind))
    context.saveGState()
    context.translateBy(x: anchor.x, y: anchor.y)
    context.scaleBy(x: facing < 0 ? -1 : 1, y: 1)
    context.rotate(by: pose.lean)
    context.scaleBy(x: 1 + pose.squash * 0.43, y: 1 - pose.squash)
    if !pawsOnly {
        if pose.loaf < 0.55 { artist.tail() }
        artist.body()
        if pose.loaf >= 0.55 { artist.tail() }
        artist.collar()
        artist.head()
    }
    artist.frontPaw(side: -1, lift: pose.leftPaw)
    artist.frontPaw(side: 1, lift: pose.rightPaw)
    context.restoreGState()
}

private struct CatDrawing {
    let ctx: CGContext
    let kind: CatKind
    let pose: CatPose
    let coat: Coat
    var outline: UInt32 { kind == .ink ? 0x282735 : 0x523B36 }
    var profile: CGFloat { pose.profile }
    var stride: CGFloat { sin(pose.walk) }
    var drop: CGFloat { pose.loaf * 25 }
    var headX: CGFloat { 1 + profile * 21 }
    var headY: CGFloat { -71 + drop + profile * 11 + 4 * pose.arch }

    func paint(_ rgb: UInt32, _ opacity: CGFloat = 1) -> CGColor {
        CGColor(
            red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: opacity)
    }

    func fillFur(in bounds: CGRect) {
        let light: UInt32
        switch kind {
        case .ginger: light = 0xFFD299
        case .ink: light = 0x686579
        case .seal: light = 0xFFF0D7
        }
        let colors = [paint(light), paint(coat.fur), paint(coat.shadow)] as CFArray
        if let wash = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors,
            locations: [0, 0.65, 1])
        {
            ctx.drawLinearGradient(
                wash, start: CGPoint(x: bounds.midX - 15, y: bounds.minY),
                end: CGPoint(x: bounds.midX + 8, y: bounds.maxY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
    }

    func stroke(_ path: CGPath, _ rgb: UInt32, _ width: CGFloat) {
        ctx.addPath(path)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.setStrokeColor(paint(rgb))
        ctx.setLineWidth(width)
        ctx.strokePath()
    }

    func shape(_ rgb: UInt32, edge: CGFloat = 0, _ build: (CGMutablePath) -> Void) {
        let path = curve(build)
        ctx.addPath(path)
        ctx.setFillColor(paint(rgb))
        ctx.fillPath()
        if edge > 0 { stroke(path, outline, edge) }
    }

    func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ rgb: UInt32) {
        ctx.setFillColor(paint(rgb))
        ctx.fillEllipse(in: box(x, y, w, h))
    }

    func tail() {
        let root = -28 - 12 * profile
        let tipX = blend(root - 27 + pose.tail * 9, 9 + pose.tail * 3, pose.loaf)
        let tipY = blend(-51 - profile * 19 - pose.arch * 20 + pose.tail * 5, -5, pose.loaf)
        let spine = curve {
            $0.m(root, -14)
            $0.c(root - 40, 1, root - 44, -29, blend(root - 39, root - 6, pose.loaf), tipY + 14 - pose.loaf * 7)
            $0.q(blend(root - 35, -12, pose.loaf), tipY - 3 + 13 * pose.loaf, tipX, tipY)
        }
        let width: CGFloat = (kind == .ink ? 17 : 14) + pose.arch * 7
        stroke(spine, outline, width + 3.4)
        let base = kind == .seal ? coat.pattern : coat.fur
        stroke(spine, base, width)
        ctx.saveGState()
        ctx.addPath(spine.copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 1))
        ctx.clip()
        if kind == .ginger {
            for i in 0..<3 {
                let y = tipY + 11 + CGFloat(i) * 13
                stroke(
                    curve {
                        $0.m(root - 54, y - 5)
                        $0.q(root - 40, y + 6, root - 28, y + 3)
                    },
                    coat.pattern, 5.5)
            }
        }
        stroke(
            curve {
                $0.m(tipX - 7, tipY - 10)
                $0.q(tipX - 2, tipY - 1, tipX + 5, tipY + 6)
            },
            kind == .seal ? 0x5E5051 : coat.cream, 13)
        ctx.restoreGState()
    }

    func body() {
        let back = -32 - 18 * profile
        let top = -58 - pose.arch * 31 + drop * 0.45
        let rear = back + 12
        if profile > 0 {
            ctx.saveGState()
            ctx.setAlpha(profile)
            oval(rear + stride * 5, -17, 17, 22, outline)
            oval(rear + 1.5 + stride * 5, -16, 14, 19, coat.shadow)
            oval(17 + stride * 5, -16, 16, 20, outline)
            ctx.restoreGState()
        }
        let body = curve {
            $0.m(back, -13)
            $0.c(back - 16, -25, back - 9, top - 2, back + 17, top)
            $0.c(-9, top - 5, 27, top + 1, 34, -37)
            $0.q(44, -14 - 7 * profile, 28, -6 - 14 * profile)
            $0.q(-1, 4 - 34 * profile, back, -13)
            $0.closeSubpath()
        }
        ctx.saveGState()
        ctx.addPath(body)
        ctx.clip()
        fillFur(in: body.boundingBoxOfPath)
        oval(back - 18, -33, 51, 40, coat.shadow)
        oval(-15 + 12 * profile, -60 + drop * 0.7, 48, 64, coat.cream)
        if kind == .ginger {
            for i in 0..<3 {
                let x = back + 5 + CGFloat(i) * 9
                shape(coat.pattern) { p in
                    p.m(x, top - 4)
                    p.q(x + 1, top + 12, x + 6, top + 15)
                    p.q(x + 8, top + 8, x + 6, top - 4)
                }
            }
        }
        ctx.restoreGState()
        stroke(body, outline, 2.1)
        let footX = rear - stride * 7 * profile
        shape(kind == .seal ? coat.pattern : coat.shadow, edge: 1.7) {
            $0.m(rear - 11, -23)
            $0.q(rear - 14, -14, footX - 8, -7)
            $0.q(footX - 17, 3, footX - 4, 3)
            $0.q(footX + 13, 5, footX + 11, -3)
            $0.q(footX + 11, -9, rear + 2, -9)
        }
    }

    func collar() {
        guard profile < 0.65 else { return }
        ctx.saveGState()
        ctx.translateBy(x: headX, y: headY + 33)
        shape(coat.collar, edge: 1.6) {
            $0.m(-28, -8)
            $0.q(0, 0, 29, -8)
            $0.l(27, -1)
            $0.q(14, 3, 6, 9)
            $0.q(0, 11, -9, 6)
            $0.q(-21, 4, -28, 0)
            $0.closeSubpath()
        }
        if kind == .ginger {
            shape(coat.collar, edge: 1.4) {
                $0.m(-20, -1)
                $0.q(-24, -8, -34, -6)
                $0.q(-30, 0, -25, 2)
                $0.q(-33, 3, -34, 10)
                $0.q(-24, 10, -20, 2)
            }
        } else if kind == .ink {
            oval(3, 3, 9, 9, outline)
            oval(4, 4, 7, 7, 0xF5C670)
            stroke(
                curve {
                    $0.m(5, 8)
                    $0.q(8, 9, 10, 7)
                }, outline, 1)
        } else {
            shape(0xF5D6BC, edge: 1) {
                $0.m(1, 4)
                $0.q(4, 1, 7, 5)
                $0.q(11, 3, 12, 6)
                $0.q(12, 9, 7, 12)
                $0.q(1, 8, 1, 4)
            }
        }
        ctx.restoreGState()
    }

    func ear(side: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: side * 30, y: -19)
        ctx.scaleBy(x: side, y: 1)
        let pinned: CGFloat = pose.mood == .hissing ? 0.87 : pose.arch * 0.30
        ctx.rotate(by: pinned + (side > 0 ? pose.earFlick : -pose.earFlick * 0.25))
        let length: CGFloat = kind == .seal ? 36 : kind == .ink ? 31 : 28
        shape(kind == .seal ? coat.pattern : coat.fur, edge: 2.15) {
            $0.m(-16, -2)
            $0.c(-12, -14, 4, -length, 10, -length)
            $0.c(16, -length, 17, -12, 14, 4)
            $0.q(1, 7, -16, -2)
            $0.closeSubpath()
        }
        shape(coat.ear) {
            $0.m(-5, -7)
            $0.q(1, -18, 8, 6 - length)
            $0.q(11, -21, 10, -7)
            $0.q(2, -10, -5, -7)
        }
        ctx.restoreGState()
    }

    func head() {
        ctx.saveGState()
        ctx.translateBy(x: headX, y: headY)
        ctx.rotate(by: pose.headTilt)
        // A three-quarter turn narrows the face before the profile drawing takes over.
        if profile >= 0.65 {
            sideHead()
            ctx.restoreGState()
            return
        }
        let size: CGFloat = kind == .ink ? 1.03 : 1.0
        ctx.scaleBy(x: size - profile * 0.20, y: 1 - profile * 0.10)
        ear(side: -1)
        ear(side: 1)
        let fluff: CGFloat = kind == .ink ? 6 : 2
        let head = curve {
            $0.m(-47, -7)
            $0.c(-45, -23, -32, -34, -13, -33)
            $0.q(-8, -38, -2, -37)
            $0.l(-3, -34)
            $0.q(6, -38, 11, -35)
            $0.l(8, -33)
            $0.c(30, -34, 46, -24, 48, -6)
            $0.q(49, 2, 51 + fluff, 6)
            $0.l(47, 8)
            $0.q(51, 12, 52, 13)
            $0.l(46, 14)
            $0.c(40, 27, 22, 33, 1, 33)
            $0.c(-22, 34, -38, 28, -45, 17)
            $0.l(-51 - fluff, 15)
            $0.l(-46, 10)
            $0.l(-52 - fluff, 8)
            $0.q(-48, 3, -47, -7)
            $0.closeSubpath()
        }
        ctx.saveGState()
        ctx.addPath(head)
        ctx.clip()
        fillFur(in: head.boundingBoxOfPath)
        drawMarkings()
        // Short broken highlights follow the crown instead of outlining the whole head.
        let highlight: UInt32 = kind == .ink ? 0x6D6C7E : kind == .seal ? 0xFFF4DA : 0xFFD29A
        stroke(
            curve {
                $0.m(-36, -21)
                $0.q(-31, -26, -24, -27)
            }, highlight, 2.8)
        stroke(
            curve {
                $0.m(-21, -28)
                $0.l(-19, -28.5)
            }, highlight, 1.9)
        ctx.restoreGState()
        stroke(head, outline, 2.1)
        drawFace()
        ctx.restoreGState()
    }

    func sideHead() {
        // One visible eye and a short projecting muzzle give the cats a shared eyeline.
        let pinned = pose.mood == .hissing || pose.mood == .grumpy
        ctx.saveGState()
        ctx.translateBy(x: 1, y: 1)
        let face = curve { p in
            p.m(-33, -12)
            if pinned {
                p.q(-51, -22, -48, -33)
                p.q(-36, -35, -19, -27)
            } else {
                p.q(-37, -33, -28, -45)
                p.q(-20, -44, -12, -28)
            }
            p.q(-2, -33, 8, -30)
            p.l(6, -33)
            p.q(20, -31, 27, -20)
            p.q(33, -12, 32, -1)
            p.q(32, 4, 38, 6)
            p.q(41, 9, 35, 13)
            p.q(34, 21, 26, 20)
            p.q(21, 28, 9, 23)
            p.q(-8, 25, -23, 15)
            p.l(-34, 14)
            p.l(-30, 10)
            p.l(-42, 6)
            p.l(-36, 3)
            p.q(-40, -2, -33, -12)
            p.closeSubpath()
        }
        ctx.saveGState()
        ctx.addPath(face)
        ctx.clip()
        fillFur(in: face.boundingBoxOfPath)
        if kind == .seal {
            oval(0, -23, 45, 48, coat.pattern)
        } else {
            shape(coat.cream) {
                $0.m(-40, 7)
                $0.q(-10, 19, 9, 8)
                $0.q(23, 0, 41, 4)
                $0.l(44, 28)
                $0.l(-41, 29)
            }
        }
        if kind == .ginger {
            for i in 0..<3 {
                let x = CGFloat(i) * 8
                shape(coat.pattern) {
                    $0.m(x - 13, -34)
                    $0.q(x - 13, -22, x - 8, -18)
                    $0.q(x - 6, -23, x - 7, -33)
                }
            }
        }
        shape(coat.ear) { p in
            if pinned {
                p.m(-43, -30)
                p.q(-31, -30, -24, -24)
                p.l(-30, -20)
            } else {
                p.m(-28, -38)
                p.q(-21, -33, -18, -27)
                p.l(-29, -21)
            }
        }
        ctx.restoreGState()
        stroke(face, outline, 2.0)
        let eyeInk = kind == .ink ? coat.iris : outline
        if pinned {
            shape(coat.iris, edge: 1.4) {
                $0.m(8, -9)
                $0.q(19, -6, 29, -2)
                $0.q(26, 5, 19, 5)
                $0.q(11, 4, 8, -9)
            }
            oval(22, -3, 3.4, 7, outline)
            stroke(
                curve {
                    $0.m(9, -12)
                    $0.q(15, -8, 28, -5)
                }, eyeInk, 1.8)
        } else {
            drawEye(x: 19, y: -3, side: 1)
        }
        shape(0xA86D63) {
            $0.m(32, 5)
            $0.q(37, 4, 39, 7)
            $0.l(35, 11)
        }
        if pose.mood == .hissing {
            shape(outline) {
                $0.m(15, 15)
                $0.q(25, 16, 33, 12)
                $0.q(28, 26, 16, 20)
            }
            shape(0xFFF5DB) {
                $0.m(26, 16)
                $0.l(30, 14.5)
                $0.l(28, 20)
            }
        } else {
            stroke(
                curve {
                    $0.m(25, 14)
                    $0.q(30, 17, 35, 11)
                }, outline, 1.3)
        }
        let whisker: UInt32 = kind == .ink ? 0xD0C5B8 : outline
        stroke(
            curve {
                $0.m(19, 10)
                $0.q(10, 8, 1, 8)
                $0.m(18, 13)
                $0.q(7, 13, -2, 16)
            }, whisker, 1.1)
        ctx.restoreGState()
    }

    func drawMarkings() {
        switch kind {
        case .ginger:
            for i in -1...1 {
                let x = CGFloat(i) * 10
                shape(coat.pattern) {
                    $0.m(x - 4, -36)
                    $0.q(x - 3, -23, x + 2 - CGFloat(i) * 3, -17)
                    $0.q(x + 6, -23, x + 4, -37)
                }
            }
            for s in [CGFloat(-1), 1] {
                shape(coat.pattern) {
                    $0.m(s * 51, -4)
                    $0.q(s * 44, -4, s * 37, 1)
                    $0.q(s * 45, 3, s * 53, 1)
                    $0.m(s * 53, 6)
                    $0.q(s * 44, 8, s * 39, 11)
                    $0.q(s * 46, 12, s * 52, 11)
                }
            }
            shape(coat.cream) {
                $0.m(-56, 14)
                $0.q(-30, 19, -17, 12)
                $0.q(-4, 3, 5, 8)
                $0.q(13, 5, 22, 11)
                $0.q(40, 18, 55, 8)
                $0.l(55, 37)
                $0.l(-55, 37)
            }
        case .ink:
            shape(coat.cream) {
                $0.m(-44, 19)
                $0.q(-18, 19, -10, 11)
                $0.q(-2, 5, 3, -7)
                $0.q(7, -16, 10, -6)
                $0.q(11, 5, 17, 9)
                $0.q(30, 18, 49, 12)
                $0.l(50, 35)
                $0.l(-46, 36)
            }
            stroke(
                curve {
                    $0.m(-23, -22)
                    $0.q(-16, -27, -9, -26)
                }, coat.pattern, 2.8)
        case .seal:
            shape(coat.pattern) {
                $0.m(-38, -6)
                $0.c(-40, -19, -23, -24, -10, -16)
                $0.q(4, -6, 17, -17)
                $0.c(39, -30, 49, -7, 39, 5)
                $0.q(34, 15, 20, 16)
                $0.q(4, 27, -11, 18)
                $0.q(-36, 15, -38, -6)
            }
        }
    }

    func drawFace() {
        let look = profile * 10 + pose.gaze * 2.8
        ctx.saveGState()
        ctx.translateBy(x: look, y: 1 + pose.chew)
        for s in [CGFloat(-1), 1] {
            let x = 2 + s * (22 - 2 * profile)
            let y: CGFloat = kind == .ink ? -2 : -1
            drawEye(x: x, y: y, side: s)
            oval(x - 7 + s * 6, 8, 13, 4.8, kind == .ink ? 0xBE8992 : 0xECA296)
            for dot in 0..<3 {
                let dx = CGFloat(dot) * 2.6
                oval((15 + dx) * s, 13 + CGFloat(dot % 2) * 2, 1.3, 1.3, outline)
            }
        }
        let nose = kind == .seal ? 0x513B3D : 0x9E5B56
        shape(UInt32(nose)) {
            $0.m(-1.5, 7)
            $0.q(3, 4.7, 7, 7)
            $0.q(6, 10.5, 3, 11)
            $0.q(0, 10, -1.5, 7)
        }
        if pose.mood == .hissing || pose.chew > 0.3 {
            shape(outline) {
                $0.m(-4, 15)
                $0.q(3, 10, 11, 15)
                $0.q(5, 26, -4, 15)
            }
            if pose.mood == .hissing {
                shape(0xFFF4DC) {
                    $0.m(-2, 15)
                    $0.l(1, 15)
                    $0.l(0, 18)
                }
            }
        } else {
            stroke(
                curve {
                    $0.m(3, 11)
                    $0.q(1, 17, -4, 14)
                    $0.m(3, 11)
                    $0.q(6, 17, 11, 13.5)
                }, outline, 1.7)
        }
        ctx.restoreGState()
        let whisker: UInt32 = kind == .ink ? 0xC0B8B2 : outline
        for s in [CGFloat(-1), 1] {
            stroke(
                curve {
                    $0.m(35 * s, 11)
                    $0.q(45 * s, 8, 55 * s, 8)
                    $0.m(36 * s, 15)
                    $0.q(47 * s, 15, 53 * s, 18)
                }, whisker, 1.25)
        }
    }

    func drawEye(x: CGFloat, y: CGFloat, side: CGFloat) {
        if pose.mood == .happy || pose.mood == .sleepy || pose.blink > 0.91 {
            let arc: CGFloat = pose.mood == .happy ? -7 : 5
            stroke(
                curve {
                    $0.m(x - 6, y + 1)
                    $0.q(x, y + arc, x + 6, y)
                },
                kind == .ink ? coat.iris : outline, 2.35)
            return
        }
        let stern = pose.mood == .hissing || pose.mood == .grumpy
        let h: CGFloat = pose.mood == .curious ? 16 : pose.mood == .focused ? 10 : 14
        ctx.saveGState()
        ctx.translateBy(x: x, y: y)
        ctx.scaleBy(x: 1, y: max(0.12, 1 - pose.blink))
        oval(-7, -h / 2, 14, h, outline)
        oval(-5.7, -h / 2 + 1.3, 11.4, h - 2.5, coat.iris)
        let shift = min(2, max(-2, pose.gaze * 1.3 + profile))
        oval(-3.6 + shift, -h / 2 + 0.7, 7, h - 3.1, 0x342D35)
        oval(-2.8 + shift, -h / 2 + 1.1, 3.8, 3.8, 0xFFFAE9)
        oval(2.2 + shift, h / 2 - 4, 1.8, 1.8, 0xFFF2CF)
        if stern {
            stroke(
                curve {
                    $0.m(-7, -3 - side * 3)
                    $0.l(7, -3 + side * 3)
                }, outline, 3)
        }
        ctx.restoreGState()
    }

    func frontPaw(side: CGFloat, lift: CGFloat) {
        let reach = side > 0 ? pose.reach : 0
        let x = side * (21 - profile * 10) + profile * 15 + side * stride * 6 + reach * 21
        let y = 3 - lift * 17 - reach * 6 - abs(stride) * profile * 3
        ctx.saveGState()
        ctx.translateBy(x: x + side * pose.loaf * 3, y: y)
        ctx.scaleBy(x: 1, y: 1 - 0.5 * pose.loaf)
        ctx.rotate(by: side * lift * 0.22 - reach * 0.62)
        let sock = kind == .seal ? coat.pattern : coat.cream
        if profile >= 0.65 {
            let far = side < 0
            let leg = curve { p in
                p.m(-8, -37)
                p.c(-10, -28, -7, -17, -7, -9)
                p.q(-12, 1, -4, 3)
                p.q(0, 5, 9, 4)
                p.q(16, 2, 12, -4)
                p.q(10, -7, 6, -8)
                p.q(2, -18, 7, -36)
            }
            // The upper edge blends into the chest, so the leg grows out of the body.
            ctx.addPath(leg)
            ctx.setFillColor(paint(far ? coat.shadow : coat.fur))
            ctx.fillPath()
            ctx.saveGState()
            ctx.addPath(leg)
            ctx.clip()
            oval(-14, -9, 30, 21, far && kind == .ink ? coat.shadow : sock)
            ctx.restoreGState()
            stroke(leg, outline, 1.65)
            stroke(
                curve {
                    $0.m(6, 0)
                    $0.q(8, 1, 8, 3)
                }, outline, 1)
            ctx.restoreGState()
            return
        }
        shape(sock, edge: 1.8) {
            $0.m(-10, -6)
            $0.c(-11, -14, -6, -20, 1, -20)
            $0.q(7, -21, 9, -10)
            $0.q(16, -3, 11, 2)
            $0.q(8, 6, 3, 5)
            $0.q(-13, 7, -10, -6)
            $0.closeSubpath()
        }
        stroke(
            curve {
                $0.m(2, 1)
                $0.q(4, 1, 4, 4)
                $0.m(7, 0)
                $0.q(9, 1, 9, 3)
            }, outline, 1)
        if lift > 0.5 {
            ctx.setAlpha(min(1, (lift - 0.5) * 2))
            oval(-4, -10, 8, 6, coat.ear)
            oval(-5, -14, 3.1, 3.4, coat.ear)
            oval(0, -15, 3, 3.5, coat.ear)
            oval(4, -13, 2.9, 3.1, coat.ear)
        }
        ctx.restoreGState()
    }
}
private func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
    CGRect(x: x, y: y, width: width, height: height)
}

private func curve(_ draw: (CGMutablePath) -> Void) -> CGPath {
    let path = CGMutablePath()
    draw(path)
    return path
}

extension CGMutablePath {
    fileprivate func m(_ x: CGFloat, _ y: CGFloat) {
        move(to: CGPoint(x: x, y: y))
    }

    fileprivate func l(_ x: CGFloat, _ y: CGFloat) {
        addLine(to: CGPoint(x: x, y: y))
    }

    fileprivate func q(_ controlX: CGFloat, _ controlY: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: controlX, y: controlY))
    }

    fileprivate func c(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: x1, y: y1), control2: CGPoint(x: x2, y: y2))
    }
}
