import CoreGraphics
import Foundation

private func pigment(_ rgb: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: alpha)
}

private func oval(_ ctx: CGContext, _ rect: CGRect, _ rgb: UInt32, _ alpha: CGFloat = 1) {
    ctx.setFillColor(pigment(rgb, alpha))
    ctx.fillEllipse(in: rect)
}

private func rounded(_ ctx: CGContext, _ rect: CGRect, _ radius: CGFloat, _ rgb: UInt32,
                     _ alpha: CGFloat = 1) {
    ctx.setFillColor(pigment(rgb, alpha))
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    ctx.fillPath()
}

private func ink(_ ctx: CGContext, _ color: UInt32, _ width: CGFloat,
                 alpha: CGFloat = 1, path: (CGContext) -> Void) {
    ctx.beginPath()
    path(ctx)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.setLineWidth(width)
    ctx.setStrokeColor(pigment(color, alpha))
    ctx.strokePath()
}

private func fill(_ ctx: CGContext, _ rgb: UInt32, path: (CGContext) -> Void) {
    ctx.beginPath()
    path(ctx)
    ctx.closePath()
    ctx.setFillColor(pigment(rgb))
    ctx.fillPath()
}

private func shine(_ ctx: CGContext, at point: CGPoint, radius: CGFloat, opacity: CGFloat) {
    guard radius > 0, opacity > 0 else { return }
    let x = point.x
    let y = point.y
    ctx.beginPath()
    ctx.move(to: CGPoint(x: x, y: y - radius))
    ctx.addQuadCurve(to: CGPoint(x: x + radius, y: y), control: CGPoint(x: x + 0.1, y: y - 1.6))
    ctx.addQuadCurve(to: CGPoint(x: x, y: y + radius), control: CGPoint(x: x + 1.6, y: y + 0.1))
    ctx.addQuadCurve(to: CGPoint(x: x - radius, y: y), control: CGPoint(x: x - 0.1, y: y + 1.6))
    ctx.addQuadCurve(to: CGPoint(x: x, y: y - radius), control: CGPoint(x: x - 1.6, y: y - 0.1))
    ctx.closePath()
    ctx.setFillColor(pigment(0xFFD87B, opacity))
    ctx.fillPath()
}

private func drawLamp(_ ctx: CGContext) {
    // A silhouette with a mint enamel shade and a warm rim.
    if let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                             colors: [pigment(0xFFDA98, 0.23), pigment(0xFFC57A, 0)] as CFArray,
                             locations: [0, 1]) {
        ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 316, y: 113), startRadius: 7,
                               endCenter: CGPoint(x: 304, y: 132), endRadius: 57, options: [])
    }

    oval(ctx, CGRect(x: 309, y: 155, width: 31, height: 7), 0x30403D, 0.53)
    rounded(ctx, CGRect(x: 312, y: 151, width: 28, height: 8), 3.5, 0x425B51)
    ink(ctx, 0x334641, 5) { p in
        p.move(to: CGPoint(x: 327, y: 151))
        p.addCurve(to: CGPoint(x: 311, y: 85), control1: CGPoint(x: 334, y: 102),
                   control2: CGPoint(x: 334, y: 77))
    }
    ink(ctx, 0x83A393, 1.6) { p in
        p.move(to: CGPoint(x: 326, y: 150))
        p.addCurve(to: CGPoint(x: 312, y: 85), control1: CGPoint(x: 332, y: 106),
                   control2: CGPoint(x: 333, y: 82))
    }
    oval(ctx, CGRect(x: 299, y: 102, width: 27, height: 10), 0xF5BC67)
    oval(ctx, CGRect(x: 307, y: 104, width: 11, height: 5), 0xFFEABD)
    fill(ctx, 0x405E53) { p in
        p.move(to: CGPoint(x: 293, y: 104))
        p.addQuadCurve(to: CGPoint(x: 305, y: 82), control: CGPoint(x: 297, y: 85))
        p.addQuadCurve(to: CGPoint(x: 324, y: 84), control: CGPoint(x: 313, y: 78))
        p.addQuadCurve(to: CGPoint(x: 329, y: 104), control: CGPoint(x: 327, y: 89))
        p.addQuadCurve(to: CGPoint(x: 293, y: 104), control: CGPoint(x: 313, y: 111))
    }
    ink(ctx, 0xA5BD98, 1.8) { p in
        p.move(to: CGPoint(x: 299, y: 98))
        p.addQuadCurve(to: CGPoint(x: 320, y: 84), control: CGPoint(x: 308, y: 82))
    }
}

