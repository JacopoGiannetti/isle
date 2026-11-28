// Rifà l'audio di un video già montato in un formato solo (AAC 44,1 kHz stereo), il video copiato com'è.
// Serve per le ad con la reazione montate prima del 2026-11-28: la reazione a 48 kHz e la demo a 44,1
// stavano nella stessa traccia, e Meta dopo la reazione lasciava circa 2 secondi di silenzio.
// Uso: swift scripts/fix-audio.swift <entrata.mp4> <uscita.mp4>
import AVFoundation

let args = CommandLine.arguments
guard args.count >= 3 else { print("uso: fix-audio <entrata.mp4> <uscita.mp4>"); exit(1) }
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
let out = URL(fileURLWithPath: args[2])
try? FileManager.default.removeItem(at: out)
try await normalizeAudio(URL(fileURLWithPath: args[1]), out)
print("FATTO", out.lastPathComponent)
