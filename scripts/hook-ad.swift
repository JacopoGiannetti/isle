// Una reazione girata con l'iPhone + il testo dell'aggancio in stile nativo, poi una demo.
// Uso: swift scripts/hook-ad.swift <reazione.MOV> <demo.mp4> <uscita.mp4> <testo> [inizio fine]
// La reazione si prende da `inizio` a `fine` (secondi, default 0 e 2.9) senza tagli in mezzo.
import AppKit
import AVFoundation
import CoreImage

let args = CommandLine.arguments
guard args.count >= 5 else { print("uso: hook-ad <reazione.MOV> <demo.mp4> <uscita.mp4> <testo> [inizio fine]"); exit(1) }
let reactURL = URL(fileURLWithPath: args[1])
let demoURL = URL(fileURLWithPath: args[2])
let outURL = URL(fileURLWithPath: args[3])
let text = args[4]
let cutFrom = args.count > 5 ? Double(args[5])! : 0.0
let cutTo = args.count > 6 ? Double(args[6])! : 2.9
// Quanto della demo saltare all'inizio (secondi): utile se la demo parte con un momento lento.
let demoSkip = args.count > 7 ? Double(args[7])! : 0.0
func T(_ s: Double) -> CMTime { CMTime(seconds: s, preferredTimescale: 600) }
let W = 1080.0, H = 1920.0

/// Il testo come nelle storie: bianco pieno, contorno scuro sottile, centrato, su più righe.
func textImage(_ s: String) -> CIImage {
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    para.lineSpacing = -4
    let font = NSFont.systemFont(ofSize: 70, weight: .semibold)
    let fill: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white, .paragraphStyle: para]
    let stroke: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.clear, .paragraphStyle: para,
                                                 .strokeColor: NSColor.black.withAlphaComponent(0.85), .strokeWidth: 7]
    let box = NSRect(x: 60, y: 0, width: W - 120, height: 420)
    // Un bitmap della misura esatta (un NSImage su un Mac Retina uscirebbe a 2×).
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: 420, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSAttributedString(string: s, attributes: stroke).draw(with: box, options: [.usesLineFragmentOrigin])
    NSAttributedString(string: s, attributes: fill).draw(with: box, options: [.usesLineFragmentOrigin])
    NSGraphicsContext.restoreGraphicsState()
    return CIImage(cgImage: rep.cgImage!)
}

func tagSDR(_ vc: AVMutableVideoComposition) {
    vc.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
    vc.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
    vc.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2
}

// 1. La reazione, dritta, a 1080×1920, in SDR, con il testo sopra.
let react = AVURLAsset(url: reactURL)
let rv = try await react.loadTracks(withMediaType: .video)[0]
let ra = try await react.loadTracks(withMediaType: .audio).first
let transform = try await rv.load(.preferredTransform)
let comp1 = AVMutableComposition()
let v1 = comp1.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
try v1.insertTimeRange(CMTimeRange(start: T(cutFrom), end: T(cutTo)), of: rv, at: .zero)
// Una reazione può essere muta (per esempio generata con l'AI): niente traccia audio vuota, l'export la rifiuta.
if let ra {
    let a1 = comp1.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    try a1.insertTimeRange(CMTimeRange(start: T(cutFrom), end: T(cutTo)), of: ra, at: .zero)
}
v1.preferredTransform = transform
let overlay = textImage(text)
let vc1 = try await AVMutableVideoComposition.videoComposition(with: comp1, applyingCIFiltersWithHandler: { req in
    var src = req.sourceImage
    if src.extent.width > src.extent.height { src = src.transformed(by: transform) }
    src = src.transformed(by: CGAffineTransform(translationX: -src.extent.minX, y: -src.extent.minY))
    let k = max(W / src.extent.width, H / src.extent.height)
    src = src.transformed(by: CGAffineTransform(scaleX: k, y: k))
    // Il testo nella fascia alta, sopra il viso (in CoreImage y cresce verso l'alto).
    let txt = overlay.transformed(by: CGAffineTransform(translationX: 0, y: H * 0.70 - 210))
    req.finish(with: txt.composited(over: src).cropped(to: CGRect(x: 0, y: 0, width: W, height: H)), context: nil)
})
vc1.renderSize = CGSize(width: W, height: H)
vc1.frameDuration = CMTime(value: 1, timescale: 30)
// Il video dell'iPhone è HDR: in SDR il bianco del testo è pieno e combacia con la demo.
tagSDR(vc1)
let tmp = FileManager.default.temporaryDirectory.appending(path: "react-\(UUID().uuidString).mp4")
let e1 = AVAssetExportSession(asset: comp1, presetName: AVAssetExportPresetHighestQuality)!
e1.videoComposition = vc1
try await e1.export(to: tmp, as: .mp4)

