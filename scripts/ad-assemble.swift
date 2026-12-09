// Monta l'ad di `-open ad` (Isle/UI/AdArt.swift): fotogrammi JPEG + cues.json → MP4 H.264 1080×1920 con musica e suoni.
// Uso: swift scripts/ad-assemble.swift <cartella fotogrammi> <uscita.mp4>
import AVFoundation
import CoreImage
import Foundation

let args = CommandLine.arguments
guard args.count >= 3 else { print("uso: ad-assemble <frames> <out.mp4>"); exit(1) }
let framesDir = URL(fileURLWithPath: args[1])
let outURL = URL(fileURLWithPath: args[2])
let res = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appending(path: "Isle/Resources")
let tmpVideo = FileManager.default.temporaryDirectory.appending(path: "ad-silent-\(UUID().uuidString).mov")

struct Cue { let name: String; let t: Double; let n: Int; let file: String?; let volume: Double?; let length: Double?; let fade: Double? }
let json = try JSONSerialization.jsonObject(with: Data(contentsOf: framesDir.appending(path: "cues.json"))) as! [String: Any]
let fps = json["fps"] as! Double
let frameCount = json["frames"] as! Int
let cues = (json["cues"] as! [[String: Any]]).map {
    Cue(name: $0["name"] as! String, t: $0["t"] as! Double, n: $0["n"] as? Int ?? 0,
        file: $0["file"] as? String, volume: $0["volume"] as? Double, length: $0["length"] as? Double, fade: $0["fade"] as? Double)
}

// MARK: video muto

func writeVideo() async throws {
    // Misura: 1080×1920, oppure quella passata dopo l'uscita (per il video di anteprima: 886 1920).
    let w = args.count > 4 ? Int(args[3])! : 1080, h = args.count > 4 ? Int(args[4])! : 1920
    let writer = try AVAssetWriter(outputURL: tmpVideo, fileType: .mov)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: w, AVVideoHeightKey: h,
        AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 14_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel],
        // Spazio colore dichiarato: senza, ogni lettore lo indovina e il primo fotogramma può uscire slavato.
        AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                                    AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                                    AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
    ])
    input.expectsMediaDataInRealTime = false
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h,
    ])
    writer.add(input)
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)
    let ctx = CIContext()
    for i in 0..<frameCount {
        let url = framesDir.appending(path: String(format: "%05d.jpg", i))
        guard var img = CIImage(contentsOf: url) else { throw NSError(domain: "frame \(i)", code: 1) }
        let sx = Double(w) / img.extent.width, sy = Double(h) / img.extent.height
        img = img.transformed(by: CGAffineTransform(scaleX: sx, y: sy))
        while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
        var pb: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
        ctx.render(img, to: pb!)
        adaptor.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: CMTimeScale(fps)))
    }
    input.markAsFinished()
    await writer.finishWriting()
    if writer.status != .completed { throw writer.error ?? NSError(domain: "writer", code: 2) }
}

// MARK: suoni

struct Clip { let file: String; let at: Double; var volume: Float = 1; var length: Double? = nil; var fadeOut: Double = 0 }