private func drawDesktop(_ ctx: CGContext) {
    oval(ctx, CGRect(x: 68, y: 207, width: 266, height: 22), 0x1C1820, 0.10)
    oval(ctx, CGRect(x: 83, y: 213, width: 234, height: 11), 0x1C1820, 0.14)

    rounded(ctx, CGRect(x: 93, y: 182, width: 18, height: 34), 5, 0x4D3939)
    rounded(ctx, CGRect(x: 97, y: 185, width: 9, height: 28), 3, 0x89594A)
    rounded(ctx, CGRect(x: 289, y: 182, width: 18, height: 34), 5, 0x4D3939)
    rounded(ctx, CGRect(x: 293, y: 185, width: 8, height: 28), 3, 0x89594A)

    rounded(ctx, CGRect(x: 75, y: 169, width: 250, height: 36), 10, 0x543A39)
    rounded(ctx, CGRect(x: 77, y: 172, width: 246, height: 28), 8, 0xAA7354)
    fill(ctx, 0x6B483F) { p in
        p.move(to: CGPoint(x: 77, y: 188))
        p.addQuadCurve(to: CGPoint(x: 93, y: 199), control: CGPoint(x: 79, y: 199))
        p.addLine(to: CGPoint(x: 310, y: 199))
        p.addQuadCurve(to: CGPoint(x: 323, y: 188), control: CGPoint(x: 322, y: 199))
    }

    fill(ctx, 0xBD8560) { p in
        p.move(to: CGPoint(x: 78, y: 183))
        p.addLine(to: CGPoint(x: 91, y: 159))
        p.addQuadCurve(to: CGPoint(x: 101, y: 153), control: CGPoint(x: 95, y: 153))
        p.addLine(to: CGPoint(x: 302, y: 153))
        p.addQuadCurve(to: CGPoint(x: 311, y: 159), control: CGPoint(x: 308, y: 153))
        p.addLine(to: CGPoint(x: 322, y: 181))
        p.addQuadCurve(to: CGPoint(x: 314, y: 190), control: CGPoint(x: 326, y: 189))
        p.addLine(to: CGPoint(x: 88, y: 190))
        p.addQuadCurve(to: CGPoint(x: 78, y: 183), control: CGPoint(x: 76, y: 190))
    }
    fill(ctx, 0xD8A77B) { p in
        p.move(to: CGPoint(x: 83, y: 181))
        p.addLine(to: CGPoint(x: 95, y: 159))
        p.addLine(to: CGPoint(x: 307, y: 159))
        p.addLine(to: CGPoint(x: 318, y: 181))
        p.addQuadCurve(to: CGPoint(x: 311, y: 186), control: CGPoint(x: 321, y: 185))
        p.addLine(to: CGPoint(x: 88, y: 186))
        p.addQuadCurve(to: CGPoint(x: 83, y: 181), control: CGPoint(x: 81, y: 186))
    }
    // A small baize writing mat and a brass drawer pull keep the desk legible at 1×.
    rounded(ctx, CGRect(x: 136, y: 158, width: 158, height: 25), 8, 0xAA7956)
    rounded(ctx, CGRect(x: 136, y: 157, width: 158, height: 24), 8, 0x69867A)
    rounded(ctx, CGRect(x: 139, y: 159, width: 152, height: 20), 6, 0x87A295)
    rounded(ctx, CGRect(x: 161, y: 191, width: 78, height: 11), 4, 0x67483F)
    rounded(ctx, CGRect(x: 162, y: 192, width: 76, height: 8), 3, 0xA27555)
    rounded(ctx, CGRect(x: 192, y: 193, width: 17, height: 4), 2, 0x61483A)
    rounded(ctx, CGRect(x: 193, y: 193, width: 15, height: 2.3), 1.2, 0xE3BD7E)
    ink(ctx, 0xFFF0C9, 1.15, alpha: 0.57) { p in
        p.move(to: CGPoint(x: 89, y: 188))
        p.addQuadCurve(to: CGPoint(x: 314, y: 188), control: CGPoint(x: 205, y: 188.8))
    }
    ink(ctx, 0xE3B188, 1, alpha: 0.52) { p in
        p.move(to: CGPoint(x: 107, y: 194))
        p.addQuadCurve(to: CGPoint(x: 166, y: 194), control: CGPoint(x: 132, y: 196))
        p.move(to: CGPoint(x: 239, y: 196))
        p.addQuadCurve(to: CGPoint(x: 300, y: 194), control: CGPoint(x: 271, y: 196.2))
    }
}

