import AppKit
// UDF to PDF simgesi: UDF Viewer ve TIFF Viewer ile aynı siyah-beyaz 8-bit tarz.
// Arkada "UDF" yazılı evrak, önünde ondan çıkan "PDF" yazılı evrak; aradaki ok dönüşümü gösterir.
// 32x32 piksel ızgara: 0 boş, 1 siyah, 2 beyaz; her boyuta keskin kenarlı büyütülür.
var g = Array(repeating: Array(repeating: 0, count: 32), count: 32)
func inRounded(_ x: Int, _ y: Int, _ lo: Int, _ hi: Int, _ r: Double) -> Bool {
    if x < lo || x > hi || y < lo || y > hi { return false }
    let cx = Double(min(max(x, lo + Int(r)), hi - Int(r))), cy = Double(min(max(y, lo + Int(r)), hi - Int(r)))
    let dx = Double(x) - cx, dy = Double(y) - cy
    return dx * dx + dy * dy <= (r + 0.5) * (r + 0.5)
}
for y in 0..<32 { for x in 0..<32 where inRounded(x, y, 3, 28, 6) { g[y][x] = 1 } }

/// Sağ üst köşesi kıvrık beyaz sayfa
func sayfa(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int) {
    for y in y0...y1 { for x in x0...x1 { g[y][x] = 2 } }
    for y in y0...(y0 + 2) { for x in (x1 - 2)...x1 where (x - (x1 - 2)) > (y - y0) { g[y][x] = 1 } }
    for i in 0...2 { g[y0 + i][x1 - 2 + i] = 1 }
    g[y0 + 2][x1 - 2] = 1; g[y0 + 2][x1 - 1] = 1
}
// 3x5 piksel font
let H: [Character: [String]] = [
    "U": ["101", "101", "101", "101", "111"], "D": ["110", "101", "101", "101", "110"],
    "F": ["111", "100", "110", "100", "100"], "P": ["110", "101", "110", "100", "100"],
]
func yaz(_ s: String, _ x0: Int, _ y0: Int) {
    for (i, ch) in s.enumerated() {
        for (r, row) in H[ch]!.enumerated() { for (c, b) in row.enumerated() where b == "1" { g[y0 + r][x0 + i * 4 + c] = 1 } }
    }
}

// Arkadaki evrak: UDF
sayfa(5, 5, 18, 22)
yaz("UDF", 7, 8)
for (i, y) in [15, 17, 19].enumerated() { for x in 7...(i == 1 ? 8 : 9) { g[y][x] = 1 } }
// Öndeki evrak: PDF (siyah çerçeveyle arkadakinden ayrılır)
for y in 13...27 { for x in 11...26 { g[y][x] = 1 } }
sayfa(12, 14, 25, 26)
yaz("PDF", 14, 17)
for (i, y) in [23, 25].enumerated() { for x in 14...(i == 0 ? 23 : 20) { g[y][x] = 1 } }
// Ok: UDF'den PDF'e
for x in 5...9 { g[25][x] = 2 }
for (x, y) in [(7, 23), (8, 24), (8, 26), (7, 27)] { g[y][x] = 2 }

func render(_ px: Int, _ path: String) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let c = CGFloat(px) / 32
    for y in 0..<32 { for x in 0..<32 where g[y][x] != 0 {
        (g[y][x] == 1 ? NSColor.black : NSColor.white).setFill()
        NSRect(x: CGFloat(x) * c, y: CGFloat(31 - y) * c, width: c, height: c).fill()
    }}
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}
// Simge setini üretir:  swift icon.swift  →  AppIcon.iconset + simge.png (README), sonra: iconutil -c icns AppIcon.iconset
try? FileManager.default.createDirectory(atPath: "AppIcon.iconset", withIntermediateDirectories: true)
for n in [16, 32, 128, 256, 512] {
    render(n, "AppIcon.iconset/icon_\(n)x\(n).png")
    render(n * 2, "AppIcon.iconset/icon_\(n)x\(n)@2x.png")
}
render(256, "simge.png")
