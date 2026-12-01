#if CATSHIFT_PREVIEW_TOOLS
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum PreviewExportError: Error {
    case cannotCreateImage, cannotCreateDestination, cannotFinalize, unknownArgument
}

private func makeImage(width: Int, height: Int, scale: CGFloat, draw: (CGContext) -> Void) throws -> CGImage {
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
          let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                              bytesPerRow: 0, space: space,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
        throw PreviewExportError.cannotCreateImage
    }
    ctx.translateBy(x: 0, y: CGFloat(height))
    ctx.scaleBy(x: scale, y: -scale)
    draw(ctx)
    guard let image = ctx.makeImage() else { throw PreviewExportError.cannotCreateImage }
    return image
}

func exportHandover(to url: URL) throws {
    let framesPerSecond = 20
    let framesPerStyle = framesPerSecond * 5
    let frameCount = framesPerStyle * 2
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString,
                                                           frameCount, nil) else {
        throw PreviewExportError.cannotCreateDestination
    }
    CGImageDestinationSetProperties(destination, [kCGImagePropertyGIFDictionary:
        [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    let frameProperties = [kCGImagePropertyGIFDictionary:
        [kCGImagePropertyGIFDelayTime: 1.0 / Double(framesPerSecond)]] as CFDictionary

    var pet = PetChoreography()
    let oneShift = [0.03, 0.16, 0.33, 0.49, 4.22, 4.33, 4.46, 4.61, 4.79, 4.90]
    let pulses = oneShift + oneShift.map { $0 + 5 }
    let friendlyTitle = makeLabel("友好碰爪")
    let feistyTitle = makeLabel("凶凶对峙")
    var nextPulse = 0
    for index in 0 ..< frameCount {
        let time = Double(index) / Double(framesPerSecond)
        let friendly = index < framesPerStyle
        if index % framesPerStyle == 14 {
            pet.requestHandover(at: time, style: friendly ? .friendly : .feisty)
        }
        pet.advance(to: time)
        if nextPulse < pulses.count, time >= pulses[nextPulse] {
            pet.type(at: time)
            nextPulse += 1
        }
        let frame = pet.frame(at: time)
        let image = try makeImage(width: 720, height: 432, scale: 1.8) { ctx in
            drawStage(ctx, frame: frame, preview: true)
            drawLabel(ctx, line: friendly ? friendlyTitle : feistyTitle)
        }
        CGImageDestinationAddImage(destination, image, frameProperties)
    }
    guard CGImageDestinationFinalize(destination) else { throw PreviewExportError.cannotFinalize }
}

private func makeLabel(_ title: String) -> CTLine {
    let label = NSAttributedString(string: title, attributes: [
        NSAttributedString.Key(rawValue: kCTFontAttributeName as String):
            CTFontCreateWithName("PingFangSC-Medium" as CFString, 11, nil),
        NSAttributedString.Key(rawValue: kCTForegroundColorAttributeName as String):
            CGColor(red: 0.98, green: 0.89, blue: 0.73, alpha: 1)
    ])
    return CTLineCreateWithAttributedString(label)
}

private func drawLabel(_ ctx: CGContext, line: CTLine) {
    ctx.saveGState()
    let rect = CGRect(x: 21, y: 17, width: 66, height: 23)
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: 9, cornerHeight: 9, transform: nil))
    ctx.setFillColor(CGColor(red: 0.10, green: 0.14, blue: 0.16, alpha: 0.80))
    ctx.fillPath()
    ctx.translateBy(x: 32, y: 32)
    ctx.scaleBy(x: 1, y: -1)
    ctx.textMatrix = .identity
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

func exportIcon(to url: URL) throws {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString,
                                                           1, nil) else {
        throw PreviewExportError.cannotCreateDestination
    }
    let image = try makeImage(width: 1024, height: 1024, scale: 2, draw: drawAppIcon)
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { throw PreviewExportError.cannotFinalize }
}
#endif
