// Un foglio di anteprime di un video, con l'istante sotto ogni fotogramma.
// Uso: swift scripts/video-sheet.swift <video> <uscita.jpg> <passo> <da> <a>
import AppKit
import AVFoundation

let a = CommandLine.arguments
let g = AVAssetImageGenerator(asset: AVURLAsset(url: URL(fileURLWithPath: a[1])))
g.appliesPreferredTrackTransform = true
g.maximumSize = CGSize(width: 160, height: 348)
g.requestedTimeToleranceBefore = .zero
g.requestedTimeToleranceAfter = .zero
let step = Double(a[3])!, from = Double(a[4])!, to = Double(a[5])!
var times: [Double] = []
var t = from
while t <= to { times.append(t); t += step }
let cols = 12, w = 160.0, h = 370.0
let rows = (times.count + cols - 1) / cols
let img = NSImage(size: NSSize(width: w * Double(min(cols, times.count)), height: h * Double(rows)))
img.lockFocus()
NSColor.white.setFill()
NSRect(origin: .zero, size: img.size).fill()
for (i, t) in times.enumerated() {
    let r = i / cols, c = i % cols, y = h * Double(rows - 1 - r)
    if let cg = try? await g.image(at: CMTime(seconds: t, preferredTimescale: 600)).image {
        NSImage(cgImage: cg, size: NSSize(width: 160, height: 348)).draw(in: NSRect(x: Double(c) * w, y: y + 22, width: 160, height: 348))
    }
    (String(format: "%.1f", t) as NSString).draw(at: NSPoint(x: Double(c) * w + 4, y: y + 2), withAttributes: [.font: NSFont.boldSystemFont(ofSize: 16)])
}
img.unlockFocus()
try NSBitmapImageRep(data: img.tiffRepresentation!)!.representation(using: .jpeg, properties: [.compressionFactor: 0.7])!
    .write(to: URL(fileURLWithPath: a[2]))
