import CoreGraphics
import Foundation

enum CatKind: CaseIterable {
    case ginger
    case ink

    var title: String {
        switch self {
        case .ginger: "橘灯"
        case .ink: "墨团"
        }
    }

    var other: CatKind {
        switch self {
        case .ginger: .ink
        case .ink: .ginger
        }
    }
}

enum CatMood {
    case calm
    case focused
    case curious
    case grumpy
    case hissing
    case happy
    case sleepy
}

struct CatPose {
    var lean: CGFloat = 0
    var squash: CGFloat = 0
    var walk: CGFloat = 0
    var tail: CGFloat = 0
    var blink: CGFloat = 0
    var leftPaw: CGFloat = 0
    var rightPaw: CGFloat = 0
    var reach: CGFloat = 0
    var mood: CatMood = .calm
}

func drawCat(
    _ context: CGContext,
    kind: CatKind,
    at anchor: CGPoint,
    facing: CGFloat = 1,
    pose: CatPose
) {
    let artist = CatDrawing(context, kind: kind, pose: pose)
    context.saveGState()
    context.translateBy(x: anchor.x, y: anchor.y)
    artist.ellipse(box(-37, -7, 76, 12), color(0x38232a, alpha: 0.19))
    context.scaleBy(x: facing < 0 ? -1 : 1, y: 1)
    context.rotate(by: pose.lean)
    context.scaleBy(x: 1 + pose.squash * 0.46, y: 1 - pose.squash)
    artist.draw()
    context.restoreGState()
}

private struct CatCoat {
    let line: CGColor
    let fur: CGColor
    let litFur: CGColor
    let darkFur: CGColor
    let marks: CGColor
    let muzzle: CGColor
    let insideEar: CGColor
    let cheek: CGColor
    let accessory: CGColor
    let accessoryShadow: CGColor
    let eye: CGColor

    init(_ kind: CatKind) {
        switch kind {
        case .ginger:
            line = color(0x543032)
            fur = color(0xe99158)
            litFur = color(0xffc987)
            darkFur = color(0xc66544)
            marks = color(0xa8513a, alpha: 0.73)
            muzzle = color(0xffe7bf)
            insideEar = color(0xe99287)
            cheek = color(0xdc726e, alpha: 0.55)
            accessory = color(0x76a89b)
            accessoryShadow = color(0x3d756d)
            eye = color(0x77462e)
        case .ink:
            line = color(0x282b3d)
            fur = color(0x62718d)
            litFur = color(0x899ab1)
            darkFur = color(0x414758)
            marks = color(0x394257, alpha: 0.58)
            muzzle = color(0xd8e2e4)
            insideEar = color(0xba8295)
            cheek = color(0xe295a8, alpha: 0.54)
            accessory = color(0xe5a27c)
            accessoryShadow = color(0xa8544d)
            eye = color(0x323447)
        }
    }
}

private struct CatDrawing {
    let context: CGContext
    let kind: CatKind
    let pose: CatPose
    let coat: CatCoat

    init(_ context: CGContext, kind: CatKind, pose: CatPose) {
        self.context = context
        self.kind = kind
        self.pose = pose
        self.coat = CatCoat(kind)
    }

    func draw() {
        let step = sin(pose.walk) * 4
        let bounce = pose.walk == 0 ? 0 : 2 * abs(cos(pose.walk))
        drawTail()
        drawHaunch(step: step)

        context.saveGState()
        context.translateBy(x: 0, y: -bounce)
        drawBody()
        drawScarf()
        drawHead()
        drawPaw(at: -22, elevation: pose.leftPaw, step: step, mirrored: true)
        drawPaw(at: 22, elevation: pose.rightPaw, step: -step, mirrored: false, reach: pose.reach)
        context.restoreGState()
    }

