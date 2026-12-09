import UIKit

/// Il Villaggio: qui i semi sono edifici. Tutte le case nascono dallo stesso disegno
/// (`cottage`): una facciata col timpano verso chi guarda e un fianco che scappa a destra.
extension Art {
    // MARK: pezzi comuni

    private static func vr(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath {
        CGPath(rect: CGRect(x: x, y: y, width: w, height: h), transform: nil)
    }

    private static func vpoly(_ pts: [(CGFloat, CGFloat)]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) })
        p.closeSubpath()
        return p
    }

    private static func vline(_ g: CGContext, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ c: UIColor, _ w: CGFloat) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: x0, y: y0))
        p.addLine(to: CGPoint(x: x1, y: y1))
        Paint.stroke(g, p, c, w)
    }

    enum WallTex { case planks, stone, plaster, wattle }

    /// La trama di un muro, dentro il rettangolo dato (va ritagliata da chi la chiama).
    private static func wallTex(_ g: CGContext, _ rect: CGRect, _ c: UIColor, _ tex: WallTex) {
        let line = c.shade(0.4).alpha(0.55)
        switch tex {
        case .planks:
            var y = rect.minY + 4
            while y < rect.maxY { vline(g, rect.minX, y, rect.maxX, y, line, 0.5); y += 4 }
        case .stone:
            var row = 0
            var y = rect.minY + 4.4
            while y < rect.maxY + 4.4 {
                vline(g, rect.minX, y, rect.maxX, y, line, 0.5)
                var x = rect.minX + (row % 2 == 0 ? 3.5 : 7)
                while x < rect.maxX { vline(g, x, y - 4.4, x, y, line, 0.5); x += 7 }
                y += 4.4
                row += 1
            }
        case .wattle:
            var x = rect.minX + 3
            while x < rect.maxX { vline(g, x, rect.minY, x, rect.maxY, line, 0.5); x += 3.4 }
        case .plaster:
            break
        }
    }

    /// Una finestra accesa, con la cornice chiara e, se servono, le persiane.
    private static func window(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat = 5.5, _ h: CGFloat = 6.5,
                               shutters: UIColor? = nil, box: Bool = false) {
        let trim = UIColor(hex: 0xF4EEE0)
        if let shutters {
            Paint.fill(g, vr(x - 2.4, y, 2.2, h), shutters)
            Paint.fill(g, vr(x + w + 0.2, y, 2.2, h), shutters)
        }
        Paint.linear(g, vr(x, y, w, h), [UIColor(hex: 0xFFF0B8), UIColor(hex: 0xFFD27A)], CGPoint(x: x, y: y), CGPoint(x: x, y: y + h))
        Paint.stroke(g, vr(x, y, w, h), trim, 0.9)
        vline(g, x + w / 2, y, x + w / 2, y + h, trim, 0.6)
        vline(g, x, y + h / 2, x + w, y + h / 2, trim, 0.6)
        if box {
            Paint.fill(g, vr(x - 0.8, y + h, w + 1.6, 1.8), UIColor(hex: 0x8A5A3A))
            for k in 0..<3 {
                Paint.fill(g, Paint.circle(x + 0.6 + CGFloat(k) * (w - 1.2) / 2, y + h - 0.4, 1.3), UIColor(hex: k == 1 ? 0xF27AA8 : 0xE23A3A))
            }
        }
    }

    private static func door(_ g: CGContext, _ x: CGFloat, _ gy: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: UIColor) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: x, y: gy))
        p.addLine(to: CGPoint(x: x, y: gy - h + w / 2))
        p.addQuadCurve(to: CGPoint(x: x + w, y: gy - h + w / 2), control: CGPoint(x: x + w / 2, y: gy - h - w * 0.35))
        p.addLine(to: CGPoint(x: x + w, y: gy))
        p.closeSubpath()
        Paint.fill(g, p, c)
        Paint.stroke(g, p, c.shade(0.45), 0.8)
        vline(g, x + w / 2, gy - h + 1, x + w / 2, gy, c.shade(0.35), 0.5)
        Paint.fill(g, Paint.circle(x + w * 0.75, gy - h * 0.42, 0.6), UIColor(hex: 0xF2C84A))
    }

    /// Fumo che sale dal camino: tre sbuffi sempre più larghi e più chiari.
    private static func smoke(_ g: CGContext, _ x: CGFloat, _ y: CGFloat) {
        for (dx, dy, s, a) in [(0.0, 0.0, 1.7, 0.6), (1.3, -3.0, 2.2, 0.45), (-0.4, -6.2, 2.7, 0.3)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
            Paint.fill(g, Paint.circle(x + dx, y + dy, s), UIColor.white.alpha(a))
        }
    }

    /// Una casa: `gy` è la terra, `w` la larghezza della facciata. Restituisce l'angolo in alto a sinistra
    /// della facciata e la x del colmo, per chi deve aggiungere porte, insegne e finestre.
    @discardableResult
    private static func cottage(_ g: CGContext, cx: CGFloat, gy: CGFloat, w: CGFloat, wallH: CGFloat, roofH: CGFloat,
                                wall: UIColor, roof: UIColor, tex: WallTex, depth: CGFloat = 10,
                                chimney: UIColor? = nil, thatch: Bool = false) -> (x: CGFloat, top: CGFloat, apex: CGFloat) {
        let fx = cx - (w + depth) / 2, top = gy - wallH, rise = depth * 0.4
        let apex = fx + w / 2
        Paint.fill(g, Paint.ellipse(cx, gy, (w + depth) / 2 + 5, 3.8), UIColor(hex: 0x2E3A2A, alpha: 0.2))
        // Fianco
        let side = vpoly([(fx + w, top), (fx + w + depth, top - rise), (fx + w + depth, gy - rise), (fx + w, gy)])
        Paint.fill(g, side, wall.shade(0.28))
        // Camino, dietro il tetto
        if let chimney {
            let chx = apex + w * 0.2
            Paint.fill(g, vr(chx, top - roofH - 5, 5.5, roofH), chimney)
            Paint.fill(g, vr(chx + 3, top - roofH - 5, 2.5, roofH), chimney.shade(0.25))
            Paint.fill(g, vr(chx - 0.8, top - roofH - 6.5, 7.1, 2), chimney.shade(0.35))
            smoke(g, chx + 2.8, top - roofH - 8.5)
        }
        // Falda che scappa a destra
        let sideRoof = vpoly([(apex, top - roofH), (apex + depth, top - roofH - rise), (fx + w + depth + 2.5, top - rise + 1.5), (fx + w + 1.5, top + 1.5)])
        Paint.fill(g, sideRoof, roof.shade(0.3))
        Paint.clipped(g, sideRoof) {
            for k in 1..<5 {
                let t = CGFloat(k) / 5
                vline(g, apex + (w / 2 + 1.5) * t, top - roofH + (roofH + 1.5) * t,
                      apex + depth + (w / 2 + 2.5) * t, top - roofH - rise + (roofH + 1.5) * t, roof.shade(0.5).alpha(0.6), 0.5)
            }
        }
        // Facciata col timpano
        let front = CGMutablePath()
        front.addLines(between: [CGPoint(x: fx, y: gy), CGPoint(x: fx, y: top), CGPoint(x: apex, y: top - roofH),
                                 CGPoint(x: fx + w, y: top), CGPoint(x: fx + w, y: gy)])
        front.closeSubpath()
        Paint.fill(g, front, wall)
        Paint.clipped(g, front) {
            wallTex(g, CGRect(x: fx, y: top - roofH, width: w, height: wallH + roofH), wall, tex)
            Paint.linear(g, vr(fx, top - roofH, w, wallH + roofH), [UIColor.white.alpha(0.14), UIColor.white.alpha(0)],
                         CGPoint(x: fx, y: top), CGPoint(x: fx + w * 0.6, y: top))
        }
        // Il bordo del tetto, che sporge
        let edge = CGMutablePath()
        edge.addLines(between: [CGPoint(x: fx - 2.5, y: top + 2), CGPoint(x: apex, y: top - roofH - 1), CGPoint(x: fx + w + 2.5, y: top + 2)])
        Paint.stroke(g, edge, roof.shade(0.15), thatch ? 5.2 : 3.2)
        Paint.stroke(g, edge, roof.light(0.18), thatch ? 2.4 : 1.2)
        if thatch {
            for k in 0..<9 {
                let t = CGFloat(k) / 8
                let lx = fx - 2.5 + (w / 2 + 2.5) * t, ly = top + 2 - (roofH + 3) * t
                vline(g, lx, ly, lx - 1.2, ly + 3.2, roof.shade(0.35), 0.6)
                vline(g, 2 * apex - lx, ly, 2 * apex - lx + 1.2, ly + 3.2, roof.shade(0.35), 0.6)
            }
        }
        return (fx, top, apex)
    }

    // MARK: dispatch

    static func villagePlant(_ id: String, rare: Bool) -> ArtImage? {
        switch id {
        case "hut": return hut(rare)
        case "campfire": return campfire(rare)
        case "vwell": return villageWell(rare)
        case "veggiepatch": return veggiepatch(rare)
        case "woodshed": return woodshed(rare)
        case "woodhouse": return woodhouse(rare)
        case "pen": return pen()
        case "bigpatch": return bigpatch(rare)
        case "bakery": return bakery(rare)
        case "squareoak": return squareoak(rare)
        case "stonehouse": return stonehouse(rare)
        case "forge": return forge()
        case "market": return market()
        case "stonebridge": return stonebridge(rare)
        case "inn": return inn(rare)
        case "belltower": return belltower(rare)
        case "squarefountain": return squarefountain(rare)
        case "stage": return stage()
        case "clocktower": return clocktower(rare)
        case "castle": return castle()
        case "lighthouse": return lighthouse()
        default: return nil
        }
    }

    // MARK: Accampamento

    static func hut(_ rare: Bool) -> ArtImage {
        var r = RNG("hut\(rare)")
        return Paint.image(58, 56, base: 8) { g in
            let gy: CGFloat = 48
            let c = cottage(g, cx: 29, gy: gy, w: 30, wallH: 13, roofH: 22, wall: UIColor(hex: 0xD8B98A), roof: UIColor(hex: 0xD9AE52),
                            tex: .wattle, depth: 9, thatch: true)
            door(g, c.apex - 4, gy, 8, 12, UIColor(hex: 0x6A4A32))
            Paint.fill(g, Paint.circle(c.apex, c.top - 9, 2.2), UIColor(hex: 0x4A3424))
            if rare {
                for _ in 0..<16 {
                    let t = r.range(0.1, 0.95), left = r.chance(0.5)
                    let x = c.apex + (left ? -1 : 1) * 17 * (1 - t) * r.range(0.6, 1), y = c.top + 1 - 23 * t
                    blossom(g, x, y, 1.1, UIColor(hex: [0xF27AA8, 0xFFFFFF, 0xF6C82E, 0xB58BE0][r.int(4)]), center: UIColor(hex: 0xF2C14E))
                }
            }
        }
    }

    static func campfire(_ rare: Bool) -> ArtImage {
        var r = RNG("campfire")
        return Paint.image(40, 40, base: 9) { g in
            let cx: CGFloat = 20, gy: CGFloat = 30
            Paint.fill(g, Paint.ellipse(cx, gy + 1, 15, 5), UIColor(hex: 0x2E3A2A, alpha: 0.22))
            Paint.fill(g, Paint.ellipse(cx, gy, 11, 4), UIColor(hex: 0x4A4038))
            for i in 0..<9 {
                let a = CGFloat(i) / 9 * 6.283
                stone(g, cx + cos(a) * 12, gy + sin(a) * 4.4, r.range(2.2, 3), UIColor(hex: [0x9A948C, 0xB0AAA0, 0x847E78][i % 3]))
            }
            let wood = UIColor(hex: 0x7A5234)
            for (x0, x1) in [(-8.0, 6.0), (8.0, -6.0)] as [(CGFloat, CGFloat)] {
                vline(g, cx + x0, gy + 1, cx + x1, gy - 6, wood.shade(0.2), 3.4)
                vline(g, cx + x0, gy + 0.4, cx + x1, gy - 6.6, wood.light(0.15), 1.2)
            }
            let hot = rare ? [UIColor(hex: 0x3A8AF2), UIColor(hex: 0x7AD8FF), UIColor(hex: 0xE8FAFF)] : [UIColor(hex: 0xF2643A), UIColor(hex: 0xFFB03A), UIColor(hex: 0xFFF0A0)]
            Paint.radial(g, [hot[1].alpha(0.5), hot[1].alpha(0)], CGPoint(x: cx, y: gy - 8), 16, clip: nil)
            for (k, s) in ([1.0, 0.68, 0.38] as [CGFloat]).enumerated() {
                let f = CGMutablePath()
                f.move(to: CGPoint(x: cx - 6 * s, y: gy - 3))
                f.addQuadCurve(to: CGPoint(x: cx + 1 * s, y: gy - 3 - 19 * s), control: CGPoint(x: cx - 8 * s, y: gy - 12 * s))
                f.addQuadCurve(to: CGPoint(x: cx + 6 * s, y: gy - 3), control: CGPoint(x: cx + 8 * s, y: gy - 9 * s))
                f.addQuadCurve(to: CGPoint(x: cx - 6 * s, y: gy - 3), control: CGPoint(x: cx, y: gy + 1))
                Paint.fill(g, f, hot[k])
            }
            for _ in 0..<4 { Paint.fill(g, Paint.circle(cx + r.range(-7, 7), gy - r.range(18, 26), 0.6), hot[2]) }
        }
    }

    static func villageWell(_ rare: Bool) -> ArtImage {
        var r = RNG("vwell\(rare)")
        return Paint.image(46, 60, base: 8) { g in
            let gy: CGFloat = 52, cx: CGFloat = 23
            Paint.fill(g, Paint.ellipse(cx, gy, 17, 3.4), UIColor(hex: 0x2E3A2A, alpha: 0.2))
            let wood = UIColor(hex: 0x7A5A3E), stoneC = UIColor(hex: 0xB4AEA4)
            for x in [10.0, 36.0] as [CGFloat] {
                Paint.fill(g, vr(x - 1.3, 14, 2.6, 24), wood)
                Paint.fill(g, vr(x - 1.3, 14, 1, 24), wood.light(0.2))
            }
            // Il rullo con la corda e la manovella
            Paint.fill(g, CGPath(roundedRect: CGRect(x: 10, y: 20, width: 26, height: 3.4), cornerWidth: 1.6, cornerHeight: 1.6, transform: nil), wood.light(0.1))
            for k in 0..<4 { vline(g, 19 + CGFloat(k) * 2, 20, 19 + CGFloat(k) * 2, 23.4, UIColor(hex: 0xD8C89A), 0.7) }
            vline(g, 36, 21.7, 40, 21.7, UIColor(hex: 0x5A5A62), 1)
            vline(g, 40, 21.7, 40, 26, UIColor(hex: 0x5A5A62), 1)
            vline(g, cx, 23, cx, 31, UIColor(hex: 0xD8C89A), 0.6)
            Paint.fill(g, vpoly([(cx - 2.6, 31), (cx + 2.6, 31), (cx + 2, 36), (cx - 2, 36)]), UIColor(hex: 0x9A6A42))
            // Tettuccio di scandole
            let roof = UIColor(hex: 0x5E7A6A)
            let tp = vpoly([(4, 16), (cx, 5), (42, 16), (40, 18), (6, 18)])
            Paint.fill(g, tp, roof)
            Paint.clipped(g, tp) {
                Paint.fill(g, vr(cx, 4, 20, 16), roof.shade(0.2))
                for k in 1..<4 { vline(g, 4, 5 + CGFloat(k) * 3.4, 42, 5 + CGFloat(k) * 3.4, roof.shade(0.4).alpha(0.6), 0.5) }
            }
            // Il muretto tondo
            let body = CGMutablePath()
            body.addRect(CGRect(x: 9, y: 37, width: 28, height: 13))
            body.addEllipse(in: CGRect(x: 9, y: 45, width: 28, height: 9))
            Paint.fill(g, body, stoneC)
            Paint.clipped(g, body) {
                Paint.fill(g, vr(26, 35, 14, 22), stoneC.shade(0.2))
                wallTex(g, CGRect(x: 9, y: 38, width: 28, height: 18), stoneC, .stone)
            }
            Paint.fill(g, Paint.ellipse(cx, 37, 14, 4.4), stoneC.light(0.18))
            Paint.fill(g, Paint.ellipse(cx, 37.4, 11, 3.2), UIColor(hex: 0x1E2A3A))
            Paint.fill(g, Paint.ellipse(cx - 2, 37.2, 4, 0.8), UIColor(hex: 0x6AA8C8, alpha: 0.6))
            if rare {
                for _ in 0..<26 {
                    let x = r.chance(0.5) ? r.range(7, 14) : r.range(32, 39)
                    leaf(g, x, r.range(14, 52), r.range(0, 6.28), 3, UIColor(hex: [0x4E8E44, 0x6AB252, 0x3E7A3A][r.int(3)]))
                }
            }
        }
    }

    /// Un cespo tondo visto dall'alto: cavolo, insalata o un ciuffo di foglie.
    private static func cabbage(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ c: UIColor) {
        Paint.fill(g, Paint.ellipse(x, y, s, s * 0.7), c.shade(0.25))
        Paint.fill(g, Paint.ellipse(x - s * 0.1, y - s * 0.15, s * 0.8, s * 0.55), c)
        Paint.fill(g, Paint.ellipse(x - s * 0.2, y - s * 0.25, s * 0.4, s * 0.28), c.light(0.35))
    }

    /// Un'aiuola rialzata in prospettiva: bordo di assi e terra scura.
    private static func bed(_ g: CGContext, cx: CGFloat, cy: CGFloat, hw: CGFloat, hh: CGFloat) -> CGPath {
        let rim = vpoly([(cx - hw, cy), (cx, cy - hh), (cx + hw, cy), (cx, cy + hh)])
        Paint.fill(g, vpoly([(cx - hw, cy), (cx, cy + hh), (cx, cy + hh + 3), (cx - hw, cy + 3)]), UIColor(hex: 0x9A7448))
        Paint.fill(g, vpoly([(cx + hw, cy), (cx, cy + hh), (cx, cy + hh + 3), (cx + hw, cy + 3)]), UIColor(hex: 0x7A5836))
        Paint.fill(g, rim, UIColor(hex: 0xB08A5A))
        let soil = vpoly([(cx - hw + 3, cy), (cx, cy - hh + 1.5), (cx + hw - 3, cy), (cx, cy + hh - 1.5)])
        Paint.fill(g, soil, UIColor(hex: 0x6E4E36))
        return soil
    }

    static func veggiepatch(_ rare: Bool) -> ArtImage {
        Paint.image(48, 34, base: 15) { g in
            let cx: CGFloat = 24, cy: CGFloat = 18
            _ = bed(g, cx: cx, cy: cy, hw: 22, hh: 11)
            for row in 0..<3 {
                for k in 0..<3 {
                    let x = cx - 9 + CGFloat(k) * 6 + CGFloat(row) * 3.4, y = cy - 3 + CGFloat(row) * 3.2 - CGFloat(k) * 1.6
                    if rare {
                        cabbage(g, x, y, 2.6, UIColor(hex: 0x4E9A44))
                        Paint.fill(g, Paint.circle(x + 1, y + 0.6, 1), UIColor(hex: 0xE23A3A))
                        Paint.fill(g, Paint.circle(x - 1.2, y + 0.9, 0.8), UIColor(hex: 0xF25A5A))
                    } else {
                        cabbage(g, x, y, 2.8, UIColor(hex: row == 1 ? 0x8ACC6A : 0x5EA850))
                    }
                }
            }
            // Il cartellino
            vline(g, cx + 16, cy + 3, cx + 16, cy - 4, UIColor(hex: 0x8A6A44), 0.9)
            Paint.fill(g, vr(cx + 13.5, cy - 7, 5, 3.4), UIColor(hex: 0xF4EEE0))
        }
    }

    static func woodshed(_ rare: Bool) -> ArtImage {
        Paint.image(52, 46, base: 8) { g in
            let gy: CGFloat = 38
            Paint.fill(g, Paint.ellipse(26, gy, 22, 3.6), UIColor(hex: 0x2E3A2A, alpha: 0.2))
            let post = UIColor(hex: 0x7A5A3E)
            let bark = UIColor(hex: rare ? 0xE8E4DC : 0x8A6240), cut = UIColor(hex: rare ? 0xF6EAD0 : 0xE2B880)
            Paint.fill(g, vr(8, 14, 36, gy - 14), UIColor(hex: 0x4A3626))
            for row in 0..<4 {
                for k in 0..<6 {
                    let x = 11.5 + CGFloat(k) * 5.8 + (row % 2 == 0 ? 0 : 2.6), y = gy - 3 - CGFloat(row) * 5.4
                    guard x < 42 else { continue }
                    Paint.fill(g, Paint.circle(x, y, 2.9), bark)
                    Paint.fill(g, Paint.circle(x, y, 2.2), cut)
                    Paint.stroke(g, Paint.circle(x, y, 1.1), cut.shade(0.25), 0.4)
                    if rare && (k + row) % 3 == 0 { vline(g, x - 2.6, y - 1.5, x - 1.8, y - 1.5, UIColor(hex: 0x3A3A3A), 0.6) }
                }
            }
            for x in [8.0, 44.0] as [CGFloat] {
                Paint.fill(g, vr(x - 1.5, 12, 3, gy - 12), post)
                Paint.fill(g, vr(x - 1.5, 12, 1.1, gy - 12), post.light(0.2))
            }
            // Tettoia a una falda
            let roof = UIColor(hex: 0x8A4E3A)
            let rp = vpoly([(3, 16), (47, 8), (49, 11), (5, 19)])
            Paint.fill(g, vpoly([(3, 16), (47, 8), (47, 5.5), (3, 13.5)]), roof.light(0.1))
            Paint.fill(g, rp, roof.shade(0.2))
            // L'ascia nel ceppo
            Paint.fill(g, Paint.ellipse(46, gy + 1, 4, 1.8), UIColor(hex: 0xE2B880))
            Paint.fill(g, vr(42, gy + 1, 8, 3), UIColor(hex: 0x8A6240))
            vline(g, 46, gy, 50, gy - 9, UIColor(hex: 0x9A7448), 1.1)
            Paint.fill(g, vpoly([(44.6, gy - 1), (47.8, gy - 3), (48.6, gy - 0.4), (45.6, gy + 1)]), UIColor(hex: 0xB8BEC8))
        }
    }

    // MARK: Prime case

    static func woodhouse(_ rare: Bool) -> ArtImage {
        Paint.image(66, 70, base: 8) { g in
            let gy: CGFloat = 62
            let wall = UIColor(hex: rare ? 0x7FB2DC : 0xC08A56), roof = UIColor(hex: rare ? 0x4A5A78 : 0x9A4A38)
            let c = cottage(g, cx: 33, gy: gy, w: 40, wallH: 24, roofH: 20, wall: wall, roof: roof, tex: .planks,
                            chimney: UIColor(hex: 0xA89C90))
            door(g, c.x + 5, gy, 9, 15, UIColor(hex: rare ? 0xF4EEE0 : 0x6A4A32))
            window(g, c.x + 22, gy - 17, 9, 8, shutters: UIColor(hex: rare ? 0xF4EEE0 : 0x5E8A5A))
            window(g, c.apex - 3, c.top - 9, 6, 6)
            Paint.fill(g, vr(c.x + 3, gy - 1, 13, 1.6), UIColor(hex: 0x9A948C))
        }
    }

    static func pen() -> ArtImage {
        var r = RNG("pen")
        return Paint.image(68, 44, base: 18) { g in
            let cx: CGFloat = 34, cy: CGFloat = 24
            let wood = UIColor(hex: 0xA8845A)
            Paint.fill(g, vpoly([(cx - 30, cy), (cx, cy - 15), (cx + 30, cy), (cx, cy + 15)]), UIColor(hex: 0xE2C478))
            for _ in 0..<26 {
                let p = spot(&r, cx, cy, 20, 9)
                vline(g, p.x, p.y, p.x + r.range(-2.5, 2.5), p.y - r.range(0.5, 1.5), UIColor(hex: 0xC8A450), 0.6)
            }
            func fence(_ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat), gap: Bool) {
                for k in 0...4 {
                    let t = CGFloat(k) / 4
                    if gap && k == 2 { continue }
                    let x = a.0 + (b.0 - a.0) * t, y = a.1 + (b.1 - a.1) * t
                    Paint.fill(g, vr(x - 1, y - 9, 2, 9.5), wood.shade(0.15))
                    Paint.fill(g, Paint.ellipse(x, y - 9, 1, 0.5), wood.light(0.25))
                }
                for dy in [-7.0, -3.5] as [CGFloat] {
                    if gap {
                        vline(g, a.0, a.1 + dy, a.0 + (b.0 - a.0) * 0.28, a.1 + (b.1 - a.1) * 0.28 + dy, wood, 1.5)
                        vline(g, a.0 + (b.0 - a.0) * 0.72, a.1 + (b.1 - a.1) * 0.72 + dy, b.0, b.1 + dy, wood, 1.5)
                    } else {
                        vline(g, a.0, a.1 + dy, b.0, b.1 + dy, wood, 1.5)
                    }
                }
            }
            fence((cx - 30, cy), (cx, cy - 15), gap: false)
            fence((cx, cy - 15), (cx + 30, cy), gap: false)
            // Mangiatoia e secchio
            Paint.fill(g, vpoly([(cx - 4, cy - 6), (cx + 10, cy - 6), (cx + 8, cy - 1), (cx - 2, cy - 1)]), UIColor(hex: 0x8A6240))
            Paint.fill(g, Paint.ellipse(cx + 3, cy - 6, 7, 1.6), UIColor(hex: 0xE8CC6A))
            Paint.fill(g, vpoly([(cx - 14, cy + 1), (cx - 9, cy + 1), (cx - 10, cy + 6), (cx - 13, cy + 6)]), UIColor(hex: 0x8A9AAA))
            Paint.fill(g, Paint.ellipse(cx - 11.5, cy + 1, 2.5, 0.9), UIColor(hex: 0x6AA8C8))
            fence((cx - 30, cy), (cx, cy + 15), gap: false)
            fence((cx, cy + 15), (cx + 30, cy), gap: true)
        }
    }

    static func bigpatch(_ rare: Bool) -> ArtImage {
        var r = RNG("bigpatch\(rare)")
        return Paint.image(64, 46, base: 17) { g in
            let cx: CGFloat = 32, cy: CGFloat = 28
            _ = bed(g, cx: cx, cy: cy, hw: 30, hh: 15)
            let blooms: [UInt32] = [0xF27AA8, 0xF6C82E, 0xB58BE0, 0xFFFFFF, 0xF2843A]
            // Pali dei fagioli, in fondo
            for k in 0..<4 {
                let x = cx - 9 + CGFloat(k) * 6, y = cy - 7 + CGFloat(k) * 1.4
                vline(g, x, y, x + 1.5, y - 16, UIColor(hex: 0x9A7448), 0.9)
                vline(g, x + 3.4, y + 0.6, x + 1.5, y - 16, UIColor(hex: 0x9A7448), 0.9)
                for j in 0..<5 {
                    let t = CGFloat(j) / 5
                    if rare { blossom(g, x + 1.6 + r.range(-1.6, 1.6), y - 2 - 13 * t, 1.2, UIColor(hex: blooms[(k + j) % 5]), center: UIColor(hex: 0xF2C14E)) }
                    else { leaf(g, x + 1.6, y - 2 - 13 * t, r.range(0, 6.28), 3.4, UIColor(hex: j % 2 == 0 ? 0x5EA850 : 0x7CC260)) }
                }
            }
            for row in 0..<3 {
                for k in 0..<5 {
                    let x = cx - 16 + CGFloat(k) * 6 + CGFloat(row) * 4, y = cy + 1 + CGFloat(row) * 3.4 - CGFloat(k) * 1.5
                    if rare {
                        cabbage(g, x, y, 2.4, UIColor(hex: 0x5EA850))
                        blossom(g, x, y - 1.6, 1.4, UIColor(hex: blooms[(row * 2 + k) % 5]), center: UIColor(hex: 0xF2C14E))
                    } else if row == 0 {
                        cabbage(g, x, y, 2.6, UIColor(hex: 0x5EA850))
                        Paint.fill(g, Paint.circle(x + 0.8, y, 1.1), UIColor(hex: 0xE23A2E))
                    } else if row == 1 {
                        cabbage(g, x, y, 3, UIColor(hex: 0x8ACC6A))
                    } else {
                        cabbage(g, x, y, 2.2, UIColor(hex: 0x4E9A44))
                        pumpkin(g, x + 1, y + 0.6, 2.2, 1.7, UIColor(hex: 0xF2943A))
                    }
                }
            }
        }
    }

    /// Una pagnotta: per l'insegna e le ceste del forno.
    private static func loaf(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
        Paint.fill(g, Paint.ellipse(x, y, s, s * 0.62), UIColor(hex: 0xC8843A))
        Paint.fill(g, Paint.ellipse(x - s * 0.1, y - s * 0.15, s * 0.75, s * 0.4), UIColor(hex: 0xE8B060))
        for k in -1...1 { vline(g, x + CGFloat(k) * s * 0.4 - 0.4, y - s * 0.3, x + CGFloat(k) * s * 0.4 + 0.4, y + s * 0.1, UIColor(hex: 0x9A5E22), 0.5) }
    }

    static func bakery(_ rare: Bool) -> ArtImage {
        Paint.image(70, 74, base: 8) { g in
            let gy: CGFloat = 66
            let c = cottage(g, cx: 35, gy: gy, w: 44, wallH: 25, roofH: 21, wall: UIColor(hex: 0xF2E4C8), roof: UIColor(hex: 0xC8643A),
                            tex: .plaster, chimney: UIColor(hex: 0xB0766A))
            // La bocca del forno, accesa
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: c.x + 24, y: gy - 3))
            mouth.addLine(to: CGPoint(x: c.x + 24, y: gy - 11))
            mouth.addQuadCurve(to: CGPoint(x: c.x + 38, y: gy - 11), control: CGPoint(x: c.x + 31, y: gy - 19))
            mouth.addLine(to: CGPoint(x: c.x + 38, y: gy - 3))
            mouth.closeSubpath()
            Paint.stroke(g, mouth, UIColor(hex: 0xB0766A), 2.6)
            Paint.fill(g, mouth, UIColor(hex: 0x3A1E14))
            Paint.radial(g, [UIColor(hex: 0xFFC84A), UIColor(hex: 0xF2643A), UIColor(hex: 0x3A1E14, alpha: 0)], CGPoint(x: c.x + 31, y: gy - 4), 9, clip: mouth)
            door(g, c.x + 5, gy, 9, 15, UIColor(hex: 0x7A9A6A))
            // Tendina a righe
            for k in 0..<5 {
                Paint.fill(g, vr(c.x + 3 + CGFloat(k) * 2.8, gy - 20, 2.8, 4), UIColor(hex: k % 2 == 0 ? 0xE2503E : 0xFAF4EA))
            }
            window(g, c.apex - 3, c.top - 10, 6, 6)
            // L'insegna con la pagnotta
            let sign = UIColor(hex: rare ? 0xF2C84A : 0x8A5A3A)
            vline(g, c.x + 44, c.top + 5, c.x + 52, c.top + 5, UIColor(hex: 0x4A4A52), 1)
            Paint.fill(g, Paint.ellipse(c.x + 49, c.top + 11, 5, 4.4), sign)
            Paint.stroke(g, Paint.ellipse(c.x + 49, c.top + 11, 5, 4.4), sign.shade(0.4), 0.7)
            loaf(g, c.x + 49, c.top + 11, 3)
            if rare { for (dx, dy) in [(-6.0, -5.0), (6.0, 4.0)] as [(CGFloat, CGFloat)] { star(g, c.x + 49 + dx, c.top + 11 + dy, 1.6, UIColor(hex: 0xFFF2B0)) } }
        }
    }

    static func squareoak(_ rare: Bool) -> ArtImage {
        let tree = oak(rare ? 0xE8B83A : 0x5E9E48, rare: false, scale: 1)
        let w = tree.size.width, h = tree.size.height
        return Paint.image(w + 12, h + 4, base: tree.anchor.y * h + 4) { g in
            tree.image.draw(in: CGRect(x: 6, y: 0, width: w, height: h))
            let gy = h - tree.anchor.y * h, cx = w / 2 + 6
            // La panchina che gira intorno al tronco
            let wood = UIColor(hex: 0xA8845A)
            Paint.fill(g, Paint.ellipse(cx, gy + 1.5, 20, 5), UIColor(hex: 0x2E3A2A, alpha: 0.18))
            for x in [-15.0, 15.0, -6.0, 6.0] as [CGFloat] { Paint.fill(g, vr(cx + x - 0.8, gy - 3, 1.6, 4.5), wood.shade(0.35)) }
            let seat = CGMutablePath()
            seat.addEllipse(in: CGRect(x: cx - 18, y: gy - 7.5, width: 36, height: 9))
            Paint.fill(g, seat, wood)
            Paint.fill(g, Paint.ellipse(cx, gy - 3.6, 17, 3.6), wood.light(0.2))
            Paint.fill(g, Paint.ellipse(cx, gy - 5, 8, 2), UIColor(hex: 0x6A4A32))
            Paint.stroke(g, seat, wood.shade(0.4), 0.6)
        }
    }

    // MARK: Borgo

    static func stonehouse(_ rare: Bool) -> ArtImage {
        Paint.image(70, 88, base: 8) { g in
            let gy: CGFloat = 80
            let wall = UIColor(hex: rare ? 0xE8BCAC : 0xC2B8A8), roof = UIColor(hex: 0xB8563A)
            let shut = UIColor(hex: rare ? 0xF4EEE0 : 0x4E7E5A)
            let c = cottage(g, cx: 35, gy: gy, w: 42, wallH: 42, roofH: 20, wall: wall, roof: roof, tex: .stone,
                            chimney: UIColor(hex: 0x9A9088))
            door(g, c.apex - 5, gy, 10, 16, UIColor(hex: 0x6A4A32))
            window(g, c.x + 6, gy - 16, 6, 8, shutters: shut)
            window(g, c.x + 30, gy - 16, 6, 8, shutters: shut)
            window(g, c.x + 6, gy - 36, 6, 8, shutters: shut, box: true)
            window(g, c.x + 30, gy - 36, 6, 8, shutters: shut, box: true)
            // Il balcone coi gerani
            Paint.fill(g, vr(c.apex - 8, gy - 26, 16, 2), UIColor(hex: 0x8A8078))
            for k in 0..<5 { vline(g, c.apex - 7 + CGFloat(k) * 3.5, gy - 32, c.apex - 7 + CGFloat(k) * 3.5, gy - 26, UIColor(hex: 0x3A3A42), 0.7) }
            vline(g, c.apex - 8, gy - 32, c.apex + 8, gy - 32, UIColor(hex: 0x3A3A42), 0.9)
            Paint.fill(g, vr(c.apex - 3, gy - 38, 6, 12), UIColor(hex: 0xFFE7A0))
            Paint.stroke(g, vr(c.apex - 3, gy - 38, 6, 12), UIColor(hex: 0xF4EEE0), 0.9)
            for k in 0..<5 { Paint.fill(g, Paint.circle(c.apex - 6.5 + CGFloat(k) * 3.2, gy - 32.5, 1.5), UIColor(hex: k % 2 == 0 ? 0xE23A3A : 0xF27AA8)) }
            window(g, c.apex - 2.5, c.top - 10, 5, 5)
        }
    }

    static func forge() -> ArtImage {
        Paint.image(70, 66, base: 8) { g in
            let gy: CGFloat = 58
            let c = cottage(g, cx: 33, gy: gy, w: 42, wallH: 23, roofH: 17, wall: UIColor(hex: 0x8E867E), roof: UIColor(hex: 0x4A4A58),
                            tex: .stone, chimney: UIColor(hex: 0x6A625C))
            // L'arco aperto, con il fuoco dentro
            let arch = CGMutablePath()
            arch.move(to: CGPoint(x: c.x + 6, y: gy))
            arch.addLine(to: CGPoint(x: c.x + 6, y: gy - 12))
            arch.addQuadCurve(to: CGPoint(x: c.x + 28, y: gy - 12), control: CGPoint(x: c.x + 17, y: gy - 24))
            arch.addLine(to: CGPoint(x: c.x + 28, y: gy))
            arch.closeSubpath()
            Paint.fill(g, arch, UIColor(hex: 0x2A1E1E))
            Paint.radial(g, [UIColor(hex: 0xFFD05A), UIColor(hex: 0xF2643A, alpha: 0.8), UIColor(hex: 0x2A1E1E, alpha: 0)], CGPoint(x: c.x + 12, y: gy - 5), 13, clip: arch)
            Paint.stroke(g, arch, UIColor(hex: 0x5A544E), 1.6)
            // L'incudine sul ceppo, davanti
            let ax = c.x + 33, iron = UIColor(hex: 0x3E4048)
            Paint.fill(g, vr(ax - 2.5, gy - 5, 5, 6), UIColor(hex: 0x8A6240))
            Paint.fill(g, vpoly([(ax - 6, gy - 9), (ax + 4, gy - 9), (ax + 3, gy - 7), (ax + 1.5, gy - 7), (ax + 1.5, gy - 5), (ax - 2, gy - 5), (ax - 2, gy - 7), (ax - 3.5, gy - 7)]), iron)
            vline(g, ax - 5, gy - 9.2, ax + 3.5, gy - 9.2, iron.light(0.4), 0.6)
            // Il ferro di cavallo appeso
            let shoe = CGMutablePath()
            shoe.addArc(center: CGPoint(x: c.apex, y: c.top - 7), radius: 2.6, startAngle: 0.5, endAngle: .pi - 0.5, clockwise: true)
            Paint.stroke(g, shoe, UIColor(hex: 0xC8CCD4), 1.3)
            // Il secchio dell'acqua
            Paint.fill(g, vpoly([(c.x - 3, gy - 5), (c.x + 3, gy - 5), (c.x + 2, gy + 1), (c.x - 2, gy + 1)]), UIColor(hex: 0x7A5A3E))
            Paint.fill(g, Paint.ellipse(c.x, gy - 5, 3, 1), UIColor(hex: 0x6AA8C8))
        }
    }

    static func market() -> ArtImage {
        Paint.image(80, 54, base: 9) { g in
            let gy: CGFloat = 45
            Paint.fill(g, Paint.ellipse(40, gy, 36, 4.4), UIColor(hex: 0x2E3A2A, alpha: 0.2))
            let stalls: [(CGFloat, CGFloat, UInt32, [UInt32])] = [
                (17, -3, 0xE2503E, [0xE23A2E, 0xF2943A, 0x8ACC6A]), (40, 0, 0x4E8AC8, [0xF2D84A, 0xF6E8B0, 0xE8B060]), (63, -3, 0xF2B83A, [0xB58BE0, 0xF27AA8, 0x6FB0D8]),
            ]
            for (x, dy, awning, goods) in stalls {
                let y = gy + dy
                let wood = UIColor(hex: 0x9A7448)
                for px in [-9.0, 9.0] as [CGFloat] { Paint.fill(g, vr(x + px - 0.8, y - 24, 1.6, 24), wood.shade(0.2)) }
                // Il banco con le cassette
                Paint.fill(g, vr(x - 10, y - 10, 20, 10), wood)
                Paint.fill(g, vr(x - 10, y - 10, 20, 2), wood.light(0.25))
                wallTex(g, CGRect(x: x - 10, y: y - 8, width: 20, height: 8), wood, .planks)
                for k in 0..<3 {
                    let bx = x - 6.5 + CGFloat(k) * 6.5
                    Paint.fill(g, vr(bx - 2.6, y - 13.5, 5.2, 3.5), UIColor(hex: 0xC8A070))
                    for j in 0..<3 { Paint.fill(g, Paint.circle(bx - 1.6 + CGFloat(j) * 1.6, y - 14, 1.2), UIColor(hex: goods[k])) }
                }
                // La tenda a righe, con il bordo a smerli
                let tent = vpoly([(x - 12, y - 22), (x - 9, y - 30), (x + 9, y - 30), (x + 12, y - 22)])
                Paint.fill(g, tent, UIColor(hex: awning))
                Paint.clipped(g, tent) {
                    for k in 0..<4 { Paint.fill(g, vpoly([(x - 9 + CGFloat(k) * 6 - 3 + 3, y - 30), (x - 9 + CGFloat(k) * 6 + 3, y - 30), (x - 12 + CGFloat(k) * 8 + 4, y - 22), (x - 12 + CGFloat(k) * 8, y - 22)]), UIColor(hex: 0xFAF4EA)) }
                }
                for k in 0..<6 { Paint.fill(g, Paint.circle(x - 10 + CGFloat(k) * 4, y - 22, 2), UIColor(hex: k % 2 == 0 ? awning : 0xFAF4EA)) }
            }
        }
    }

    static func stonebridge(_ rare: Bool) -> ArtImage {
        Paint.image(80, rare ? 58 : 46, base: 18) { g in
            let cx: CGFloat = 40, cy: CGFloat = rare ? 38 : 26
            // Il ruscello
            let water = CGMutablePath()
            water.move(to: CGPoint(x: cx - 1, y: cy - 16))
            water.addQuadCurve(to: CGPoint(x: cx - 15, y: cy + 14), control: CGPoint(x: cx - 13, y: cy - 4))
            water.addQuadCurve(to: CGPoint(x: cx + 9, y: cy + 16), control: CGPoint(x: cx - 4, y: cy + 21))
            water.addQuadCurve(to: CGPoint(x: cx + 15, y: cy - 13), control: CGPoint(x: cx + 17, y: cy + 2))
            water.addQuadCurve(to: CGPoint(x: cx - 1, y: cy - 16), control: CGPoint(x: cx + 8, y: cy - 19))
            water.closeSubpath()
            Paint.stroke(g, water, UIColor(hex: 0x86B850), 4)
            Paint.linear(g, water, [UIColor(hex: 0x4E92A8), UIColor(hex: 0x96D2D8)], CGPoint(x: cx, y: cy - 16), CGPoint(x: cx, y: cy + 17))
            for (x, y) in [(-2.0, -8.0), (4.0, 3.0), (-6.0, 10.0)] as [(CGFloat, CGFloat)] { Paint.fill(g, Paint.ellipse(cx + x, cy + y, 4, 0.7), UIColor.white.alpha(0.45)) }
            // L'arco di pietra
            let stoneC = UIColor(hex: 0xB4AEA4)
            let arch = CGMutablePath()
            arch.move(to: CGPoint(x: cx - 34, y: cy + 4))
            arch.addQuadCurve(to: CGPoint(x: cx + 34, y: cy + 4), control: CGPoint(x: cx, y: cy - 20))
            arch.addLine(to: CGPoint(x: cx + 34, y: cy + 9))
            arch.addLine(to: CGPoint(x: cx + 13, y: cy + 9))
            arch.addQuadCurve(to: CGPoint(x: cx - 13, y: cy + 9), control: CGPoint(x: cx, y: cy - 8))
            arch.addLine(to: CGPoint(x: cx - 34, y: cy + 9))
            arch.closeSubpath()
            Paint.fill(g, Paint.ellipse(cx, cy + 9, 30, 3), UIColor(hex: 0x2E3A2A, alpha: 0.18))
            Paint.fill(g, arch, stoneC)
            Paint.clipped(g, arch) {
                wallTex(g, CGRect(x: cx - 34, y: cy - 12, width: 68, height: 22), stoneC, .stone)
                Paint.fill(g, vr(cx + 8, cy - 14, 30, 26), stoneC.shade(0.5).alpha(0.25))
            }
            let top = CGMutablePath()
            top.move(to: CGPoint(x: cx - 34, y: cy + 4))
            top.addQuadCurve(to: CGPoint(x: cx + 34, y: cy + 4), control: CGPoint(x: cx, y: cy - 20))
            Paint.stroke(g, top, stoneC.light(0.25), 2.2)
            if rare {
                let wood = UIColor(hex: 0x9A5A3E)
                for x in [-20.0, -7.0, 7.0, 20.0] as [CGFloat] {
                    let by = cy + 4 - 12 * (1 - (x / 34) * (x / 34))
                    Paint.fill(g, vr(cx + x - 1, by - 14, 2, 14), wood.shade(0.2))
                }
                let roof = vpoly([(cx - 26, cy - 14), (cx - 18, cy - 24), (cx + 18, cy - 24), (cx + 26, cy - 14)])
                Paint.fill(g, roof, UIColor(hex: 0x8A3E32))
                Paint.clipped(g, roof) { for k in 1..<3 { vline(g, cx - 26, cy - 24 + CGFloat(k) * 3.4, cx + 26, cy - 24 + CGFloat(k) * 3.4, UIColor(hex: 0x5A2620, alpha: 0.6), 0.5) } }
                vline(g, cx - 26, cy - 14, cx + 26, cy - 14, UIColor(hex: 0x5A2620), 1.2)
                for x in [-13.0, 0.0, 13.0] as [CGFloat] { Paint.fill(g, Paint.circle(cx + x, cy - 11.5, 1.3), UIColor(hex: 0xFFD27A)) }
            }
        }
    }

    static func inn(_ rare: Bool) -> ArtImage {
        Paint.image(82, 86, base: 8) { g in
            let gy: CGFloat = 78
            let c = cottage(g, cx: 40, gy: gy, w: 54, wallH: 38, roofH: 22, wall: UIColor(hex: 0xF4ECD8), roof: UIColor(hex: 0x7A4A36),
                            tex: .plaster, depth: 11, chimney: UIColor(hex: 0xA89C90))
            // Il piano terra di pietra e le travi a vista sopra
            let stoneC = UIColor(hex: 0xB8AE9E), beam = UIColor(hex: 0x5A3E2C)
            Paint.fill(g, vr(c.x, gy - 18, 54, 18), stoneC)
            Paint.clipped(g, vr(c.x, gy - 18, 54, 18)) { wallTex(g, CGRect(x: c.x, y: gy - 18, width: 54, height: 18), stoneC, .stone) }
            Paint.fill(g, vr(c.x, gy - 19.5, 54, 2), beam)
            for x in [0.0, 18.0, 36.0, 52.4] as [CGFloat] { Paint.fill(g, vr(c.x + x, c.top, 1.6, 19), beam) }
            vline(g, c.x + 1, c.top + 1, c.x + 18, gy - 20, beam, 1.2)
            vline(g, c.x + 53, c.top + 1, c.x + 37, gy - 20, beam, 1.2)
            vline(g, c.x + 6, c.top, c.apex, c.top - 16, beam, 1.2)
            vline(g, c.x + 48, c.top, c.apex, c.top - 16, beam, 1.2)
            door(g, c.apex - 6, gy, 12, 16, UIColor(hex: 0x7A3E2E))
            window(g, c.x + 6, gy - 14, 8, 8)
            window(g, c.x + 40, gy - 14, 8, 8)
            window(g, c.x + 6, gy - 34, 7, 8, box: true)
            window(g, c.apex - 3.5, gy - 34, 7, 8, box: true)
            window(g, c.x + 41, gy - 34, 7, 8, box: true)
            window(g, c.apex - 2.5, c.top - 12, 5, 5)
            // La lanterna e l'insegna che pende
            Paint.fill(g, Paint.circle(c.apex + 9, gy - 14, 1.8), UIColor(hex: 0xFFD27A))
            Paint.stroke(g, Paint.circle(c.apex + 9, gy - 14, 1.8), UIColor(hex: 0x3A3A42), 0.6)
            let sx = c.x + 54
            vline(g, sx, gy - 30, sx + 10, gy - 30, UIColor(hex: 0x3A3A42), 1)
            let board = CGPath(roundedRect: CGRect(x: sx + 2, y: gy - 28, width: 9, height: 10), cornerWidth: 1.5, cornerHeight: 1.5, transform: nil)
            Paint.fill(g, board, UIColor(hex: rare ? 0x3A5A7A : 0x6A4A32))
            Paint.stroke(g, board, UIColor(hex: 0xF2C84A), 0.7)
            if rare {
                // Il gallo d'oro
                Paint.fill(g, Paint.ellipse(sx + 6.5, gy - 22, 2.6, 2), UIColor(hex: 0xF2C84A))
                Paint.fill(g, Paint.circle(sx + 8.4, gy - 24.6, 1.3), UIColor(hex: 0xF2C84A))
                Paint.fill(g, Paint.circle(sx + 8.4, gy - 26, 0.7), UIColor(hex: 0xE23A3A))
                vline(g, sx + 4.2, gy - 22.6, sx + 3, gy - 25.4, UIColor(hex: 0xF2C84A), 1.2)
            } else {
                // Un boccale
                Paint.fill(g, vr(sx + 4.2, gy - 25.5, 4, 5.5), UIColor(hex: 0xF2C84A))
                Paint.fill(g, vr(sx + 4.2, gy - 26.5, 4, 1.6), UIColor(hex: 0xFAF4EA))
                Paint.stroke(g, Paint.circle(sx + 9, gy - 22.6, 1.2), UIColor(hex: 0xF2C84A), 0.7)
            }
        }
    }

    // MARK: Festa del paese

    /// Una torre dritta: facciata, fianco in ombra e trama del muro. Restituisce la x di sinistra.
    private static func shaft(_ g: CGContext, cx: CGFloat, top: CGFloat, gy: CGFloat, w: CGFloat, depth: CGFloat,
                              wall: UIColor, tex: WallTex) -> CGFloat {
        let fx = cx - (w + depth) / 2, rise = depth * 0.4
        Paint.fill(g, vpoly([(fx + w, top), (fx + w + depth, top - rise), (fx + w + depth, gy - rise), (fx + w, gy)]), wall.shade(0.28))
        Paint.fill(g, vr(fx, top, w, gy - top), wall)
        Paint.clipped(g, vr(fx, top, w, gy - top)) {
            wallTex(g, CGRect(x: fx, y: top, width: w, height: gy - top), wall, tex)
            Paint.linear(g, vr(fx, top, w, gy - top), [UIColor.white.alpha(0.16), UIColor.white.alpha(0)], CGPoint(x: fx, y: top), CGPoint(x: fx + w * 0.7, y: top))
        }
        return fx
    }

    /// Il tetto a punta di una torre, con la falda in ombra a destra.
    private static func spire(_ g: CGContext, fx: CGFloat, y: CGFloat, w: CGFloat, depth: CGFloat, h: CGFloat, _ c: UIColor) {
        let ax = fx + (w + depth) / 2, rise = depth * 0.4
        Paint.fill(g, vpoly([(fx + w + 2, y + 1), (fx + w + depth + 2, y - rise + 1), (ax, y - h)]), c.shade(0.3))
        Paint.fill(g, vpoly([(fx - 2, y + 1), (fx + w + 2, y + 1), (ax, y - h)]), c)
        vline(g, fx - 2, y + 1, ax, y - h, c.light(0.3), 0.8)
        for k in 1..<4 {
            let t = CGFloat(k) / 4
            vline(g, fx - 2 + (ax - fx + 2) * t, y + 1 - (h + 1) * t, fx + w + 2 - (fx + w + 2 - ax) * t, y + 1 - (h + 1) * t, c.shade(0.4).alpha(0.5), 0.5)
        }
    }

    static func belltower(_ rare: Bool) -> ArtImage {
        Paint.image(48, 114, base: 8) { g in
            let gy: CGFloat = 106, cx: CGFloat = 24, w: CGFloat = 22, d: CGFloat = 8
            Paint.fill(g, Paint.ellipse(cx, gy, 19, 3.6), UIColor(hex: 0x2E3A2A, alpha: 0.2))
            let wall = UIColor(hex: 0xC8BEAE)
            let fx = shaft(g, cx: cx, top: 30, gy: gy, w: w, depth: d, wall: wall, tex: .stone)
            door(g, fx + 7, gy, 8, 14, UIColor(hex: 0x6A4A32))
            for y in [70.0, 52.0] as [CGFloat] {
                Paint.fill(g, CGPath(roundedRect: CGRect(x: fx + 9, y: y, width: 4, height: 8), cornerWidth: 2, cornerHeight: 2, transform: nil), UIColor(hex: 0x3A3A48))
            }
            // Cornice e cella della campana
            Paint.fill(g, vr(fx - 1.5, 28, w + 3, 3), wall.light(0.2))
            Paint.fill(g, vpoly([(fx + w + 1.5, 28), (fx + w + d + 1.5, 28 - d * 0.4), (fx + w + d + 1.5, 31 - d * 0.4), (fx + w + 1.5, 31)]), wall.shade(0.15))
            let cell = CGMutablePath()
            cell.move(to: CGPoint(x: fx + 5, y: 46))
            cell.addLine(to: CGPoint(x: fx + 5, y: 38))
            cell.addQuadCurve(to: CGPoint(x: fx + 17, y: 38), control: CGPoint(x: fx + 11, y: 30))
            cell.addLine(to: CGPoint(x: fx + 17, y: 46))
            cell.closeSubpath()
            Paint.fill(g, cell, UIColor(hex: 0x2A2A38))
            let bell = UIColor(hex: rare ? 0xF2C84A : 0xB88A4A)
            let bp = CGMutablePath()
            bp.move(to: CGPoint(x: fx + 7.4, y: 45))
            bp.addQuadCurve(to: CGPoint(x: fx + 11, y: 37), control: CGPoint(x: fx + 8.5, y: 37.5))
            bp.addQuadCurve(to: CGPoint(x: fx + 14.6, y: 45), control: CGPoint(x: fx + 13.5, y: 37.5))
            bp.closeSubpath()
            Paint.fill(g, bp, bell)
            Paint.fill(g, vr(fx + 9, 37.6, 1.2, 6), bell.light(0.5))
            Paint.fill(g, Paint.circle(fx + 11, 45.6, 1), bell.shade(0.4))
            if rare { Paint.radial(g, [UIColor(hex: 0xFFF2B0, alpha: 0.6), UIColor(hex: 0xFFF2B0, alpha: 0)], CGPoint(x: fx + 11, y: 41), 10, clip: nil) }
            spire(g, fx: fx, y: 29, w: w, depth: d, h: 22, UIColor(hex: 0xB8563A))
            let ax = fx + (w + d) / 2
            vline(g, ax, 7, ax, 3, UIColor(hex: 0xF2C84A), 0.9)
            Paint.fill(g, Paint.circle(ax, 2.6, 1.5), UIColor(hex: 0xF2C84A))
        }
    }

    static func squarefountain(_ rare: Bool) -> ArtImage {
        Paint.image(62, 54, base: 16) { g in
            let cx: CGFloat = 31, cy: CGFloat = 36
            let stoneC = UIColor(hex: rare ? 0xF4F0EA : 0xB8B2A8)
            Paint.fill(g, Paint.ellipse(cx, cy + 4, 29, 11), UIColor(hex: 0x2E3A2A, alpha: 0.2))
            // La vasca
            let basin = CGMutablePath()
            basin.addRect(CGRect(x: cx - 26, y: cy - 2, width: 52, height: 6))
            basin.addEllipse(in: CGRect(x: cx - 26, y: cy - 6, width: 52, height: 20))
            Paint.fill(g, basin, stoneC.shade(0.18))
            Paint.fill(g, Paint.ellipse(cx, cy - 2, 26, 10), stoneC.light(0.2))
            let water = Paint.ellipse(cx, cy - 2, 22.5, 8)
            Paint.linear(g, water, [UIColor(hex: 0x4E9AB8), UIColor(hex: 0x9ADCE8)], CGPoint(x: cx, y: cy - 10), CGPoint(x: cx, y: cy + 6))
            Paint.stroke(g, Paint.ellipse(cx, cy - 2, 12, 4), UIColor.white.alpha(0.5), 0.6)
            // La colonna e la coppa
            Paint.fill(g, vr(cx - 2.6, cy - 22, 5.2, 20), stoneC)
            Paint.fill(g, vr(cx + 0.4, cy - 22, 2.2, 20), stoneC.shade(0.2))
            Paint.fill(g, Paint.ellipse(cx, cy - 22, 10, 3.6), stoneC.shade(0.15))
            Paint.fill(g, Paint.ellipse(cx, cy - 23, 10, 3.2), stoneC.light(0.2))
            Paint.fill(g, Paint.ellipse(cx, cy - 23, 8, 2.2), UIColor(hex: 0x7AC4DC))
            Paint.fill(g, Paint.circle(cx, cy - 27, 2.2), rare ? UIColor(hex: 0xF2C84A) : stoneC)
            // Gli zampilli
            let jet = UIColor(hex: 0xD8F4FF)
            for s in [-1.0, 1.0] as [CGFloat] {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: cx + s * 8, y: cy - 22))
                p.addQuadCurve(to: CGPoint(x: cx + s * 16, y: cy - 3), control: CGPoint(x: cx + s * 17, y: cy - 22))
                Paint.stroke(g, p, jet.alpha(0.85), 1.2)
                Paint.fill(g, Paint.ellipse(cx + s * 16, cy - 2.4, 3, 1), UIColor.white.alpha(0.7))
            }
            let up = CGMutablePath()
            up.move(to: CGPoint(x: cx, y: cy - 28))
            up.addLine(to: CGPoint(x: cx, y: cy - 35))
            Paint.stroke(g, up, jet, 1.4)
            for (dx, dy) in [(-2.0, -34.0), (2.2, -33.0), (0.0, -37.0)] as [(CGFloat, CGFloat)] { Paint.fill(g, Paint.circle(cx + dx, cy + dy, 0.9), jet) }
        }
    }

    static func stage() -> ArtImage {
        Paint.image(80, 62, base: 9) { g in
            let gy: CGFloat = 53
            Paint.fill(g, Paint.ellipse(40, gy, 36, 4.2), UIColor(hex: 0x2E3A2A, alpha: 0.2))
            let wood = UIColor(hex: 0xB08A5A)
            // Il fondale e i pali
            let curtain = vr(14, 16, 52, 28)
            Paint.linear(g, curtain, [UIColor(hex: 0xC83A3E), UIColor(hex: 0x8A2A36)], CGPoint(x: 14, y: 16), CGPoint(x: 14, y: 44))
            Paint.clipped(g, curtain) { for k in 0..<9 { vline(g, 17 + CGFloat(k) * 6, 16, 17 + CGFloat(k) * 6, 44, UIColor(hex: 0x6A1E2A, alpha: 0.5), 1) } }
            for x in [12.0, 68.0] as [CGFloat] {
                Paint.fill(g, vr(x - 1.4, 8, 2.8, gy - 8), wood.shade(0.25))
                Paint.fill(g, Paint.circle(x, 7.4, 2), UIColor(hex: 0xF2C84A))
            }
            // La pedana
            Paint.fill(g, vr(8, 44, 64, 3), wood.light(0.2))
            Paint.fill(g, vr(8, 47, 64, gy - 47), wood)
            wallTex(g, CGRect(x: 8, y: 47, width: 64, height: gy - 47), wood, .wattle)
            Paint.fill(g, vr(32, gy - 3, 16, 3), wood.shade(0.15))
            // Uno sgabello e un violino, in attesa
            Paint.fill(g, vr(24, 39, 6, 1.4), UIColor(hex: 0x7A5234))
            vline(g, 25, 40, 24.4, 44, UIColor(hex: 0x7A5234), 0.9)
            vline(g, 29, 40, 29.6, 44, UIColor(hex: 0x7A5234), 0.9)
            Paint.fill(g, Paint.ellipse(50, 41, 2.4, 3), UIColor(hex: 0xB8642A))
            vline(g, 50, 38, 53, 31, UIColor(hex: 0x4A3020), 0.9)
            // Le lucine
            let cols: [UInt32] = [0xFFD27A, 0xF27A8A, 0x7AD8C8, 0xFFF0B0, 0xB58BE0]
            for row in 0..<2 {
                let sag: CGFloat = row == 0 ? 9 : 5, y0: CGFloat = row == 0 ? 8 : 9
                let wire = CGMutablePath()
                wire.move(to: CGPoint(x: 12, y: y0))
                wire.addQuadCurve(to: CGPoint(x: 68, y: y0), control: CGPoint(x: 40, y: y0 + sag * 2))
                Paint.stroke(g, wire, UIColor(hex: 0x3A3A42), 0.5)
                for k in 1..<9 {
                    let t = CGFloat(k) / 9
                    let x = 12 + 56 * t, y = y0 + sag * 4 * t * (1 - t) + 1
                    let c = UIColor(hex: cols[(k + row * 2) % 5])
                    Paint.radial(g, [c.alpha(0.6), c.alpha(0)], CGPoint(x: x, y: y), 4, clip: nil)
                    Paint.fill(g, Paint.circle(x, y, 1.3), c)
                }
            }
        }
    }

    static func clocktower(_ rare: Bool) -> ArtImage {
        Paint.image(52, 122, base: 8) { g in
            let gy: CGFloat = 114, cx: CGFloat = 26, w: CGFloat = 26, d: CGFloat = 9
            Paint.fill(g, Paint.ellipse(cx, gy, 21, 3.8), UIColor(hex: 0x2E3A2A, alpha: 0.2))
            let wall = UIColor(hex: rare ? 0x9CC2E0 : 0xF0E2C4), trim = UIColor(hex: rare ? 0xF4F0EA : 0x8A6A4E)
            let fx = shaft(g, cx: cx, top: 34, gy: gy, w: w, depth: d, wall: wall, tex: .plaster)
            // Lo zoccolo di pietra e l'arco
            let stoneC = UIColor(hex: 0xB8AE9E)
            Paint.fill(g, vr(fx, gy - 22, w, 22), stoneC)
            Paint.clipped(g, vr(fx, gy - 22, w, 22)) { wallTex(g, CGRect(x: fx, y: gy - 22, width: w, height: 22), stoneC, .stone) }
            door(g, fx + 8, gy, 10, 16, UIColor(hex: 0x3A2A28))
            Paint.fill(g, vr(fx - 1, gy - 24, w + 2, 2.4), trim)
            window(g, fx + 10, gy - 40, 6, 8)
            Paint.fill(g, vr(fx - 1.5, 32, w + 3, 3), trim)
            // Il quadrante
            let qy: CGFloat = 52, qx = fx + w / 2
            Paint.fill(g, Paint.circle(qx, qy, 10.5), trim)
            Paint.fill(g, Paint.circle(qx, qy, 9), UIColor(hex: 0xFFF8E6))
            for k in 0..<12 {
                let a = CGFloat(k) / 12 * 6.283
                Paint.fill(g, Paint.circle(qx + cos(a) * 7.2, qy + sin(a) * 7.2, k % 3 == 0 ? 0.9 : 0.5), UIColor(hex: 0x3A3A42))
            }
            vline(g, qx, qy, qx + 3.2, qy - 3.6, UIColor(hex: 0x2A2A32), 1.3)
            vline(g, qx, qy, qx - 1, qy - 6.6, UIColor(hex: 0x2A2A32), 0.9)
            Paint.fill(g, Paint.circle(qx, qy, 1.1), UIColor(hex: 0xE23A3A))
            spire(g, fx: fx, y: 33, w: w, depth: d, h: 24, UIColor(hex: rare ? 0x3A5A8A : 0x4E6A5A))
            // La banderuola
            let ax = fx + (w + d) / 2
            vline(g, ax, 9, ax, 2, UIColor(hex: 0x3A3A42), 0.8)
            Paint.fill(g, vpoly([(ax, 2.2), (ax + 5.5, 3.8), (ax, 5.4)]), UIColor(hex: 0xF2C84A))
        }
    }

    // MARK: Leggende

    private static func battlements(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ c: UIColor, n: Int) {
        let step = w / CGFloat(n * 2 - 1)
        for k in 0..<n { Paint.fill(g, vr(x + CGFloat(k) * step * 2, y - 3.4, step, 3.6), c) }
    }

    static func castle() -> ArtImage {
        Paint.image(100, 118, base: 9) { g in
            let gy: CGFloat = 109
            Paint.fill(g, Paint.ellipse(50, gy, 44, 5), UIColor(hex: 0x2E3A2A, alpha: 0.22))
            let wall = UIColor(hex: 0xC6BEB2), roof = UIColor(hex: 0x4A5E8A)
            // Il mastio, dietro
            let kx = shaft(g, cx: 51, top: 36, gy: gy - 8, w: 26, depth: 9, wall: wall.shade(0.06), tex: .stone)
            battlements(g, kx - 1, 36, 28, wall.light(0.12), n: 5)
            window(g, kx + 5, 48, 4.5, 7)
            window(g, kx + 16, 48, 4.5, 7)
            let tk = shaft(g, cx: 56, top: 20, gy: 38, w: 12, depth: 5, wall: wall, tex: .stone)
            spire(g, fx: tk, y: 20, w: 12, depth: 5, h: 15, roof)
            vline(g, tk + 8.5, 5, tk + 8.5, -1, UIColor(hex: 0x3A3A42), 0.8)
            Paint.fill(g, vpoly([(tk + 8.5, -0.6), (tk + 16, 1.4), (tk + 8.5, 3.6)]), UIColor(hex: 0xE23A3A))
            // Le due torri davanti
            for (cx, top) in [(19.0, 52.0), (82.0, 58.0)] as [(CGFloat, CGFloat)] {
                let fx = shaft(g, cx: cx, top: top, gy: gy, w: 17, depth: 6, wall: wall, tex: .stone)
                Paint.fill(g, vr(fx - 1.5, top - 1, 20, 3), wall.light(0.15))
                spire(g, fx: fx - 1, y: top - 1, w: 19, depth: 6, h: 22, roof)
                Paint.fill(g, CGPath(roundedRect: CGRect(x: fx + 6.5, y: top + 12, width: 4, height: 8), cornerWidth: 2, cornerHeight: 2, transform: nil), UIColor(hex: 0xFFD27A))
                Paint.fill(g, CGPath(roundedRect: CGRect(x: fx + 6.5, y: top + 30, width: 4, height: 7), cornerWidth: 2, cornerHeight: 2, transform: nil), UIColor(hex: 0x3A3A48))
            }
            // Le mura col portone
            let wx: CGFloat = 26, ww: CGFloat = 48, wt: CGFloat = 78
            Paint.fill(g, vr(wx, wt, ww, gy - wt), wall.light(0.06))
            Paint.clipped(g, vr(wx, wt, ww, gy - wt)) { wallTex(g, CGRect(x: wx, y: wt, width: ww, height: gy - wt), wall, .stone) }
            battlements(g, wx, wt, ww, wall.light(0.18), n: 8)
            let gate = CGMutablePath()
            gate.move(to: CGPoint(x: 43, y: gy))
            gate.addLine(to: CGPoint(x: 43, y: gy - 13))
            gate.addQuadCurve(to: CGPoint(x: 57, y: gy - 13), control: CGPoint(x: 50, y: gy - 24))
            gate.addLine(to: CGPoint(x: 57, y: gy))
            gate.closeSubpath()
            Paint.stroke(g, gate, wall.shade(0.3), 2)
            Paint.fill(g, gate, UIColor(hex: 0x4A3424))
            Paint.clipped(g, gate) {
                for k in 0..<5 { vline(g, 44.5 + CGFloat(k) * 2.8, gy - 22, 44.5 + CGFloat(k) * 2.8, gy, UIColor(hex: 0x2A1E16), 0.7) }
                for k in 0..<3 { vline(g, 43, gy - 5 - CGFloat(k) * 5, 57, gy - 5 - CGFloat(k) * 5, UIColor(hex: 0x2A1E16), 0.7) }
            }
            // Gli stendardi
            for x in [33.0, 65.0] as [CGFloat] {
                Paint.fill(g, vpoly([(x - 2.5, wt + 5), (x + 2.5, wt + 5), (x + 2.5, wt + 15), (x, wt + 12.5), (x - 2.5, wt + 15)]), UIColor(hex: 0xC83A3E))
                Paint.fill(g, Paint.circle(x, wt + 9, 1.1), UIColor(hex: 0xF2C84A))
            }
        }
    }

    static func lighthouse() -> ArtImage {
        Paint.image(56, 124, base: 9) { g in
            let gy: CGFloat = 115, cx: CGFloat = 28
            Paint.fill(g, Paint.ellipse(cx, gy, 23, 4.2), UIColor(hex: 0x2E3A2A, alpha: 0.22))
            // Gli scogli
            for (x, y, s, c) in [(-15.0, -1.0, 6.0, 0x8A8480), (14.0, 0.0, 7.0, 0x9A948C), (-4.0, 2.0, 5.0, 0x7A7470), (4.0, -2.0, 8.0, 0xA8A29A)] as [(CGFloat, CGFloat, CGFloat, UInt32)] {
                stone(g, cx + x, gy + y, s, UIColor(hex: c))
            }
            // Il fascio di luce
            Paint.fill(g, vpoly([(cx, 20), (-6, 6), (-6, 30)]), UIColor(hex: 0xFFF2B0, alpha: 0.28))
            Paint.fill(g, vpoly([(cx, 20), (62, 8), (62, 28)]), UIColor(hex: 0xFFF2B0, alpha: 0.2))
            // La torre, che si stringe salendo
            let tower = vpoly([(cx - 12, gy - 3), (cx - 7.5, 32), (cx + 7.5, 32), (cx + 12, gy - 3)])
            Paint.fill(g, tower, UIColor(hex: 0xF6F2EA))
            Paint.clipped(g, tower) {
                for k in 0..<3 { Paint.fill(g, vr(cx - 14, 44 + CGFloat(k) * 26, 28, 12), UIColor(hex: 0xD8483E)) }
                Paint.linear(g, vr(cx - 14, 30, 28, gy - 30), [UIColor(hex: 0x2C3A5A, alpha: 0), UIColor(hex: 0x2C3A5A, alpha: 0.3)], CGPoint(x: cx, y: 0), CGPoint(x: cx + 12, y: 0))
            }
            door(g, cx - 3.5, gy - 3, 7, 11, UIColor(hex: 0x3A5A7A))
            for y in [50.0, 76.0] as [CGFloat] {
                Paint.fill(g, CGPath(roundedRect: CGRect(x: cx - 1.8, y: y, width: 3.6, height: 6), cornerWidth: 1.8, cornerHeight: 1.8, transform: nil), UIColor(hex: 0xFFD27A))
            }
            // La galleria e la lanterna
            let iron = UIColor(hex: 0x3A3A44)
            Paint.fill(g, vr(cx - 11, 30, 22, 2.6), iron)
            for k in 0..<7 { vline(g, cx - 10.5 + CGFloat(k) * 3.5, 25, cx - 10.5 + CGFloat(k) * 3.5, 30, iron, 0.6) }
            vline(g, cx - 11, 25, cx + 11, 25, iron, 0.8)
            let lamp = vr(cx - 6, 14, 12, 16)
            Paint.radial(g, [UIColor(hex: 0xFFF6C8, alpha: 0.8), UIColor(hex: 0xFFE27A, alpha: 0)], CGPoint(x: cx, y: 21), 20, clip: nil)
            Paint.fill(g, lamp, UIColor(hex: 0xFFF0A8))
            Paint.fill(g, Paint.circle(cx, 21.5, 3.4), UIColor.white)
            for x in [-6.0, -2.0, 2.0, 6.0] as [CGFloat] { vline(g, cx + x, 14, cx + x, 30, iron, 0.7) }
            Paint.fill(g, vpoly([(cx - 8.5, 14.5), (cx, 5), (cx + 8.5, 14.5)]), UIColor(hex: 0xD8483E))
            Paint.fill(g, vpoly([(cx, 5), (cx + 8.5, 14.5), (cx + 2, 14.5)]), UIColor(hex: 0xA8342E))
            Paint.fill(g, Paint.circle(cx, 4, 1.4), UIColor(hex: 0xF2C84A))
        }
    }

    // MARK: Cantiere

    /// Un edificio che sta nascendo da solo: quattro pali, un'impalcatura, i primi mattoni e una pila di assi.
    static func site() -> ArtImage {
        Paint.image(52, 48, base: 9) { g in
            let gy: CGFloat = 39, cx: CGFloat = 26
            Paint.fill(g, Paint.ellipse(cx, gy, 22, 4), UIColor(hex: 0x2E3A2A, alpha: 0.2))
            Paint.fill(g, vpoly([(cx - 20, gy - 2), (cx, gy - 9), (cx + 20, gy - 2), (cx, gy + 4)]), UIColor(hex: 0xC8A878))
            // I primi corsi di muro
            let stoneC = UIColor(hex: 0xC2B8A8)
            Paint.fill(g, vr(cx - 13, gy - 9, 22, 8), stoneC)
            Paint.clipped(g, vr(cx - 13, gy - 9, 22, 8)) { wallTex(g, CGRect(x: cx - 13, y: gy - 9, width: 22, height: 8), stoneC, .stone) }
            Paint.fill(g, vpoly([(cx + 9, gy - 9), (cx + 15, gy - 11.5), (cx + 15, gy - 3.5), (cx + 9, gy - 1)]), stoneC.shade(0.28))
            Paint.fill(g, vr(cx - 4, gy - 5, 5, 4), UIColor(hex: 0x4A3424))
            // L'impalcatura
            let wood = UIColor(hex: 0xC89A5E)
            for x in [-15.0, -1.0, 12.0] as [CGFloat] {
                Paint.fill(g, vr(cx + x - 0.9, gy - 30, 1.8, 30), wood.shade(0.15))
                Paint.fill(g, vr(cx + x - 0.9, gy - 30, 0.7, 30), wood.light(0.25))
            }
            for y in [-27.0, -17.0] as [CGFloat] {
                Paint.fill(g, vr(cx - 17, gy + y, 31, 1.8), wood)
                Paint.fill(g, vr(cx - 17, gy + y, 31, 0.6), wood.light(0.3))
            }
            vline(g, cx - 15, gy - 17, cx - 1, gy - 27, wood.shade(0.25), 0.9)
            vline(g, cx - 1, gy - 17, cx + 12, gy - 27, wood.shade(0.25), 0.9)
            // La scala, il secchio e le assi
            vline(g, cx + 17, gy + 1, cx + 13, gy - 18, wood.shade(0.3), 0.9)
            vline(g, cx + 20.5, gy, cx + 16.5, gy - 19, wood.shade(0.3), 0.9)
            for k in 0..<5 { vline(g, cx + 16.6 - CGFloat(k) * 0.85, gy - 2 - CGFloat(k) * 3.8, cx + 20 - CGFloat(k) * 0.85, gy - 3 - CGFloat(k) * 3.8, wood.shade(0.3), 0.8) }
            for k in 0..<3 {
                Paint.fill(g, vr(cx - 22, gy + 1 - CGFloat(k) * 2, 13, 1.8), UIColor(hex: k == 1 ? 0xE2B880 : 0xC89A5E))
            }
            Paint.fill(g, vpoly([(cx - 8, gy - 21), (cx - 3.5, gy - 21), (cx - 4.2, gy - 17), (cx - 7.3, gy - 17)]), UIColor(hex: 0x8A9AAA))
            // La bandierina in cima
            vline(g, cx - 1, gy - 30, cx - 1, gy - 36, UIColor(hex: 0x6A4A32), 0.8)
            Paint.fill(g, vpoly([(cx - 1, gy - 36), (cx + 5, gy - 34.2), (cx - 1, gy - 32.4)]), UIColor(hex: 0xE2503E))
        }
    }

    // MARK: Nati da soli

    static func villageFlora(_ id: String, _ r: inout RNG) -> ArtImage? {
        switch id {
        case "villagegrass":
            var rr = RNG("villagegrass\(r.chance(0.5))")
            return Paint.image(22, 16, base: 2) { g in
                blades(g, 11, 14.5, half: 7, count: 8, h: 5...9, [UIColor(hex: 0x6EAE52), UIColor(hex: 0x8CC86A)], heads: nil, &rr)
            }
        case "daisies":
            var rr = RNG("daisies\(r.int(3))")
            return Paint.image(22, 18, base: 3) { g in
                blades(g, 11, 15.5, half: 7, count: 6, h: 4...7, [UIColor(hex: 0x6EAE52), UIColor(hex: 0x8CC86A)], heads: nil, &rr)
                for _ in 0..<5 {
                    let x = rr.range(4, 18), y = rr.range(5, 11)
                    vline(g, x, y, x, 15, UIColor(hex: 0x5E9E48), 0.6)
                    blossom(g, x, y, 1.5, UIColor.white, center: UIColor(hex: 0xF6C82E))
                }
            }
        case "cobbles":
            var rr = RNG("cobbles\(r.int(3))")
            return Paint.image(26, 14, base: 7) { g in
                for _ in 0..<7 {
                    let x = rr.range(4, 22), y = rr.range(4, 10), s = rr.range(1.8, 3)
                    Paint.fill(g, Paint.ellipse(x, y + 0.6, s, s * 0.55), UIColor(hex: 0x6A6A62, alpha: 0.5))
                    Paint.fill(g, Paint.ellipse(x, y, s, s * 0.55), UIColor(hex: [0xC8C2B6, 0xB4AEA4, 0xD8D2C6][rr.int(3)]))
                }
            }
        case "picket":
            return Paint.image(28, 20, base: 3) { g in
                let c = UIColor(hex: 0xF4EEE0)
                for y in [8.0, 13.0] as [CGFloat] { Paint.fill(g, vr(2, y, 24, 1.6), c.shade(0.2)) }
                for k in 0..<5 {
                    let x = 4 + CGFloat(k) * 5
                    Paint.fill(g, vpoly([(x - 1.3, 17), (x - 1.3, 5.5), (x, 3.5), (x + 1.3, 5.5), (x + 1.3, 17)]), c)
                    Paint.fill(g, vr(x + 0.4, 5.5, 0.9, 11.5), c.shade(0.14))
                }
            }
        case "flowerbed":
            var rr = RNG("flowerbed\(r.int(3))")
            return Paint.image(24, 18, base: 4) { g in
                Paint.fill(g, Paint.ellipse(12, 13, 10, 4), UIColor(hex: 0x6E4E36))
                for i in 0..<9 {
                    let a = CGFloat(i) / 9 * 6.283
                    stone(g, 12 + cos(a) * 10, 13 + sin(a) * 4, 1.7, UIColor(hex: 0xC8C2B6))
                }
                for _ in 0..<7 {
                    let x = rr.range(5, 19), y = rr.range(7, 13)
                    leaf(g, x, y + 2, -1.57, 3, UIColor(hex: 0x5EA850))
                    blossom(g, x, y, 1.5, UIColor(hex: [0xE23A3A, 0xF6C82E, 0xF27AA8, 0xFFFFFF][rr.int(4)]), center: UIColor(hex: 0xF2C14E))
                }
            }
        case "barrel":
            return Paint.image(18, 22, base: 3) { g in
                let wood = UIColor(hex: 0x9A6A42)
                Paint.fill(g, Paint.ellipse(9, 19, 7.5, 2.2), UIColor(hex: 0x2E3A2A, alpha: 0.2))
                let body = CGMutablePath()
                body.move(to: CGPoint(x: 3.5, y: 5))
                body.addQuadCurve(to: CGPoint(x: 3.5, y: 19), control: CGPoint(x: 1, y: 12))
                body.addLine(to: CGPoint(x: 14.5, y: 19))
                body.addQuadCurve(to: CGPoint(x: 14.5, y: 5), control: CGPoint(x: 17, y: 12))
                body.closeSubpath()
                Paint.fill(g, body, wood)
                Paint.clipped(g, body) {
                    Paint.fill(g, vr(10, 4, 8, 16), wood.shade(0.22))
                    for k in 1..<4 { vline(g, 3 + CGFloat(k) * 3, 4, 3 + CGFloat(k) * 3, 20, wood.shade(0.4).alpha(0.6), 0.5) }
                    for y in [8.0, 16.0] as [CGFloat] { Paint.fill(g, vr(1, y, 16, 1.4), UIColor(hex: 0x5A5A62)) }
                }
                Paint.fill(g, Paint.ellipse(9, 5, 5.5, 1.8), wood.light(0.25))
                for (x, c) in [(7.0, 0xE23A2E), (10.0, 0xF2943A), (8.6, 0xD83A2E)] as [(CGFloat, UInt32)] { apple(g, x, 4.4, 1.5, UIColor(hex: c)) }
            }
        case "streetlamp":
            return Paint.image(18, 40, base: 3) { g in
                let iron = UIColor(hex: 0x3A3A44)
                Paint.fill(g, Paint.ellipse(9, 37, 5, 1.6), UIColor(hex: 0x2E3A2A, alpha: 0.2))
                Paint.fill(g, vr(8.1, 12, 1.8, 25), iron)
                Paint.fill(g, vr(6.5, 35, 5, 2), iron)
                Paint.radial(g, [UIColor(hex: 0xFFE7A0, alpha: 0.7), UIColor(hex: 0xFFE7A0, alpha: 0)], CGPoint(x: 9, y: 8.5), 9, clip: nil)
                Paint.fill(g, vpoly([(6, 5.5), (12, 5.5), (11, 12), (7, 12)]), UIColor(hex: 0xFFF0B8))
                Paint.stroke(g, vpoly([(6, 5.5), (12, 5.5), (11, 12), (7, 12)]), iron, 0.7)
                Paint.fill(g, vpoly([(5, 5.5), (9, 2), (13, 5.5)]), iron)
                Paint.fill(g, Paint.circle(9, 1.6, 0.8), iron)
            }
        case "mailbox":
            return Paint.image(16, 26, base: 3) { g in
                Paint.fill(g, Paint.ellipse(8, 23, 4.5, 1.5), UIColor(hex: 0x2E3A2A, alpha: 0.2))
                Paint.fill(g, vr(7.2, 12, 1.6, 11), UIColor(hex: 0x7A5A3E))
                let box = CGPath(roundedRect: CGRect(x: 2.5, y: 4, width: 11, height: 9), cornerWidth: 3.5, cornerHeight: 3.5, transform: nil)
                Paint.fill(g, box, UIColor(hex: 0xD8483E))
                Paint.fill(g, vr(2.5, 9, 11, 4), UIColor(hex: 0xD8483E))
                Paint.fill(g, vr(4.5, 8, 7, 1), UIColor(hex: 0x3A2A28))
                Paint.fill(g, vr(6, 6.2, 5, 3), UIColor(hex: 0xFAF6EE))
                Paint.fill(g, vr(13, 3, 0.9, 6), UIColor(hex: 0xF2C84A))
                Paint.fill(g, vr(13, 3, 3, 2), UIColor(hex: 0xF2C84A))
            }
        default: return nil
        }
    }

    // MARK: Evolute

    static func villageEvolved(_ id: String, rare: Bool, front: Bool, _ g: CGContext, _ r: inout RNG) {
        guard front else { return }
        switch id {
        case "hut":
            // Un camino di pietra, con il fumo
            let c = UIColor(hex: 0x9A948C)
            Paint.fill(g, vr(34, 6, 5.5, 14), c)
            Paint.fill(g, vr(37, 6, 2.5, 14), c.shade(0.25))
            Paint.fill(g, vr(33.2, 4.6, 7.1, 2), c.shade(0.35))
            smoke(g, 36.8, 1)
            Paint.fill(g, vr(34.6, 28, 4.5, 5), UIColor(hex: 0xFFE7A0))
        case "veggiepatch":
            for _ in 0..<12 {
                let p = spot(&r, 24, 18, 16, 7)
                blossom(g, p.x, p.y - 2, 1.3, UIColor(hex: [0xF27AA8, 0xF6C82E, 0xFFFFFF, 0xB58BE0][r.int(4)]), center: UIColor(hex: 0xF2C14E))
            }
        case "vwell":
            for _ in 0..<5 {
                let x = r.range(15, 31), y = r.range(36.4, 38.6)
                Paint.fill(g, Paint.ellipse(x, y, 1.1, 0.6), UIColor(hex: 0xF2C84A))
                Paint.fill(g, Paint.circle(x - 0.3, y - 0.2, 0.3), UIColor.white)
            }
            star(g, 23, 34, 2, UIColor(hex: 0xFFF2B0))
        case "woodshed":
            // Altri ceppi, fin sotto il tetto e accanto
            let bark = UIColor(hex: rare ? 0xE8E4DC : 0x8A6240), cut = UIColor(hex: rare ? 0xF6EAD0 : 0xE2B880)
            for row in 0..<3 {
                for k in 0..<(3 - row) {
                    let x = 4 + CGFloat(k) * 5.6 + CGFloat(row) * 2.8, y = 36 - CGFloat(row) * 5
                    Paint.fill(g, Paint.circle(x, y, 2.8), bark)
                    Paint.fill(g, Paint.circle(x, y, 2.1), cut)
                }
            }
            for k in 0..<6 {
                Paint.fill(g, Paint.circle(11.5 + CGFloat(k) * 5.8, 16.5 - CGFloat(k) * 1.05, 2.4), bark)
                Paint.fill(g, Paint.circle(11.5 + CGFloat(k) * 5.8, 16.5 - CGFloat(k) * 1.05, 1.8), cut)
            }
        case "woodhouse":
            // Il balconcino coi gerani
            Paint.fill(g, vr(28, 53, 13, 2.2), UIColor(hex: 0x8A5A3A))
            for k in 0..<6 {
                leaf(g, 29.2 + CGFloat(k) * 2.2, 55.4, 1.57, 2.6, UIColor(hex: 0x5EA850))
                Paint.fill(g, Paint.circle(29.2 + CGFloat(k) * 2.2, 52.2 - CGFloat(k % 2) * 0.8, 1.6), UIColor(hex: k % 3 == 0 ? 0xF27AA8 : 0xE23A3A))
            }
            Paint.fill(g, vr(24.4, 35, 7.2, 1.5), UIColor(hex: 0x8A5A3A))
            for k in 0..<3 { Paint.fill(g, Paint.circle(25.8 + CGFloat(k) * 2.2, 34.4, 1.3), UIColor(hex: k == 1 ? 0xF27AA8 : 0xE23A3A)) }
        case "bakery":
            // Due ceste di pagnotte davanti alla porta
            for x in [18.0, 52.0] as [CGFloat] {
                Paint.fill(g, vpoly([(x - 5, 61), (x + 5, 61), (x + 4, 66.5), (x - 4, 66.5)]), UIColor(hex: 0xC89A5E))
                for k in 0..<3 { vline(g, x - 4.6, 62.2 + CGFloat(k) * 1.6, x + 4.6, 62.2 + CGFloat(k) * 1.6, UIColor(hex: 0x9A7448), 0.5) }
                loaf(g, x - 2, 60, 2.6)
                loaf(g, x + 2.2, 60.4, 2.4)
                loaf(g, x, 58.4, 2.4)
            }
        case "squareoak":
            // L'altalena
            let rope = UIColor(hex: 0xC8B07A)
            vline(g, 56, 44, 55, 78, rope, 0.8)
            vline(g, 64, 42, 63, 78, rope, 0.8)
            Paint.fill(g, vr(53.5, 77.5, 11, 2), UIColor(hex: 0x9A6A42))
            Paint.fill(g, vr(53.5, 77.5, 11, 0.7), UIColor(hex: 0xC89A5E))
        case "stonehouse":
            for _ in 0..<70 {
                let y = r.range(41, 78)
                let x = r.range(10.5, 12 + (78 - y) * 0.3)
                leaf(g, x, y, r.range(0, 6.28), 3, UIColor(hex: [0x3E7A3A, 0x4E8E44, 0x6AB252][r.int(3)]))
            }
        case "inn":
            // Lanterne di carta appese e una nota che vola
            let cols: [UInt32] = [0xFFD27A, 0xF27A8A, 0xFFD27A, 0x7AD8C8, 0xFFD27A]
            let wire = CGMutablePath()
            wire.move(to: CGPoint(x: 10, y: 42))
            wire.addQuadCurve(to: CGPoint(x: 62, y: 42), control: CGPoint(x: 36, y: 52))
            Paint.stroke(g, wire, UIColor(hex: 0x3A3A42), 0.5)
            for k in 0..<5 {
                let t = CGFloat(k + 1) / 6
                let x = 10 + 52 * t, y = 42 + 20 * t * (1 - t) + 2
                let c = UIColor(hex: cols[k])
                Paint.radial(g, [c.alpha(0.6), c.alpha(0)], CGPoint(x: x, y: y), 5, clip: nil)
                Paint.fill(g, Paint.ellipse(x, y, 1.8, 2.2), c)
            }
            for (x, y) in [(70.0, 36.0), (75.0, 28.0)] as [(CGFloat, CGFloat)] {
                Paint.fill(g, Paint.ellipse(x, y, 1.3, 1), UIColor(hex: 0x3A3A42))
                vline(g, x + 1.2, y, x + 1.2, y - 5, UIColor(hex: 0x3A3A42), 0.6)
            }
        default: break
        }
    }
}