private func drawEquipment(_ ctx: CGContext, frame: StageFrame) {
    rounded(ctx, CGRect(x: 145, y: 165, width: 119, height: 17), 5, 0x9A7059, 0.78)
    rounded(ctx, CGRect(x: 148, y: 162, width: 112, height: 17), 4, 0x464A48)
    rounded(ctx, CGRect(x: 150, y: 163, width: 108, height: 13), 3, 0x74796A)
    for row in 0 ..< 3 {
        let y = 164 + CGFloat(row) * 3.7
        for column in 0 ..< 15 {
            if row == 2 && (4 ... 9).contains(column) { continue }
            let x = 153 + CGFloat(column) * 6.9
            let color: UInt32 = column == 0 || column == 14 ? 0xA3AE89 : 0xE7DAC0
            let strength = column < 7 ? frame.leftKey : frame.rightKey
            let pressed = strength > 0.15 && row == 1 && (column == 4 || column == 11)
            rounded(ctx, CGRect(x: x, y: y + (pressed ? strength : 0), width: 5.4, height: 2.65),
                    0.75, pressed ? 0xF8B773 : color)
        }
    }
    rounded(ctx, CGRect(x: 180.5, y: 171.4, width: 40, height: 2.65), 0.8, 0xE3B778)
    rounded(ctx, CGRect(x: 269, y: 164, width: 23, height: 16), 4, 0x8D785F)
    oval(ctx, CGRect(x: 273, y: 164, width: 16, height: 14), 0xAF825D)
    rounded(ctx, CGRect(x: 275, y: 162, width: 12, height: 14), 5.5, 0xEFE3C5)
    ink(ctx, 0xA89B87, 0.8) { p in
        p.move(to: CGPoint(x: 281, y: 163))
        p.addLine(to: CGPoint(x: 281, y: 166.9))
    }

    // A small coffee cup has steam independent of the keyboard, so the scene breathes at rest.
    ctx.saveGState()
    ctx.translateBy(x: -10, y: 0)
    oval(ctx, CGRect(x: 106, y: 173, width: 26, height: 6), 0x915D4A, 0.6)
    ink(ctx, 0x984B41, 2.4) { p in
        p.addEllipse(in: CGRect(x: 115, y: 157, width: 16, height: 11))
    }
    fill(ctx, 0xB95746) { p in
        p.move(to: CGPoint(x: 105, y: 155))
        p.addLine(to: CGPoint(x: 122, y: 155))
        p.addLine(to: CGPoint(x: 120, y: 171))
        p.addQuadCurve(to: CGPoint(x: 108, y: 172), control: CGPoint(x: 115, y: 175))
    }
    ink(ctx, 0xF59A73, 1.3) { p in
        p.move(to: CGPoint(x: 108, y: 158))
        p.addLine(to: CGPoint(x: 110, y: 168))
    }
    oval(ctx, CGRect(x: 105, y: 152, width: 17.5, height: 7), 0xF3CAA1)
    oval(ctx, CGRect(x: 107, y: 153.3, width: 13.5, height: 3.6), 0x633F39)
    for index in 0 ..< 2 {
        let phase = (frame.steam / 3 + CGFloat(index) * 0.5).truncatingRemainder(dividingBy: 1)
        let y = 149 - phase * 24
        let x = 112 + CGFloat(index) * 4 + sin(phase * .pi * 2) * 3
        ink(ctx, 0xFAE0B3, 1.4, alpha: 0.64 * sin(phase * .pi)) { p in
            p.move(to: CGPoint(x: x, y: y))
            p.addCurve(to: CGPoint(x: x + 1, y: y - 8), control1: CGPoint(x: x + 7, y: y - 3),
                       control2: CGPoint(x: x - 4, y: y - 5))
        }
    }

    ctx.restoreGState()
    oval(ctx, CGRect(x: 118, y: 174, width: 23, height: 4.5), 0x9A765A)
    oval(ctx, CGRect(x: 117, y: 171, width: 23, height: 6), 0xF8EACD)
    drawBiscuit(ctx, at: CGPoint(x: 129, y: 171), rotation: -0.16, scale: 0.86)
    // Brass bell, also the handover control.
    oval(ctx, CGRect(x: 298, y: 173, width: 18, height: 5), 0x8C5A43, 0.6)
    ctx.saveGState()
    ctx.translateBy(x: 307, y: 173)
    ctx.rotate(by: frame.bell * 0.29)
    rounded(ctx, CGRect(x: -8, y: -1, width: 16, height: 3.8), 1.8, 0x67493C)
    fill(ctx, 0xC69045) { p in
        p.move(to: CGPoint(x: -8, y: -1))
        p.addQuadCurve(to: CGPoint(x: 0, y: -11), control: CGPoint(x: -7, y: -10))
        p.addQuadCurve(to: CGPoint(x: 8, y: -1), control: CGPoint(x: 7, y: -10))
    }
    ink(ctx, 0xFFE3A3, 1.3) { p in
        p.move(to: CGPoint(x: -5, y: -4))
        p.addQuadCurve(to: CGPoint(x: -1, y: -9), control: CGPoint(x: -4, y: -8))
    }
    oval(ctx, CGRect(x: -2, y: -13, width: 4, height: 4), 0x7F5938)
    oval(ctx, CGRect(x: -1.2, y: -12.6, width: 2.3, height: 1.7), 0xE8BC71)
    ctx.restoreGState()
}