    func drawTail() {
        context.saveGState()
        context.translateBy(x: -24, y: -12)
        context.rotate(by: pose.tail * 0.28)
        if pose.mood == .hissing {
            context.rotate(by: 0.19)
            context.scaleBy(x: 1.17, y: 1.13)
        }
        let tail = curve {
            $0.m(1, -1)
            $0.c(-13, 5, -30, 1, -38, -11)
            if pose.mood == .hissing {
                $0.q(-47, -20, -42, -23)
                $0.l(-46, -27)
                $0.l(-42, -29)
                $0.q(-43, -37, -36, -41)
                $0.q(-28, -45, -25, -37)
                $0.l(-27, -34)
                $0.l(-24, -32)
                $0.l(-28, -30)
            } else {
                $0.c(-44, -21, -42, -36, -34, -39)
                $0.c(-28, -42, -25, -37, -27, -31)
            }
            $0.c(-30, -23, -22, -13, -12, -15)
            $0.c(-7, -16, -6, -20, -2, -18)
            $0.c(4, -15, 6, -6, 1, -1)
            $0.closeSubpath()
        }
        colored(tail, coat.darkFur)
        context.saveGState()
        context.addPath(tail)
        context.clip()
        switch kind {
        case .ginger:
            line(coat.marks, width: 3.5) {
                $0.m(-43, -25)
                $0.q(-34, -21, -27, -27)
                $0.m(-38, -12)
                $0.q(-31, -13, -28, -19)
                $0.m(-27, -4)
                $0.q(-21, -9, -22, -16)
            }
        case .ink:
            colored(curve {
                $0.m(-47, -41)
                $0.l(-24, -43)
                $0.l(-23, -32)
                $0.q(-32, -26, -44, -30)
                $0.closeSubpath()
            }, coat.litFur, outline: false)
        }
        context.restoreGState()
        context.restoreGState()
    }

    func drawHaunch(step: CGFloat) {
        outlinedEllipse(box(-32, -16 + step * 0.4, 23, 16), coat.darkFur)
        outlinedEllipse(box(11, -16 - step * 0.4, 23, 16), coat.darkFur)
    }

    func drawBody() {
        let body = curve {
            $0.m(-18, -61)
            if pose.mood == .hissing {
                $0.c(-36, -58, -41, -44, -36, -35)
                $0.l(-38, -30)
                $0.l(-34, -29)
                $0.q(-36, -25, -32, -20)
            } else {
                $0.c(-31, -55, -35, -36, -32, -20)
            }
            $0.c(-29, -5, -12, -1, 2, -2)
            $0.c(22, 0, 35, -9, 34, -22)
            if pose.mood == .hissing {
                $0.q(40, -39, 33, -49)
                $0.q(29, -58, 20, -61)
            } else {
                $0.c(36, -39, 26, -55, 20, -61)
            }
            $0.closeSubpath()
        }
        shaded(body, lit: coat.fur, dark: coat.darkFur, top: -62, bottom: 3)
        let bib = curve {
            $0.m(-18, -50)
            $0.c(-24, -42, -21, -22, -11, -15)
            $0.l(-7, -15)
            $0.l(-6, -12)
            $0.l(1, -15)
            $0.c(13, -15, 23, -27, 22, -45)
            $0.l(15, -54)
            $0.closeSubpath()
        }
        colored(bib, coat.muzzle, outline: false)
        if kind == .ginger {
            line(coat.marks, width: 2.5) {
                $0.m(-32, -33)
                $0.q(-27, -29, -23, -30)
                $0.m(-32, -26)
                $0.q(-27, -23, -22, -23)
                $0.m(28, -37)
                $0.q(29, -32, 33, -32)
            }
        }
    }

    func drawScarf() {
        switch kind {
        case .ginger:
            colored(curve {
                $0.m(-20, -52)
                $0.q(-2, -42, 23, -51)
                $0.l(25, -46)
                $0.q(7, -35, -16, -41)
                $0.l(-20, -35)
                $0.l(-27, -34)
                $0.l(-26, -41)
                $0.l(-33, -43)
                $0.l(-26, -48)
                $0.closeSubpath()
            }, coat.accessory, width: 1.8)
            line(coat.accessoryShadow, width: 1.3) {
                $0.m(-24, -42)
                $0.l(-19, -45)
                $0.q(0, -40, 19, -47)
            }
        case .ink:
            colored(curve {
                $0.m(-19, -49)
                $0.q(3, -42, 24, -49)
                $0.l(21, -39)
                $0.q(15, -33, 5, -29)
                $0.q(-5, -30, -14, -38)
                $0.closeSubpath()
            }, coat.accessory, width: 1.8)
            line(coat.accessoryShadow, width: 1.1) {
                $0.m(-10, -40)
                $0.q(6, -36, 18, -43)
                $0.m(3, -35)
                $0.l(6, -33)
            }
        }
    }

