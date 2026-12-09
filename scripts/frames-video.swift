// Fotogrammi JPEG numerati (f00000.jpg…) → MP4 H.264 muto, a qualunque misura.
// Uso: swift scripts/frames-video.swift <cartella> <uscita.mp4> <larghezza> <altezza> <fps> [bitrate] [ritaglio-dall'alto altezza-ritaglio]
import AVFoundation
import CoreImage
import Foundation

let a = CommandLine.arguments
guard a.count >= 6 else { print("uso: frames-video <cartella> <out.mp4> <w> <h> <fps> [bitrate]"); exit(1) }
let dir = URL(fileURLWithPath: a[1]), out = URL(fileURLWithPath: a[2])
let w = Int(a[3])!, h = Int(a[4])!, fps = Int32(a[5])!
let bitrate = a.count > 6 ? Int(a[6])! : 24_000_000
// CODEC=hevc nell'ambiente: stessa qualità con meno peso, per i video che finiscono dentro l'app.
let hevc = ProcessInfo.processInfo.environment["CODEC"] == "hevc"
var compression: [String: Any] = [AVVideoAverageBitRateKey: bitrate]
if !hevc { compression[AVVideoProfileLevelKey] = AVVideoProfileLevelH264HighAutoLevel }
let files = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil).filter { $0.pathExtension == "jpg" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
try? FileManager.default.removeItem(at: out)
let writer = try AVAssetWriter(outputURL: out, fileType: .mp4)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: hevc ? AVVideoCodecType.hevc : AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h,
    AVVideoCompressionPropertiesKey: compression,
    AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
])
input.expectsMediaDataInRealTime = false
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h,
])
writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
let ctx = CIContext()
let cs = CGColorSpace(name: CGColorSpace.itur_709)!
for (i, f) in files.enumerated() {
    guard let img = CIImage(contentsOf: f) else { continue }
    // Ritaglio opzionale: argomenti 7 e 8 = pixel dall'alto e altezza della fascia da tenere (larghezza intera).
    var src = img
    if a.count > 8, let top = Double(a[7]), let ch = Double(a[8]) {
        let r = CGRect(x: 0, y: img.extent.height - top - ch, width: img.extent.width, height: ch)
        src = img.cropped(to: r).transformed(by: CGAffineTransform(translationX: 0, y: -r.minY))
    }
    let sx = CGFloat(w) / src.extent.width, sy = CGFloat(h) / src.extent.height
    let scaled = src.transformed(by: CGAffineTransform(scaleX: sx, y: sy))
    var pb: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
    ctx.render(scaled, to: pb!, bounds: CGRect(x: 0, y: 0, width: w, height: h), colorSpace: cs)
    while !input.isReadyForMoreMediaData { usleep(2000) }
    adaptor.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: fps))
}
input.markAsFinished()
let sem = DispatchSemaphore(value: 0)
writer.finishWriting { sem.signal() }
sem.wait()
print("scritto \(out.path): \(files.count) fotogrammi, \(w)x\(h) a \(fps) fps")