// 2. Reazione + demo, una dopo l'altra.
let comp2 = AVMutableComposition()
let v2 = comp2.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
let a2 = comp2.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
var at = 0.0
for url in [tmp, demoURL] {
    let a = AVURLAsset(url: url)
    // Il primo fotogramma della reazione convertita esce pallido (la conversione HDR non è ancora partita): lo scartiamo.
    let skip = url == tmp ? CMTime(value: 1, timescale: 30) : T(demoSkip)
    let d = try await a.load(.duration) - skip
    let vt = try await a.loadTracks(withMediaType: .video)[0]
    try v2.insertTimeRange(CMTimeRange(start: skip, duration: d), of: vt, at: T(at))
    if let au = try await a.loadTracks(withMediaType: .audio).first {
        let ad = try await au.load(.timeRange).duration - skip
        try a2.insertTimeRange(CMTimeRange(start: skip, duration: min(ad, d)), of: au, at: T(at))
    }
    at += d.seconds
}
try? FileManager.default.removeItem(at: outURL)
let e2 = AVAssetExportSession(asset: comp2, presetName: AVAssetExportPresetHighestQuality)!
let vc2 = try await AVMutableVideoComposition.videoComposition(withPropertiesOf: comp2)
tagSDR(vc2)
e2.videoComposition = vc2
let joined = FileManager.default.temporaryDirectory.appending(path: "joined-\(UUID().uuidString).mp4")
try await e2.export(to: joined, as: .mp4)
try? FileManager.default.removeItem(at: tmp)

// 3. L'audio in un formato solo. La reazione dell'iPhone è a 48 kHz, la demo a 44,1: l'export li copia
// così come sono, il file finisce con due formati nella stessa traccia e molti lettori (anche Meta)
// suonano solo il primo, cioè dopo la reazione il video resta muto. Il video si copia senza toccarlo.
func normalizeAudio(_ src: URL, _ dst: URL) async throws {
    let asset = AVURLAsset(url: src)
    let reader = try AVAssetReader(asset: asset)
    let writer = try AVAssetWriter(outputURL: dst, fileType: .mp4)
    let vt = try await asset.loadTracks(withMediaType: .video)[0]
    let vOut = AVAssetReaderTrackOutput(track: vt, outputSettings: nil)
    reader.add(vOut)
    let vFormat = try await vt.load(.formatDescriptions).first
    let vIn = AVAssetWriterInput(mediaType: .video, outputSettings: nil, sourceFormatHint: vFormat)
    vIn.transform = try await vt.load(.preferredTransform)
    writer.add(vIn)
    let ats = try await asset.loadTracks(withMediaType: .audio)
    let aOut = AVAssetReaderAudioMixOutput(audioTracks: ats, audioSettings: [
        AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 44_100, AVNumberOfChannelsKey: 2,
        AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false,
    ])
    reader.add(aOut)
    let aIn = AVAssetWriterInput(mediaType: .audio, outputSettings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 192_000,
    ])
    writer.add(aIn)
    reader.startReading()
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)
    func pump(_ out: AVAssetReaderOutput, _ input: AVAssetWriterInput) async {
        while let buf = out.copyNextSampleBuffer() {
            while !input.isReadyForMoreMediaData { try? await Task.sleep(for: .milliseconds(2)) }
            input.append(buf)
        }
        input.markAsFinished()
    }
    async let v: Void = pump(vOut, vIn)
    async let a: Void = pump(aOut, aIn)
    _ = await (v, a)
    await writer.finishWriting()
    if writer.status != .completed { throw writer.error ?? NSError(domain: "normalize", code: 1) }
}
try? FileManager.default.removeItem(at: outURL)
try await normalizeAudio(joined, outURL)
try? FileManager.default.removeItem(at: joined)
print("FATTO", outURL.lastPathComponent, at)