    func drawHead() {
        let head = curve {
            $0.m(-39, -80)
            if pose.mood == .hissing {
                $0.c(-46, -84, -50, -91, -50, -96)
                $0.c(-46, -99, -36, -98, -29, -93)
                $0.c(-15, -102, 13, -104, 30, -94)
                $0.c(36, -98, 48, -101, 51, -98)
                $0.c(51, -93, 46, -85, 41, -81)
            } else if kind == .ginger {
                $0.c(-44, -90, -47, -104, -42, -109)
                $0.c(-39, -111, -26, -106, -19, -96)
                $0.c(-7, -101, 8, -102, 19, -98)
                $0.c(26, -105, 38, -111, 43, -107)
                $0.c(46, -103, 44, -92, 40, -82)
            } else {
                $0.c(-44, -92, -43, -112, -37, -114)
                $0.c(-32, -115, -21, -103, -16, -98)
                $0.c(-5, -102, 10, -102, 20, -97)
                $0.c(27, -105, 32, -113, 39, -113)
                $0.c(45, -112, 46, -94, 42, -83)
            }
            $0.c(46, -77, 50, -69, 47, -61)
            $0.l(49, -58)
            $0.l(44, -57)
            $0.c(40, -47, 26, -43, 7, -42)
            $0.c(-13, -41, -32, -44, -39, -52)
            $0.l(-46, -53)
            $0.l(-44, -57)
            $0.l(-48, -60)
            $0.l(-44, -63)
            $0.c(-46, -70, -44, -75, -39, -80)
            $0.closeSubpath()
        }
        shaded(head, lit: coat.litFur, dark: coat.fur, top: -115, bottom: -43)
        drawEars()
        drawHeadMarkings(clippedTo: head)
        drawFace()
    }

    func drawEars() {
        if pose.mood == .hissing {
            colored(curve {
                $0.m(-45, -94)
                $0.q(-41, -97, -33, -92)
                $0.l(-39, -87)
                $0.q(-43, -89, -45, -94)
                $0.closeSubpath()
                $0.m(34, -93)
                $0.q(42, -98, 47, -96)
                $0.q(45, -91, 41, -88)
                $0.closeSubpath()
            }, coat.insideEar, outline: false)
            return
        }
        colored(curve {
            $0.m(-38, -102)
            $0.q(-37, -105, -27, -98)
            $0.l(-23, -94)
            $0.q(-32, -91, -35, -87)
            $0.q(-38, -93, -38, -102)
            $0.closeSubpath()
        }, coat.insideEar, outline: false)
        colored(curve {
            $0.m(25, -94)
            $0.q(32, -103, 39, -104)
            $0.q(42, -102, 38, -89)
            $0.q(34, -91, 25, -94)
            $0.closeSubpath()
        }, coat.insideEar, outline: false)
        line(coat.line.copy(alpha: 0.24) ?? coat.line, width: 1.2) {
            $0.m(-34, -98)
            $0.q(-28, -96, -27, -94)
            $0.m(37, -100)
            $0.q(36, -96, 33, -94)
        }
    }