private func drawBiscuit(_ ctx: CGContext, at point: CGPoint, rotation: CGFloat, scale: CGFloat) {
    ctx.saveGState()
    ctx.translateBy(x: point.x, y: point.y)
    ctx.rotate(by: rotation)
    ctx.scaleBy(x: scale, y: scale)
    fill(ctx, 0x925E42) { p in
        p.move(to: CGPoint(x: -4, y: -1))
        p.addLine(to: CGPoint(x: -10, y: -5)); p.addLine(to: CGPoint(x: -10, y: 4))
        p.addLine(to: CGPoint(x: -3, y: 1))
    }
    oval(ctx, CGRect(x: -6, y: -5, width: 15, height: 10), 0x9C6748)
    oval(ctx, CGRect(x: -5.6, y: -5, width: 14, height: 8), 0xEDB46D)
    oval(ctx, CGRect(x: 3.5, y: -2.7, width: 1.8, height: 1.8), 0x77503E)
    ink(ctx, 0xCE9056, 1) { p in
        p.move(to: CGPoint(x: -1, y: -2)); p.addLine(to: CGPoint(x: -2, y: 0.5))
    }
    ctx.restoreGState()
}

private func drawHeart(_ ctx: CGContext, x: CGFloat, y: CGFloat, size: CGFloat) {
    ctx.saveGState()
    ctx.translateBy(x: x, y: y)
    ctx.scaleBy(x: size, y: size)
    fill(ctx, 0xEB9586) { p in
        p.move(to: .zero)
        p.addCurve(to: CGPoint(x: 0, y: -5), control1: CGPoint(x: -12, y: -8), control2: CGPoint(x: -4, y: -12))
        p.addCurve(to: .zero, control1: CGPoint(x: 5, y: -13), control2: CGPoint(x: 10, y: -7))
    }
    ctx.restoreGState()
}

