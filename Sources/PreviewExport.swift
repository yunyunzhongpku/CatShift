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
    let framesPerSecond = 16
    let frameCount = 25 * framesPerSecond
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString,
                                                           frameCount, nil) else {
        throw PreviewExportError.cannotCreateDestination
    }
    CGImageDestinationSetProperties(destination, [kCGImagePropertyGIFDictionary:
        [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    let frameProperties = [kCGImagePropertyGIFDictionary:
        [kCGImagePropertyGIFDelayTime: 1.0 / Double(framesPerSecond)]] as CFDictionary

    var pet = PetChoreography()
    let pulseFrames: Set<Int> = [3, 7, 11, 14, 18, 98, 101, 215, 218]
    let captions = ["\(CatKind.white.title)试打", "摸摸头", "友好碰爪", "\(CatKind.tabby.title)值班", "凶凶对峙",
                    "\(CatKind.white.title)值班", "脸颊贴贴", "喂鱼饼干", "打个盹"].map(makeLabel)
    for index in 0 ..< frameCount {
        let elapsed = Double(index) / Double(framesPerSecond)
        // Skip the quiet wait before the nap in the demonstration.
        let time = elapsed + (index >= 347 ? 19 : 0)
        pet.advance(to: time)
        switch index {
        case 21: pet.tap(at: time)
        case 40: pet.requestHandover(at: time, style: .friendly)
        case 106: pet.requestHandover(at: time, style: .feisty)
        case 223: pet.requestHandover(at: time, style: .nuzzle)
        case 312: pet.offerTreat(at: time)
        default: break
        }
        if pulseFrames.contains(index) { pet.type(at: time) }
        let caption: Int
        switch index {
        case ..<21: caption = 0
        case ..<40: caption = 1
        case ..<96: caption = 2
        case ..<106: caption = 3
        case ..<213: caption = 4
        case ..<223: caption = 5
        case ..<312: caption = 6
        case ..<347: caption = 7
        default: caption = 8
        }
        let frame = pet.frame(at: time)
        let image = try makeImage(width: 640, height: 384, scale: 1.6) { ctx in
            drawStage(ctx, frame: frame, preview: true)
            drawLabel(ctx, line: captions[caption])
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
    let rect = CGRect(x: 17, y: 15, width: ceil(CTLineGetTypographicBounds(line, nil, nil, nil)) + 20, height: 22)
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: 9, cornerHeight: 9, transform: nil))
    ctx.setFillColor(CGColor(red: 0.10, green: 0.14, blue: 0.16, alpha: 0.80))
    ctx.fillPath()
    ctx.translateBy(x: 27, y: 30)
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