    func drawHeadMarkings(clippedTo head: CGPath) {
        context.saveGState()
        context.addPath(head)
        context.clip()
        if kind == .ginger {
            colored(curve {
                $0.m(-12, -101)
                $0.q(-7, -93, -5, -87)
                $0.q(-10, -88, -17, -99)
                $0.closeSubpath()
                $0.m(-1, -103)
                $0.q(3, -91, 7, -86)
                $0.q(10, -89, 8, -102)
                $0.closeSubpath()
                $0.m(17, -101)
                $0.q(15, -94, 16, -89)
                $0.q(21, -91, 25, -99)
                $0.closeSubpath()
                $0.m(-47, -77)
                $0.q(-39, -76, -34, -71)
                $0.q(-41, -68, -49, -72)
                $0.closeSubpath()
                $0.m(-47, -65)
                $0.q(-40, -65, -34, -62)
                $0.q(-40, -59, -49, -60)
                $0.closeSubpath()
                $0.m(44, -78)
                $0.q(37, -76, 34, -71)
                $0.q(42, -71, 49, -75)
                $0.closeSubpath()
            }, coat.marks, outline: false)
            colored(curve {
                $0.m(-21, -54)
                $0.c(-15, -63, -3, -64, 5, -60)
                $0.c(12, -65, 26, -62, 31, -54)
                $0.q(32, -44, 23, -40)
                $0.l(-17, -40)
                $0.q(-29, -45, -21, -54)
                $0.closeSubpath()
            }, coat.muzzle, outline: false)
        } else {
            colored(curve {
                $0.m(-43, -79)
                $0.c(-32, -86, -21, -86, -12, -80)
                $0.q(-6, -77, 0, -80)
                $0.c(7, -86, 16, -87, 23, -85)
                $0.c(36, -83, 46, -73, 49, -63)
                $0.l(40, -62)
                $0.q(32, -73, 25, -70)
                $0.q(12, -67, 11, -59)
                $0.q(3, -65, -1, -65)
                $0.q(-8, -74, -16, -72)
                $0.q(-33, -68, -40, -60)
                $0.l(-51, -60)
                $0.closeSubpath()
            }, coat.marks, outline: false)
            colored(curve {
                $0.m(-29, -57)
                $0.q(-22, -62, -13, -61)
                $0.q(-5, -60, -2, -66)
                $0.q(0, -70, 4, -72)
                $0.q(7, -74, 9, -67)
                $0.q(11, -63, 16, -62)
                $0.q(32, -62, 38, -54)
                $0.q(37, -46, 28, -40)
                $0.l(-22, -40)
                $0.q(-34, -46, -29, -57)
                $0.closeSubpath()
            }, coat.muzzle, outline: false)
        }
        context.restoreGState()
    }

    func drawFace() {
        let eyesY: CGFloat = -69
        drawEye(at: -15, y: eyesY, index: -1)
        drawEye(at: 23, y: eyesY - 1, index: 1)
        ellipse(box(-30, -62, 12, 6), coat.cheek)
        ellipse(box(27, -63, 11, 6), coat.cheek)
        colored(curve {
            $0.m(1, -60)
            $0.q(6, -62, 10, -60)
            $0.q(11, -58, 6, -55)
            $0.q(2, -56, 1, -60)
            $0.closeSubpath()
        }, color(0xb56769), width: 1.15)
        drawMouth()
        line(coat.line.copy(alpha: 0.63) ?? coat.line, width: 1.1) {
            $0.m(-23, -55)
            $0.q(-32, -57, -41, -56)
            $0.m(-24, -52)
            $0.q(-32, -52, -39, -49)
            $0.m(28, -55)
            $0.q(36, -58, 44, -58)
            $0.m(28, -52)
            $0.q(35, -53, 42, -51)
        }
    }