private func drawPetEffects(_ ctx: CGContext, frame: StageFrame) {
    if let t = frame.cookieFlight {
        let x = blend(129, 203, t)
        let y = blend(171, 101, t) - sin(.pi * t) * 43
        drawBiscuit(ctx, at: CGPoint(x: x, y: y), rotation: -0.16 + t * 4.8, scale: 0.9)
    }
    if frame.crumbs > 0 {
        for i in 0..<4 {
            let t = frame.crumbs
            let angle = CGFloat(i) * 0.9 - 2.9
            oval(ctx, CGRect(x: 207 + cos(angle) * (10 + 14 * t),
                             y: 111 + sin(angle) * 9 - t * 8, width: 2.8, height: 2.4), 0xDEAA6C, t)
        }
    }
    if frame.affection > 0.01 {
        let t = frame.affection
        let x: CGFloat = frame.cats.count > 1 ? 232 : 244
        ctx.saveGState()
        ctx.setAlpha(t)
        drawHeart(ctx, x: x, y: 62 - t * 9, size: 0.6 + t * 0.48)
        drawHeart(ctx, x: x + 11, y: 65 - t * 5, size: 0.45)
        ctx.restoreGState()
    }
    if frame.doze > 0 {
        for i in 0..<2 {
            let t = (frame.sleepPhase + CGFloat(i) * 0.5).truncatingRemainder(dividingBy: 1)
            let x = 236 + t * 16, y = 85 - t * 25, w = 4 + t * 4
            ink(ctx, 0x98B6B4, 1.8, alpha: sin(.pi * t) * frame.doze) { p in
                p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x + w, y: y - 1))
                p.addLine(to: CGPoint(x: x + 1, y: y + w)); p.addLine(to: CGPoint(x: x + w + 1, y: y + w - 1))
            }
        }
    }
}

private func drawHiss(_ ctx: CGContext, at point: CGPoint, direction: CGFloat, strength: CGFloat) {
    guard strength > 0.001 else { return }
    ctx.saveGState()
    ctx.translateBy(x: point.x, y: point.y)
    ctx.scaleBy(x: direction, y: 1)
    ctx.translateBy(x: 9 * strength, y: -3 * strength)
    let color: UInt32 = direction > 0 ? 0xFFB576 : 0xD8E8F7
    ink(ctx, color, 1.9, alpha: strength) { p in
        p.move(to: CGPoint(x: 0, y: 0))
        p.addQuadCurve(to: CGPoint(x: 13 * strength, y: -6 * strength), control: CGPoint(x: 6, y: -1))
        p.move(to: CGPoint(x: 1, y: 5))
        p.addQuadCurve(to: CGPoint(x: 15 * strength, y: 5), control: CGPoint(x: 7, y: 7))
        p.move(to: CGPoint(x: 0, y: 10))
        p.addQuadCurve(to: CGPoint(x: 10 * strength, y: 13 * strength), control: CGPoint(x: 6, y: 12))
    }
    oval(ctx, CGRect(x: 17 * strength, y: -5, width: 2.4, height: 2.4), color, strength * 0.8)
    ctx.restoreGState()
}