func clips() -> [Clip] {
    let total = Double(frameCount) / fps
    var out: [Clip] = []
    for c in cues {
        // Un suono già deciso dal copione: file, volume, durata e dissolvenza.
        if let file = c.file, c.name != "music" {
            out.append(Clip(file: file, at: c.t, volume: Float(c.volume ?? 1), length: c.length, fadeOut: c.fade ?? 0))
            continue
        }
        switch c.name {
        case "music":
            out.append(Clip(file: c.file ?? "Music/forest.m4a", at: c.t, volume: Float(c.volume ?? 0.5), length: total - c.t, fadeOut: 1.2))
        case "tick":
            out.append(Clip(file: "Sounds/step-\(max(1, min(16, c.n / 4))).m4a", at: c.t, volume: 0.55))
        case "tap": out.append(Clip(file: "Sounds/done.m4a", at: c.t, volume: 0.6))
        case "seed":
            out.append(Clip(file: "Sounds/seed-fall.m4a", at: c.t - 0.1, volume: 0.5))
            out.append(Clip(file: "Sounds/seed-land.m4a", at: c.t + 0.3, volume: 0.55))
            out.append(Clip(file: "Sounds/seed-grow.m4a", at: c.t + 0.45, volume: 0.45))
        case "rare": out.append(Clip(file: "Sounds/rare.m4a", at: c.t, volume: 0.55))
        case "animals":
            out.append(Clip(file: "Sounds/fox-in.m4a", at: c.t, volume: 0.7))
            out.append(Clip(file: "Sounds/v-fox.m4a", at: c.t + 0.9, volume: 0.8))
            out.append(Clip(file: "Sounds/v-deer.m4a", at: c.t + 2.0, volume: 0.7))
        case "storm":
            out.append(Clip(file: "Sounds/storm-in.m4a", at: c.t, volume: 0.8))
            out.append(Clip(file: "Sounds/rain-heavy.m4a", at: c.t, volume: 0.75, length: 3.1, fadeOut: 0.5))
            out.append(Clip(file: "Sounds/wind.m4a", at: c.t, volume: 0.45, length: 3.1, fadeOut: 0.5))
            out.append(Clip(file: "Sounds/thunder-2.m4a", at: c.t + 0.5, volume: 0.8, length: 2.6, fadeOut: 0.6))
        case "whoosh":
            let names = ["cloud-1", "cloud-2", "cloud-3", "cloud-1", "cloud-2", "cloud-3"]
            out.append(Clip(file: "Sounds/\(names[c.n % names.count]).m4a", at: c.t, volume: 0.45, length: 0.6, fadeOut: 0.3))
        case "end": out.append(Clip(file: "Sounds/title.m4a", at: c.t, volume: 0.85))
        default: break
        }
    }
    return out
}

func assemble() async throws {
    let comp = AVMutableComposition()
    let video = AVURLAsset(url: tmpVideo)
    let vTrack = try await video.loadTracks(withMediaType: .video)[0]
    let duration = try await video.load(.duration)
    let cv = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
    try cv.insertTimeRange(CMTimeRange(start: .zero, duration: duration), of: vTrack, at: .zero)

    var params: [AVMutableAudioMixInputParameters] = []
    let total = duration.seconds
    for clip in clips() {
        let asset = AVURLAsset(url: res.appending(path: clip.file))
        guard let a = try await asset.loadTracks(withMediaType: .audio).first else { print("manca", clip.file); continue }
        let full = try await asset.load(.duration).seconds
        let len = min(clip.length ?? full, full, total - clip.at)
        guard len > 0.05 else { continue }
        let ct = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
        let at = CMTime(seconds: max(0, clip.at), preferredTimescale: 600)
        try ct.insertTimeRange(CMTimeRange(start: .zero, duration: CMTime(seconds: len, preferredTimescale: 600)), of: a, at: at)
        let p = AVMutableAudioMixInputParameters(track: ct)
        p.setVolume(clip.volume, at: .zero)
        if clip.fadeOut > 0 {
            let fs = CMTime(seconds: clip.at + len - clip.fadeOut, preferredTimescale: 600)
            p.setVolumeRamp(fromStartVolume: clip.volume, toEndVolume: 0,
                            timeRange: CMTimeRange(start: fs, duration: CMTime(seconds: clip.fadeOut, preferredTimescale: 600)))
        }
        params.append(p)
    }
    let mix = AVMutableAudioMix()
    mix.inputParameters = params

    try? FileManager.default.removeItem(at: outURL)
    guard let export = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetHighestQuality) ?? nil else { throw NSError(domain: "export", code: 3) }
    export.audioMix = mix
    // Anche il file finale con lo spazio colore dichiarato.
    let vc = try await AVMutableVideoComposition.videoComposition(withPropertiesOf: comp)
    vc.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
    vc.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
    vc.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2
    export.videoComposition = vc
    try await export.export(to: outURL, as: .mp4)
}

try await writeVideo()
print("video muto ok")
try await assemble()
try? FileManager.default.removeItem(at: tmpVideo)
print("FATTO", outURL.path)