    func drawEye(at x: CGFloat, y: CGFloat, index: CGFloat) {
        if pose.mood == .hissing {
            let outer = x + index * 6
            let inner = x - index * 5
            let eye = curve {
                $0.m(outer, y - 5.5)
                $0.q(x, y - 2.4, inner, y + 0.5)
                $0.q(x, y + 5.3, outer, y - 5.5)
                $0.closeSubpath()
            }
            let iris = kind == .ginger ? color(0xffe59c) : color(0xcfe795)
            colored(eye, iris, width: 1.25)
            context.saveGState()
            context.addPath(eye)
            context.clip()
            ellipse(box(x - 1.15, y - 4, 2.25, 7.2), coat.line)
            context.restoreGState()
            line(coat.line, width: 2) {
                $0.m(outer, y - 8.5)
                $0.q(x, y - 5.8, inner, y - 3.6)
            }
            return
        }
        if pose.mood == .happy || pose.mood == .sleepy || pose.blink > 0.82 {
            let arch: CGFloat = pose.mood == .happy ? -8 : 4
            line(coat.line, width: 2) {
                $0.m(x - 5, y)
                $0.q(x, y + arch, x + 5, y - 1)
            }
        } else {
            let height: CGFloat
            switch pose.mood {
            case .curious: height = index > 0 ? 13 : 10
            case .focused, .grumpy: height = 8
            default: height = 11
            }
            let open = max(2, height * (1 - pose.blink))
            let eye = box(x - 3.8, y - open * 0.61, 7.6, open)
            ellipse(eye, coat.line)
            if open > 5 {
                ellipse(box(x - 1.5, eye.maxY - 3.6, 4, 2.7), coat.eye)
                ellipse(box(x - 1.6, eye.minY + 1.15, 2.4, 2.4), color(0xfff4d7))
            }
        }
        if pose.mood == .grumpy || pose.mood == .curious || pose.mood == .focused {
            let angle: CGFloat = pose.mood == .grumpy ? 2.5 : -1.2
            let browY = y - (pose.mood == .curious ? 11 : 8)
            line(coat.line, width: 1.55) {
                $0.m(x - 4, browY + index * angle)
                $0.q(x, browY - 1, x + 4, browY - index * angle)
            }
        }
    }

    func drawMouth() {
        switch pose.mood {
        case .hissing:
            let mouth = curve {
                $0.m(-7, -54)
                $0.q(-4, -56, 5, -54)
                $0.q(13, -57, 19, -54)
                $0.q(18, -46, 10, -45)
                $0.q(-3, -43, -7, -54)
                $0.closeSubpath()
            }
            colored(mouth, coat.line, outline: false)
            colored(curve {
                $0.m(-1, -53)
                $0.l(3, -53)
                $0.q(2, -50, 1, -49)
                $0.closeSubpath()
                $0.m(11, -53.5)
                $0.l(15, -54)
                $0.q(14, -51, 13, -49)
                $0.closeSubpath()
            }, color(0xfff5dc), outline: false)
            ellipse(box(3, -49.4, 8, 2.8), color(0xd87981))
        case .happy:
            colored(curve {
                $0.m(-1, -54)
                $0.q(5, -51, 12, -55)
                $0.q(12, -48, 5, -47)
                $0.q(0, -48, -1, -54)
                $0.closeSubpath()
            }, coat.line, outline: false)
            ellipse(box(3, -51, 6, 2.7), color(0xe68c87))
        case .sleepy, .curious:
            let large = pose.mood == .sleepy
            let width: CGFloat = large ? 9 : 5
            let height: CGFloat = large ? 6.5 : 4.5
            ellipse(box(6 - width / 2, -54, width, height), coat.line)
            if large {
                ellipse(box(4, -51, 4.5, 2.5), color(0xd48f83))
            }
        default:
            line(coat.line, width: 1.45) {
                $0.m(6, -55)
                $0.q(4, -50, 0, -51.5)
                $0.m(6, -55)
                $0.q(9, -51, 13, -52)
            }
        }
    }