func drawStage(_ ctx: CGContext, frame: StageFrame, preview: Bool = false) {
    ctx.saveGState()
    ctx.clip(to: CGRect(origin: .zero, size: stageSize))
    if preview {
        if let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                     colors: [pigment(0xFAF1DF), pigment(0xF0E4CD),
                                              pigment(0xE7D8BD)] as CFArray, locations: [0, 0.65, 1]) {
            ctx.drawRadialGradient(gradient, startCenter: CGPoint(x: 207, y: 115), startRadius: 20,
                                   endCenter: CGPoint(x: 200, y: 134), endRadius: 223,
                                   options: [.drawsAfterEndLocation, .drawsBeforeStartLocation])
        }
    }

    ctx.saveGState()
    ctx.translateBy(x: -25, y: 0)
    drawLamp(ctx)
    ctx.restoreGState()
    for cat in frame.cats where cat.opacity > 0.001 {
        oval(ctx, CGRect(x: cat.anchor.x - 40, y: 161, width: 80, height: 12), 0x272022,
             0.23 * cat.opacity)
        ctx.saveGState()
        ctx.setAlpha(cat.opacity)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        drawCat(ctx, kind: cat.kind, at: cat.anchor, facing: cat.facing, pose: cat.pose)
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }
    drawDesktop(ctx)
    drawEquipment(ctx, frame: frame)

    // Only the paws below the back edge need repainting over the desktop.
    ctx.saveGState()
    ctx.clip(to: CGRect(x: 78, y: 153, width: 245, height: 27))
    for cat in frame.cats where cat.opacity > 0.001 {
        ctx.saveGState()
        ctx.setAlpha(cat.opacity)
        drawCat(ctx, kind: cat.kind, at: cat.anchor, facing: cat.facing, pose: cat.pose, pawsOnly: true)
        ctx.restoreGState()
    }
    ctx.restoreGState()
    drawPetEffects(ctx, frame: frame)

    let twinkle = frame.spark
    if twinkle > 0.001 {
        shine(ctx, at: CGPoint(x: 231, y: 122 - twinkle * 12), radius: 8.5 * twinkle, opacity: twinkle)
        shine(ctx, at: CGPoint(x: 246, y: 135 - twinkle * 7), radius: 5 * twinkle, opacity: twinkle)
        shine(ctx, at: CGPoint(x: 219, y: 105 - twinkle * 8), radius: 4.5 * twinkle, opacity: twinkle * 0.87)
        shine(ctx, at: CGPoint(x: 315, y: 153 - twinkle * 4), radius: 5 * twinkle, opacity: twinkle * 0.72)
    }
    if frame.tap > 0.0001 {
        shine(ctx, at: CGPoint(x: 248, y: 83 - frame.tap * 8), radius: 6 * frame.tap, opacity: frame.tap)
        shine(ctx, at: CGPoint(x: 258, y: 96 - frame.tap * 8), radius: 3.6 * frame.tap, opacity: frame.tap)
    }
    for (cat, strength) in zip(frame.cats, [frame.hissLeft, frame.hissRight]) where strength > 0.001 {
        let pose = cat.pose
        let x = (22 + 34) * (1 + pose.squash * 0.43)
        let y = (-48 + pose.arch * 4) * (1 - pose.squash)
        let mouth = CGPoint(x: cat.anchor.x + cat.facing * (x * cos(pose.lean) - y * sin(pose.lean)),
                            y: cat.anchor.y + x * sin(pose.lean) + y * cos(pose.lean))
        drawHiss(ctx, at: mouth, direction: cat.facing, strength: strength)
    }
    ctx.restoreGState()
}

func drawAppIcon(_ ctx: CGContext) {
    let bounds = CGRect(x: 18, y: 18, width: 476, height: 476)
    ctx.addPath(CGPath(roundedRect: bounds, cornerWidth: 100, cornerHeight: 100, transform: nil))
    ctx.clip()
    if let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                 colors: [pigment(0x47695E), pigment(0x192A31)] as CFArray,
                                 locations: [0, 1]) {
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 115, y: 45), end: CGPoint(x: 354, y: 474),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    shine(ctx, at: CGPoint(x: 258, y: 125), radius: 36, opacity: 0.95)
    shine(ctx, at: CGPoint(x: 292, y: 171), radius: 13, opacity: 0.77)
    ctx.scaleBy(x: 2.30, y: 2.30)
    var whiteCat = CatPose()
    whiteCat.lean = 0.12
    whiteCat.mood = .curious
    whiteCat.rightPaw = 0.85
    drawCat(ctx, kind: .white, at: CGPoint(x: 68, y: 184), pose: whiteCat)
    var tabbyCat = CatPose()
    tabbyCat.lean = -0.12
    tabbyCat.mood = .calm
    tabbyCat.rightPaw = 0.85
    drawCat(ctx, kind: .tabby, at: CGPoint(x: 155, y: 183), facing: -1, pose: tabbyCat)
    rounded(ctx, CGRect(x: 18, y: 176, width: 187, height: 14), 4, 0xD5A074)
    rounded(ctx, CGRect(x: 21, y: 184, width: 181, height: 8), 3, 0x825542)
}
