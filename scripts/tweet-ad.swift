// Ad in stile "tweet + video" (come Fabulous): su fondo bianco un post con avatar, nome e testo,
// e sotto la demo dentro un riquadro arrotondato. Audio della demo, in un formato solo.
// Uso: swift scripts/tweet-ad.swift <demo.mp4> <uscita.mp4> <testo> [nome] [handle] [avatar.png]
// Il nome e l'handle sono quelli di Isle: niente persone inventate, niente spunte blu, niente numeri di like.
import AppKit
import AVFoundation
import CoreImage

let args = CommandLine.arguments
guard args.count >= 4 else { print("uso: tweet-ad <demo.mp4> <uscita.mp4> <testo> [nome] [handle] [avatar.png]"); exit(1) }
let demoURL = URL(fileURLWithPath: args[1])
let outURL = URL(fileURLWithPath: args[2])
let text = args[3]
let name = args.count > 4 ? args[4] : "Isle"
let handle = args.count > 5 ? args[5] : "@isleapp.official"
let avatarPath = args.count > 6 ? args[6] : "Isle/Resources/Assets.xcassets/AppIcon.appiconset/Tramonto.png"
let W = 1080.0, H = 1920.0
// Dove sta la demo: 9:16, centrata, sotto il post.
let videoW = 720.0, videoH = 1280.0, videoTop = 560.0

/// Il fondo bianco con il post disegnato sopra, a misura esatta (niente 2× del Retina).
func header() -> CIImage {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.white.setFill()
    NSRect(x: 0, y: 0, width: W, height: H).fill()
    // In AppKit y cresce verso l'alto: le misure sono dall'alto e si girano qui.
    func top(_ y: Double, _ h: Double) -> Double { H - y - h }
    let margin = 90.0
    if let avatar = NSImage(contentsOfFile: avatarPath) {
        let r = NSRect(x: margin, y: top(150, 104), width: 104, height: 104)
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(ovalIn: r).addClip()
        avatar.draw(in: r)
        NSGraphicsContext.restoreGraphicsState()
    }
    NSAttributedString(string: name, attributes: [.font: NSFont.systemFont(ofSize: 40, weight: .bold), .foregroundColor: NSColor.black])
        .draw(at: NSPoint(x: margin + 130, y: top(158, 48)))
    NSAttributedString(string: handle, attributes: [.font: NSFont.systemFont(ofSize: 34, weight: .regular),
                                                     .foregroundColor: NSColor(white: 0.45, alpha: 1)])
        .draw(at: NSPoint(x: margin + 130, y: top(208, 42)))
    let para = NSMutableParagraphStyle()
    para.lineSpacing = 6
    let body = NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 46, weight: .regular),
                                                             .foregroundColor: NSColor.black, .paragraphStyle: para])
    body.draw(with: NSRect(x: margin, y: top(290, 250), width: W - margin * 2, height: 250), options: [.usesLineFragmentOrigin])
    // Il bordo del riquadro della demo, leggero.
    let frame = NSRect(x: (W - videoW) / 2 - 2, y: top(videoTop - 2, videoH + 4), width: videoW + 4, height: videoH + 4)
    NSColor(white: 0.88, alpha: 1).setStroke()
    let border = NSBezierPath(roundedRect: frame, xRadius: 34, yRadius: 34)
    border.lineWidth = 3
    border.stroke()
    NSGraphicsContext.restoreGraphicsState()
    return CIImage(cgImage: rep.cgImage!)
}

func tagSDR(_ vc: AVMutableVideoComposition) {
    vc.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
    vc.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
    vc.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2
}

let demo = AVURLAsset(url: demoURL)
let duration = try await demo.load(.duration)
let comp = AVMutableComposition()
let v = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
try v.insertTimeRange(CMTimeRange(start: .zero, duration: duration), of: try await demo.loadTracks(withMediaType: .video)[0], at: .zero)
if let au = try await demo.loadTracks(withMediaType: .audio).first {
    let a = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    try a.insertTimeRange(CMTimeRange(start: .zero, duration: duration), of: au, at: .zero)
}
let bg = header()
// La maschera con gli angoli arrotondati del riquadro della demo.
let mask: CIImage = {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(videoW), pixelsHigh: Int(videoH), bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.white.setFill()
    NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: videoW, height: videoH), xRadius: 32, yRadius: 32).fill()
    NSGraphicsContext.restoreGraphicsState()
    return CIImage(cgImage: rep.cgImage!)
}()
let vc = try await AVMutableVideoComposition.videoComposition(with: comp, applyingCIFiltersWithHandler: { req in
    var src = req.sourceImage
    src = src.transformed(by: CGAffineTransform(translationX: -src.extent.minX, y: -src.extent.minY))
    let k = min(videoW / src.extent.width, videoH / src.extent.height)
    src = src.transformed(by: CGAffineTransform(scaleX: k, y: k)).cropped(to: CGRect(x: 0, y: 0, width: videoW, height: videoH))
    let rounded = src.applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: CIImage.empty(), kCIInputMaskImageKey: mask])
    // In CoreImage y cresce verso l'alto.
    let placed = rounded.transformed(by: CGAffineTransform(translationX: (W - videoW) / 2, y: H - videoTop - videoH))
    req.finish(with: placed.composited(over: bg).cropped(to: CGRect(x: 0, y: 0, width: W, height: H)), context: nil)
})
vc.renderSize = CGSize(width: W, height: H)
vc.frameDuration = CMTime(value: 1, timescale: 30)
tagSDR(vc)
try? FileManager.default.removeItem(at: outURL)
let e = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetHighestQuality)!
e.videoComposition = vc
try await e.export(to: outURL, as: .mp4)
print("FATTO", outURL.lastPathComponent, duration.seconds)