    func drawPaw(at x: CGFloat, elevation: CGFloat, step: CGFloat, mirrored: Bool, reach: CGFloat = 0) {
        let lift = max(0, min(1, elevation))
        let extensionAmount = max(0, min(1, reach))
        let pawX = x + step * 0.65 + 15 * extensionAmount
        let pawY = -4 - lift * 16 - abs(step) * 0.5 - 9 * extensionAmount
        if extensionAmount > 0 {
            let shoulderX = x - 9
            let shoulderY: CGFloat = -31
            let wristX = pawX - 7
            let wristY = pawY - 2
            let arm = curve {
                $0.m(shoulderX - 2, shoulderY - 6)
                $0.q(shoulderX + 5, shoulderY - 10, wristX, wristY - 5)
                $0.q(wristX + 6, wristY - 2, wristX + 2, wristY + 5)
                $0.q(shoulderX + 4, shoulderY + 7, shoulderX - 2, shoulderY + 5)
                $0.q(shoulderX - 7, shoulderY, shoulderX - 2, shoulderY - 6)
                $0.closeSubpath()
            }
            shaded(arm, lit: coat.fur, dark: coat.darkFur, top: shoulderY - 10, bottom: shoulderY + 8, width: 1.75)
        }
        context.saveGState()
        context.translateBy(x: pawX, y: pawY)
        let rotation = (mirrored ? -1 : 1) * (0.05 + 0.18 * lift)
        context.rotate(by: rotation - extensionAmount * 1.05)
        let paw = curve {
            $0.m(-10, 1)
            $0.c(-14, -1, -14, -6, -10, -14)
            $0.c(-7, -20, -2, -23, 3, -21)
            $0.c(9, -18, 12, -11, 12, -4)
            $0.q(12, 1, 9, 2)
            $0.q(-1, 6, -10, 1)
            $0.closeSubpath()
        }
        shaded(paw, lit: coat.fur, dark: coat.muzzle, top: -19, bottom: 4, width: 1.8)
        let toes = coat.line.copy(alpha: 0.63) ?? coat.line
        line(toes, width: 1) {
            $0.m(-5, -2)
            $0.q(-5.5, 0.6, -4, 2)
            $0.m(2, -1.6)
            $0.q(1, 0.5, 2, 2.6)
        }
        context.restoreGState()
    }

    func shaded(
        _ path: CGPath,
        lit: CGColor,
        dark: CGColor,
        top: CGFloat,
        bottom: CGFloat,
        width: CGFloat = 2.35
    ) {
        context.saveGState()
        context.addPath(path)
        context.clip()
        let stops = [lit, dark] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: stops, locations: [0, 1]) {
            context.drawLinearGradient(
                gradient,
                start: CGPoint(x: -15, y: top),
                end: CGPoint(x: 12, y: bottom),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        } else {
            context.setFillColor(lit)
            context.fill(path.boundingBoxOfPath)
        }
        context.restoreGState()
        stroke(path, coat.line, width)
    }

    func outlinedEllipse(_ rect: CGRect, _ fill: CGColor) {
        colored(CGPath(ellipseIn: rect, transform: nil), fill, width: 1.7)
    }

    func ellipse(_ rect: CGRect, _ fill: CGColor) {
        context.setFillColor(fill)
        context.fillEllipse(in: rect)
    }

    func colored(_ path: CGPath, _ fill: CGColor, outline: Bool = true, width: CGFloat = 2.2) {
        context.addPath(path)
        context.setFillColor(fill)
        context.fillPath()
        if outline {
            stroke(path, coat.line, width)
        }
    }

    func line(_ color: CGColor, width: CGFloat, draw: (CGMutablePath) -> Void) {
        stroke(curve(draw), color, width)
    }

    func stroke(_ path: CGPath, _ ink: CGColor, _ width: CGFloat) {
        context.addPath(path)
        context.setStrokeColor(ink)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.setLineWidth(width)
        context.strokePath()
    }
}

private func color(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
    CGColor(
        red: CGFloat((hex >> 16) & 255) / 255,
        green: CGFloat((hex >> 8) & 255) / 255,
        blue: CGFloat(hex & 255) / 255,
        alpha: alpha
    )
}

private func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
    CGRect(x: x, y: y, width: width, height: height)
}

private func curve(_ draw: (CGMutablePath) -> Void) -> CGPath {
    let path = CGMutablePath()
    draw(path)
    return path
}

private extension CGMutablePath {
    func m(_ x: CGFloat, _ y: CGFloat) {
        move(to: CGPoint(x: x, y: y))
    }

    func l(_ x: CGFloat, _ y: CGFloat) {
        addLine(to: CGPoint(x: x, y: y))
    }

    func q(_ controlX: CGFloat, _ controlY: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: controlX, y: controlY))
    }

    func c(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: x1, y: y1), control2: CGPoint(x: x2, y: y2))
    }
}
