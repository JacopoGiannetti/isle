import UIKit

/// Il Villaggio di Babbo Natale: le stesse case del Villaggio (`cottage`), con la neve sui tetti.
extension Art {
    // MARK: pezzi comuni

    private static let snowC = UIColor(hex: 0xFAFCFF)
    private static let snowShade = UIColor(hex: 0xD6E4F0)

    /// La neve sul tetto di una `cottage`: bianca sulla falda di fianco, un bordo spesso su quella davanti.
    private static func roofSnow(_ g: CGContext, _ c: (x: CGFloat, top: CGFloat, apex: CGFloat), w: CGFloat, roofH: CGFloat, depth: CGFloat = 10,
                                 icing: UIColor? = nil) {
        let rise = depth * 0.4
        let col = icing ?? snowC
        let side = vpoly([(c.apex, c.top - roofH - 1), (c.apex + depth, c.top - roofH - rise - 1), (c.x + w + depth + 2.5, c.top - rise + 0.5), (c.x + w + 1.5, c.top + 0.5)])
        Paint.fill(g, side, icing == nil ? snowShade : col.shade(0.12))
        let edge = CGMutablePath()
        edge.addLines(between: [CGPoint(x: c.x - 2.5, y: c.top + 1), CGPoint(x: c.apex, y: c.top - roofH - 2), CGPoint(x: c.x + w + 2.5, y: c.top + 1)])
        Paint.stroke(g, edge, col, 3.6)
        // Festoni che colano dal bordo
        for k in 0..<7 {
            let t = (CGFloat(k) + 0.5) / 7
            let lx = c.x - 2.5 + (w / 2 + 2.5) * t, ly = c.top + 1 - (roofH + 3) * t
            Paint.fill(g, Paint.circle(lx + 0.6, ly + 1.6, 1.5), col)
            Paint.fill(g, Paint.circle(2 * c.apex - lx - 0.6, ly + 1.6, 1.5), col)
        }
    }

    /// Un cumulo di neve ai piedi di qualcosa.
    private static func drift(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) {
        Paint.fill(g, Paint.ellipse(x, y, rx, ry), snowShade)
        Paint.fill(g, Paint.ellipse(x - rx * 0.1, y - ry * 0.3, rx * 0.85, ry * 0.7), snowC)
    }

    /// Un pacco regalo col nastro e il fiocco.
    private static func gift(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: UIColor, _ ribbon: UIColor) {
        Paint.fill(g, vr(x, y - h, w, h), c)
        Paint.fill(g, vr(x + w * 0.6, y - h, w * 0.4, h), c.shade(0.18))
        Paint.fill(g, vr(x - 0.5, y - h - 1.2, w + 1, 1.8), c.light(0.2))
        Paint.fill(g, vr(x + w / 2 - 0.8, y - h - 1.2, 1.6, h + 1.2), ribbon)
        Paint.fill(g, Paint.ellipse(x + w / 2 - 1.5, y - h - 2.2, 1.6, 1.1), ribbon)
        Paint.fill(g, Paint.ellipse(x + w / 2 + 1.5, y - h - 2.2, 1.6, 1.1), ribbon)
    }

    private static func wreath(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
        Paint.stroke(g, Paint.circle(x, y, s), UIColor(hex: 0x2E7A46), s * 0.7)
        Paint.stroke(g, Paint.circle(x, y, s), UIColor(hex: 0x4E9A5A), s * 0.25)
        Paint.fill(g, Paint.circle(x, y + s, s * 0.45), UIColor(hex: 0xE23A3A))
    }

    /// Un abete innevato col tronco, su un cumulo di neve.
    private static func xmasFir(_ g: CGContext, cx: CGFloat, gy: CGFloat, top: CGFloat, half: CGFloat, count: Int, _ green: UIColor) {
        Paint.fill(g, Paint.ellipse(cx, gy, half * 0.9, 3.4), UIColor(hex: 0x2E3A5A, alpha: 0.16))
        Paint.fill(g, vr(cx - 2, gy - 9, 4, 9), UIColor(hex: 0x6A4A36))
        Paint.fill(g, vr(cx, gy - 9, 2, 9), UIColor(hex: 0x4A3424))
        snowyFir(g, cx, top: top, base: gy - 7, half: half, count: count, green, snow: snowC)
        drift(g, cx, gy, half * 0.6, 2.4)
    }

    /// Un elfo, piccolo e fermo: gli elfi veri stanno dentro a lavorare, questo è quello che si affaccia.
    private static func elf(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, suit: UIColor = UIColor(hex: 0x3E9A5A), hat: UIColor = UIColor(hex: 0xE23A3A)) {
        let skin = UIColor(hex: 0xF6D2B0)
        for dx in [-1.3, 1.3] as [CGFloat] {
            Paint.fill(g, vr(x + dx - 0.8, y - 3, 1.6, 3), suit.shade(0.3))
            Paint.fill(g, Paint.ellipse(x + dx + 0.5, y, 1.5, 0.8), UIColor(hex: 0x4A3424))
        }
        Paint.fill(g, CGPath(roundedRect: CGRect(x: x - 2.6, y: y - 7.6, width: 5.2, height: 5.2), cornerWidth: 1.6, cornerHeight: 1.6, transform: nil), suit)
        Paint.fill(g, vr(x - 2.6, y - 4.6, 5.2, 1), UIColor(hex: 0x2A2A32))
        Paint.fill(g, Paint.circle(x, y - 4.1, 0.6), UIColor(hex: 0xF2C84A))
        // Le orecchie a punta, la faccia e il cappello col pompon
        Paint.fill(g, vpoly([(x - 2.4, y - 10.4), (x - 4.6, y - 11.6), (x - 2.6, y - 9)]), skin)
        Paint.fill(g, vpoly([(x + 2.4, y - 10.4), (x + 4.6, y - 11.6), (x + 2.6, y - 9)]), skin)
        Paint.fill(g, Paint.circle(x, y - 9.8, 2.8), skin)
        Paint.fill(g, Paint.circle(x - 1, y - 9.8, 0.45), UIColor(hex: 0x2A2A32))
        Paint.fill(g, Paint.circle(x + 1, y - 9.8, 0.45), UIColor(hex: 0x2A2A32))
        Paint.fill(g, Paint.circle(x - 1.7, y - 8.8, 0.6), UIColor(hex: 0xF2A0A0, alpha: 0.8))
        Paint.fill(g, Paint.circle(x + 1.7, y - 8.8, 0.6), UIColor(hex: 0xF2A0A0, alpha: 0.8))
        Paint.fill(g, vpoly([(x - 2.9, y - 11.2), (x + 2.9, y - 11.2), (x + 1.6, y - 16.4)]), hat)
        Paint.fill(g, vr(x - 3.1, y - 12, 6.2, 1.3), UIColor(hex: 0xFAFAFA))
        Paint.fill(g, Paint.circle(x + 1.8, y - 16.6, 1.1), UIColor(hex: 0xFAFAFA))
    }

    private static let bulbs: [UInt32] = [0xFFD27A, 0xF25A5A, 0x5AB8F2, 0xFFF0B0, 0x7AD88A]

    /// Lucine colorate sparse su un abete (posizioni fisse dal seme).
    private static func fairyLights(_ g: CGContext, cx: CGFloat, top: CGFloat, base: CGFloat, half: CGFloat, n: Int, _ r: inout RNG, colors: [UInt32]? = nil) {
        let cols = colors ?? bulbs
        for i in 0..<n {
            let t = r.range(0.12, 0.95)
            let y = top + (base - top) * t
            let x = cx + r.range(-1, 1) * half * t * 0.85
            let c = UIColor(hex: cols[i % cols.count])
            Paint.radial(g, [c.alpha(0.55), c.alpha(0)], CGPoint(x: x, y: y), 3.6, clip: nil)
            Paint.fill(g, Paint.circle(x, y, 1.2), c)
        }
    }

    // MARK: dispatch

    static func santaPlant(_ id: String, rare: Bool) -> ArtImage? {
        switch id {
        case "elftent": return elftent(rare)
        case "cocoafire": return cocoafire(rare)
        case "littlefir": return littlefir(rare)
        case "snowman": return snowman(rare)
        case "giftpile": return giftpile(rare)
        case "gingerhouse": return gingerhouse(rare)
        case "reindeerstable": return reindeerstable()
        case "letterbox": return letterbox(rare)
        case "icepond": return icepond(rare)
        case "lightfir": return lightfir(rare)
        case "toyworkshop": return toyworkshop(rare)
        case "postoffice": return postoffice()
        case "cookieoven": return cookieoven(rare)
        case "icerink": return icerink()
        case "chestnutstall": return chestnutstall(rare)
        case "greattree": return greattree()
        case "sleighshed": return sleighshed(rare)
        case "icecarousel": return icecarousel()
        case "santahouse": return santahouse()
        case "icepalace": return icepalace()
        case "polarstar": return polarstar()
        default: return nil
        }
    }

    // MARK: Radura innevata

    static func elftent(_ rare: Bool) -> ArtImage {
        Paint.image(46, 48, base: 8) { g in
            let gy: CGFloat = 40, cx: CGFloat = 23
            Paint.fill(g, Paint.ellipse(cx, gy, 19, 3.6), UIColor(hex: 0x2E3A5A, alpha: 0.16))
            let c = UIColor(hex: rare ? 0xE23A3A : 0x3E9A5A)
            let tent = CGMutablePath()
            tent.move(to: CGPoint(x: cx, y: 8))
            tent.addLine(to: CGPoint(x: cx + 17, y: gy - 2))
            tent.addQuadCurve(to: CGPoint(x: cx - 17, y: gy - 2), control: CGPoint(x: cx, y: gy + 4))
            tent.closeSubpath()
            Paint.fill(g, tent, c)
            Paint.clipped(g, tent) {
                if rare {
                    for k in 0..<5 where k % 2 == 1 {
                        Paint.fill(g, vpoly([(cx, 8), (cx - 17 + CGFloat(k) * 6.8, gy + 4), (cx - 17 + CGFloat(k + 1) * 6.8, gy + 4)]), UIColor(hex: 0xFAFAFA))
                    }
                }
                Paint.fill(g, vpoly([(cx, 8), (cx + 18, gy + 4), (cx + 6, gy + 4)]), UIColor(hex: 0x2C3A5A, alpha: 0.22))
            }
            // L'ingresso aperto, con la luce dentro
            let flap = vpoly([(cx - 1, 20), (cx - 6, gy), (cx + 4, gy)])
            Paint.fill(g, flap, UIColor(hex: 0x3A2418))
            Paint.radial(g, [UIColor(hex: 0xFFD27A), UIColor(hex: 0xFFD27A, alpha: 0)], CGPoint(x: cx - 1, y: gy - 2), 7, clip: flap)
            elf(g, cx - 1, gy + 0.5, suit: UIColor(hex: rare ? 0x3E9A5A : 0xC8483E), hat: UIColor(hex: rare ? 0x3E9A5A : 0xE23A3A))
            // Il campanellino in cima, e la neve
            Paint.fill(g, Paint.circle(cx, 7, 2.4), UIColor(hex: 0xF2C84A))
            Paint.fill(g, Paint.circle(cx - 0.7, 6.3, 0.8), UIColor.white.alpha(0.8))
            let cap = CGMutablePath()
            cap.move(to: CGPoint(x: cx - 4, y: 17))
            cap.addQuadCurve(to: CGPoint(x: cx + 4, y: 17), control: CGPoint(x: cx, y: 7))
            cap.addQuadCurve(to: CGPoint(x: cx - 4, y: 17), control: CGPoint(x: cx, y: 20))
            Paint.fill(g, cap, snowC)
            drift(g, cx - 12, gy, 7, 2.6)
            drift(g, cx + 12, gy + 0.5, 6, 2.2)
        }
    }

    static func cocoafire(_ rare: Bool) -> ArtImage {
        var r = RNG("cocoafire")
        return Paint.image(44, 46, base: 9) { g in
            let cx: CGFloat = 22, gy: CGFloat = 36
            Paint.fill(g, Paint.ellipse(cx, gy + 1, 16, 5), UIColor(hex: 0x2E3A5A, alpha: 0.18))
            Paint.fill(g, Paint.ellipse(cx, gy, 11, 4), UIColor(hex: 0x4A4038))
            for i in 0..<9 {
                let a = CGFloat(i) / 9 * 6.283
                stone(g, cx + cos(a) * 12, gy + sin(a) * 4.4, r.range(2.2, 3), UIColor(hex: [0x9A948C, 0xB0AAA0, 0x847E78][i % 3]))
                if i % 2 == 0 { Paint.fill(g, Paint.ellipse(cx + cos(a) * 12, gy + sin(a) * 4.4 - 2, 2, 0.9), snowC) }
            }
            Paint.radial(g, [UIColor(hex: 0xFFB03A, alpha: 0.5), UIColor(hex: 0xFFB03A, alpha: 0)], CGPoint(x: cx, y: gy - 6), 15, clip: nil)
            for (k, s) in ([0.8, 0.5, 0.28] as [CGFloat]).enumerated() {
                let f = CGMutablePath()
                f.move(to: CGPoint(x: cx - 6 * s, y: gy - 2))
                f.addQuadCurve(to: CGPoint(x: cx + 1 * s, y: gy - 2 - 16 * s), control: CGPoint(x: cx - 8 * s, y: gy - 10 * s))
                f.addQuadCurve(to: CGPoint(x: cx + 6 * s, y: gy - 2), control: CGPoint(x: cx + 8 * s, y: gy - 8 * s))
                f.addQuadCurve(to: CGPoint(x: cx - 6 * s, y: gy - 2), control: CGPoint(x: cx, y: gy + 1))
                Paint.fill(g, f, UIColor(hex: [0xF2643A, 0xFFB03A, 0xFFF0A0][k]))
            }
            // Il treppiede col pentolino
            let iron = UIColor(hex: 0x3A3A44)
            vline(g, cx - 13, gy + 1, cx, 8, iron, 1.1)
            vline(g, cx + 13, gy + 1, cx, 8, iron, 1.1)
            vline(g, cx, 8, cx, 17, iron, 0.7)
            let pot = CGMutablePath()
            pot.move(to: CGPoint(x: cx - 6, y: 17))
            pot.addLine(to: CGPoint(x: cx + 6, y: 17))
            pot.addQuadCurve(to: CGPoint(x: cx - 6, y: 17), control: CGPoint(x: cx, y: 30))
            Paint.fill(g, pot, UIColor(hex: 0x4A4A56))
            Paint.fill(g, Paint.ellipse(cx, 17, 6, 1.8), UIColor(hex: 0x6A4030))
            smoke(g, cx + 1, 12)
            // Le tazze
            for (x, c) in [(6.0, 0xE23A3A), (37.0, 0x3E9A5A)] as [(CGFloat, UInt32)] {
                Paint.fill(g, vr(x - 2.2, gy + 1, 4.4, 4.4), UIColor(hex: c))
                Paint.fill(g, Paint.ellipse(x, gy + 1, 2.2, 0.8), UIColor(hex: 0x6A4030))
                Paint.stroke(g, Paint.circle(x + 2.8, gy + 3, 1.2), UIColor(hex: c), 0.7)
            }
            if rare {
                for (x, a) in [(-11.0, -0.5), (11.0, 0.5)] as [(CGFloat, CGFloat)] {
                    vline(g, cx + x, gy - 1, cx + x * 0.45, gy - 13, UIColor(hex: 0x8A6240), 0.8)
                    Paint.fill(g, CGPath(roundedRect: CGRect(x: cx + x * 0.45 - 2 + a, y: gy - 16, width: 4, height: 4.4), cornerWidth: 1.4, cornerHeight: 1.4, transform: nil), UIColor(hex: 0xFFF6EA))
                }
            }
        }
    }

    static func littlefir(_ rare: Bool) -> ArtImage {
        Paint.image(42, 56, base: 7) { g in
            xmasFir(g, cx: 21, gy: 49, top: 6, half: 15, count: 3, UIColor(hex: rare ? 0x8AB0B8 : 0x2E7A50))
            if rare { var r = RNG("littlefir"); for _ in 0..<6 { star(g, r.range(8, 34), r.range(10, 40), r.range(0.8, 1.4), .white) } }
        }
    }

    static func snowman(_ rare: Bool) -> ArtImage {
        Paint.image(38, 50, base: 7) { g in
            let cx: CGFloat = 19, gy: CGFloat = 43
            Paint.fill(g, Paint.ellipse(cx, gy, 13, 3.2), UIColor(hex: 0x2E3A5A, alpha: 0.16))
            // Le braccia di rametti
            let twig = UIColor(hex: 0x6A4A36)
            vline(g, cx - 6, 26, cx - 15, 19, twig, 1)
            vline(g, cx - 12, 21.5, cx - 14, 24, twig, 0.8)
            vline(g, cx + 6, 26, cx + 15, 20, twig, 1)
            vline(g, cx + 12, 22, cx + 15, 24.5, twig, 0.8)
            for (y, s) in [(34.0, 10.0), (21.0, 7.0)] as [(CGFloat, CGFloat)] {
                Paint.fill(g, Paint.circle(cx, y, s), snowShade)
                Paint.fill(g, Paint.circle(cx - s * 0.12, y - s * 0.12, s * 0.88), snowC)
            }
            for y in [29.0, 33.5, 38.0] as [CGFloat] { Paint.fill(g, Paint.circle(cx, y, 1), UIColor(hex: 0x2A2A32)) }
            Paint.fill(g, Paint.circle(cx - 2.4, 19.5, 0.9), UIColor(hex: 0x2A2A32))
            Paint.fill(g, Paint.circle(cx + 2.4, 19.5, 0.9), UIColor(hex: 0x2A2A32))
            for k in 0..<4 { Paint.fill(g, Paint.circle(cx - 2.4 + CGFloat(k) * 1.6, 24 + (k == 0 || k == 3 ? -0.5 : 0), 0.45), UIColor(hex: 0x2A2A32)) }
            Paint.fill(g, vpoly([(cx, 20.6), (cx + 6, 22), (cx, 22.8)]), UIColor(hex: 0xF2843A))
            if rare {
                Paint.fill(g, vr(cx - 7, 13.4, 14, 1.8), UIColor(hex: 0x2A2A32))
                Paint.fill(g, vr(cx - 4.5, 5, 9, 9), UIColor(hex: 0x2A2A32))
                Paint.fill(g, vr(cx - 4.5, 11, 9, 1.8), UIColor(hex: 0xE23A3A))
            } else {
                // Un secchiello in testa
                Paint.fill(g, vpoly([(cx - 4, 14.6), (cx + 4, 14.6), (cx + 3, 9), (cx - 3, 9)]), UIColor(hex: 0x8A9AAA))
                Paint.fill(g, Paint.ellipse(cx, 9, 3, 1), UIColor(hex: 0xA8B6C4))
            }
        }
    }

    static func giftpile(_ rare: Bool) -> ArtImage {
        Paint.image(44, 36, base: 7) { g in
            let gy: CGFloat = 29
            Paint.fill(g, Paint.ellipse(22, gy, 18, 3.4), UIColor(hex: 0x2E3A5A, alpha: 0.16))
            let gold = UIColor(hex: 0xF2C84A)
            func col(_ h: UInt32) -> UIColor { rare ? UIColor(hex: [0xF2C84A, 0xE8B03A, 0xFFE08A][Int(h % 3)]) : UIColor(hex: h) }
            let rib = rare ? UIColor(hex: 0xE23A3A) : gold
            gift(g, 14, gy - 9, 13, 9, col(0x5AB8F2), rare ? rib : UIColor(hex: 0xFAFAFA))
            gift(g, 5, gy, 12, 10, col(0xE23A3A), rib)
            gift(g, 19, gy, 14, 12, col(0x3E9A5A), rare ? rib : UIColor(hex: 0xE23A3A))
            gift(g, 34, gy, 8, 7, col(0xB58BE0), rib)
            drift(g, 4, gy + 0.5, 5, 2)
            drift(g, 40, gy + 0.8, 4, 1.8)
        }
    }

    // MARK: Casette

    static func gingerhouse(_ rare: Bool) -> ArtImage {
        Paint.image(64, 68, base: 8) { g in
            let gy: CGFloat = 60
            let wall = UIColor(hex: 0xB8763E), icing = UIColor(hex: rare ? 0xF8B8CC : 0xFFFDF8)
            let c = cottage(g, cx: 32, gy: gy, w: 38, wallH: 22, roofH: 20, wall: wall, roof: UIColor(hex: 0x8A5222), tex: .plaster,
                            chimney: UIColor(hex: 0x9A5E2E))
            roofSnow(g, c, w: 38, roofH: 20, icing: icing)
            // Glassa: il bordo dei muri e della porta
            Paint.stroke(g, vr(c.x + 1, c.top + 3, 36, 18.5), icing.alpha(0.9), 0.9)
            door(g, c.apex - 4.5, gy, 9, 14, UIColor(hex: 0xC8322E))
            Paint.stroke(g, CGPath(roundedRect: CGRect(x: c.apex - 5.5, y: gy - 15, width: 11, height: 15), cornerWidth: 4.5, cornerHeight: 4.5, transform: nil), icing, 1)
            for x in [c.x + 3.5, c.x + 28] as [CGFloat] {
                Paint.fill(g, Paint.circle(x + 3, gy - 12, 3.4), UIColor(hex: 0xFFE7A0))
                Paint.stroke(g, Paint.circle(x + 3, gy - 12, 3.4), icing, 1.1)
            }
            // Caramelle sul timpano
            let candy: [UInt32] = rare ? [0xFFFFFF, 0xF27AA8, 0xB58BE0] : [0xE23A3A, 0x3E9A5A, 0xF2C84A]
            for (k, (dx, dy)) in ([(0.0, -11.0), (-5.0, -5.0), (5.0, -5.0)] as [(CGFloat, CGFloat)]).enumerated() {
                Paint.fill(g, Paint.circle(c.apex + dx, c.top + dy, 1.7), UIColor(hex: candy[k]))
                Paint.fill(g, Paint.circle(c.apex + dx - 0.5, c.top + dy - 0.5, 0.5), UIColor.white.alpha(0.8))
            }
            drift(g, c.x - 2, gy, 6, 2.2)
            drift(g, c.x + 44, gy - 2, 6, 2.2)
        }
    }

    static func reindeerstable() -> ArtImage {
        Paint.image(80, 62, base: 8) { g in
            let gy: CGFloat = 54
            let wood = UIColor(hex: 0x9A6240)
            let c = cottage(g, cx: 39, gy: gy, w: 54, wallH: 21, roofH: 17, wall: wood, roof: UIColor(hex: 0x6A3E2E), tex: .planks, depth: 11)
            roofSnow(g, c, w: 54, roofH: 17, depth: 11)
            // Due porte a metà, col fieno e i nomi
            for x in [c.x + 6, c.x + 31] as [CGFloat] {
                Paint.fill(g, vr(x, gy - 17, 17, 17), UIColor(hex: 0x3A2418))
                Paint.fill(g, Paint.ellipse(x + 8.5, gy - 8, 7, 3), UIColor(hex: 0xE2B860))
                Paint.fill(g, vr(x, gy - 8, 17, 8), wood.light(0.12))
                Paint.stroke(g, vr(x, gy - 8, 17, 8), UIColor(hex: 0xF4EEE0), 0.9)
                vline(g, x, gy - 8, x + 17, gy, UIColor(hex: 0xF4EEE0), 0.8)
                vline(g, x + 17, gy - 8, x, gy, UIColor(hex: 0xF4EEE0), 0.8)
                Paint.stroke(g, vr(x, gy - 17, 17, 17), UIColor(hex: 0xF4EEE0), 0.9)
                Paint.fill(g, vr(x + 4.5, gy - 21, 8, 3), UIColor(hex: 0xF2C84A))
            }
            wreath(g, c.apex, c.top - 6, 3)
            // Campanelli appesi
            for k in 0..<4 { Paint.fill(g, Paint.circle(c.x + 25.5 + CGFloat(k) * 1.2, gy - 13 + CGFloat(k % 2) * 2, 1), UIColor(hex: 0xF2C84A)) }
            drift(g, c.x - 2, gy, 7, 2.4)
            drift(g, c.x + 60, gy - 2, 7, 2.4)
        }
    }

    static func letterbox(_ rare: Bool) -> ArtImage {
        Paint.image(26, 44, base: 6) { g in
            let cx: CGFloat = 13, gy: CGFloat = 38
            Paint.fill(g, Paint.ellipse(cx, gy, 8, 2.4), UIColor(hex: 0x2E3A5A, alpha: 0.16))
            let c = UIColor(hex: rare ? 0xF2C84A : 0xD8322E)
            Paint.fill(g, vr(cx - 1.6, 22, 3.2, 16), UIColor(hex: 0x6A4A36))
            let box = CGMutablePath()
            box.move(to: CGPoint(x: cx - 8, y: 24))
            box.addLine(to: CGPoint(x: cx - 8, y: 13))
            box.addQuadCurve(to: CGPoint(x: cx + 8, y: 13), control: CGPoint(x: cx, y: 2))
            box.addLine(to: CGPoint(x: cx + 8, y: 24))
            box.closeSubpath()
            Paint.fill(g, box, c)
            Paint.clipped(g, box) { Paint.fill(g, vr(cx + 3, 0, 8, 26), c.shade(0.2)) }
            Paint.fill(g, vr(cx - 5, 13, 10, 1.6), UIColor(hex: 0x2A1E1E))
            // Le lettere che spuntano
            Paint.fill(g, vpoly([(cx - 4, 13), (cx + 1, 9.5), (cx + 3, 12), (cx + 2, 13)]), UIColor(hex: 0xFAF6EE))
            Paint.fill(g, vpoly([(cx - 1, 13), (cx + 4.5, 10.5), (cx + 5, 13)]), UIColor(hex: 0xF2E4C8))
            Paint.fill(g, Paint.circle(cx, 19, 1.8), UIColor(hex: 0xF2C84A).mix(.white, rare ? 0.6 : 0))
            let cap = CGMutablePath()
            cap.move(to: CGPoint(x: cx - 8.5, y: 12))
            cap.addQuadCurve(to: CGPoint(x: cx + 8.5, y: 12), control: CGPoint(x: cx, y: -1))
            cap.addQuadCurve(to: CGPoint(x: cx - 8.5, y: 12), control: CGPoint(x: cx, y: 5))
            Paint.fill(g, cap, snowC)
            drift(g, cx, gy, 6, 2)
            if rare { star(g, cx + 9, 6, 1.8, UIColor(hex: 0xFFF2B0)) }
        }
    }

    static func icepond(_ rare: Bool) -> ArtImage {
        var r = RNG("icepond\(rare)")
        return Paint.image(64, 38, base: 19) { g in
            let cx: CGFloat = 32, cy: CGFloat = 19
            Paint.fill(g, Paint.ellipse(cx, cy + 1, 31, 16), snowShade)
            Paint.fill(g, Paint.ellipse(cx, cy, 30, 15), snowC)
            let ice = Paint.ellipse(cx, cy + 0.5, 25, 12)
            Paint.linear(g, ice, [UIColor(hex: 0xA8D8EE), UIColor(hex: 0xDFF2FA)], CGPoint(x: cx - 20, y: cy - 10), CGPoint(x: cx + 20, y: cy + 12))
            Paint.clipped(g, ice) {
                // I segni dei pattini e i riflessi
                for _ in 0..<5 {
                    let p = CGMutablePath()
                    let x = r.range(cx - 18, cx + 10), y = r.range(cy - 6, cy + 8)
                    p.move(to: CGPoint(x: x, y: y))
                    p.addQuadCurve(to: CGPoint(x: x + r.range(8, 16), y: y + r.range(-3, 3)), control: CGPoint(x: x + 6, y: y - 4))
                    Paint.stroke(g, p, UIColor.white.alpha(0.7), 0.5)
                }
                Paint.fill(g, vpoly([(cx - 14, cy - 12), (cx - 8, cy - 12), (cx - 16, cy + 12), (cx - 22, cy + 12)]), UIColor.white.alpha(0.28))
            }
            Paint.stroke(g, ice, UIColor(hex: 0x8AC0DC), 0.7)
            if rare { for _ in 0..<7 { let p = spot(&r, cx, cy, 18, 8); star(g, p.x, p.y, r.range(1, 1.8), UIColor(hex: 0xFFF2B0)) } }
        }
    }

    static func lightfir(_ rare: Bool) -> ArtImage {
        var r = RNG("lightfir\(rare)")
        return Paint.image(54, 78, base: 7) { g in
            xmasFir(g, cx: 27, gy: 71, top: 6, half: 21, count: 4, UIColor(hex: rare ? 0xD8A83A : 0x2A7048))
            fairyLights(g, cx: 27, top: 8, base: 62, half: 21, n: 16, &r, colors: rare ? [0xFFFFFF, 0xFFF0B0, 0xE23A3A] : nil)
        }
    }

    // MARK: Officina

    static func toyworkshop(_ rare: Bool) -> ArtImage {
        Paint.image(76, rare ? 82 : 76, base: rare ? 14 : 8) { g in
            let gy: CGFloat = 68
            let c = cottage(g, cx: 37, gy: gy, w: 46, wallH: 27, roofH: 21, wall: UIColor(hex: 0xC8483E), roof: UIColor(hex: 0x2E6A46), tex: .planks,
                            chimney: UIColor(hex: 0xA89C90))
            roofSnow(g, c, w: 46, roofH: 21)
            let trim = UIColor(hex: 0xF4EEE0)
            // Il portone a due ante e la vetrina tonda
            Paint.fill(g, vr(c.x + 5, gy - 17, 15, 17), UIColor(hex: 0x2E6A46))
            Paint.stroke(g, vr(c.x + 5, gy - 17, 15, 17), trim, 1)
            vline(g, c.x + 12.5, gy - 17, c.x + 12.5, gy, trim, 0.8)
            Paint.fill(g, Paint.circle(c.x + 33, gy - 12, 7), UIColor(hex: 0xFFE7A0))
            Paint.stroke(g, Paint.circle(c.x + 33, gy - 12, 7), trim, 1.2)
            // In vetrina: un orsetto e una trottola
            Paint.fill(g, Paint.circle(c.x + 31, gy - 11, 2.4), UIColor(hex: 0xB8763E))
            Paint.fill(g, Paint.circle(c.x + 31, gy - 14, 1.6), UIColor(hex: 0xB8763E))
            Paint.fill(g, vpoly([(c.x + 34.5, gy - 12), (c.x + 38.5, gy - 12), (c.x + 36.5, gy - 8)]), UIColor(hex: 0x5AB8F2))
            // L'insegna con l'ingranaggio
            Paint.fill(g, Paint.circle(c.apex, c.top - 8, 4.4), UIColor(hex: 0xF2C84A))
            for k in 0..<8 {
                let a = CGFloat(k) / 8 * 6.283
                Paint.fill(g, Paint.circle(c.apex + cos(a) * 4.8, c.top - 8 + sin(a) * 4.8, 1.1), UIColor(hex: 0xF2C84A))
            }
            Paint.fill(g, Paint.circle(c.apex, c.top - 8, 1.6), UIColor(hex: 0xC8483E))
            drift(g, c.x - 2, gy, 7, 2.4)
            elf(g, c.x + 24, gy + 1)
            if rare {
                // Il trenino che gira davanti
                let track = Paint.ellipse(37, gy + 5, 30, 5)
                Paint.stroke(g, track, UIColor(hex: 0x6A4A36), 1.6)
                Paint.stroke(g, track, UIColor(hex: 0xC8CCD4), 0.5)
                for (x, col) in [(22.0, 0xE23A3A), (31.0, 0x3E9A5A), (40.0, 0xF2C84A)] as [(CGFloat, UInt32)] {
                    Paint.fill(g, CGPath(roundedRect: CGRect(x: x, y: gy + 4, width: 7.5, height: 5), cornerWidth: 1, cornerHeight: 1, transform: nil), UIColor(hex: col))
                    Paint.fill(g, Paint.circle(x + 1.8, gy + 9.4, 1.2), UIColor(hex: 0x2A2A32))
                    Paint.fill(g, Paint.circle(x + 5.8, gy + 9.4, 1.2), UIColor(hex: 0x2A2A32))
                }
                Paint.fill(g, vr(23.5, gy + 1, 2, 3.4), UIColor(hex: 0x2A2A32))
                smoke(g, 24.5, gy - 1)
            }
        }
    }

    static func postoffice() -> ArtImage {
        Paint.image(70, 74, base: 8) { g in
            let gy: CGFloat = 66
            let c = cottage(g, cx: 34, gy: gy, w: 42, wallH: 26, roofH: 20, wall: UIColor(hex: 0x7A9CC0), roof: UIColor(hex: 0x3E4E6E), tex: .planks,
                            chimney: UIColor(hex: 0xA89C90))
            roofSnow(g, c, w: 42, roofH: 20)
            door(g, c.x + 5, gy, 10, 16, UIColor(hex: 0xC8322E))
            window(g, c.x + 22, gy - 18, 12, 9)
            // Lo sportello con i pacchi
            Paint.fill(g, vr(c.x + 21, gy - 9, 14, 1.8), UIColor(hex: 0xF4EEE0))
            gift(g, c.x + 23, gy - 9, 4, 3.4, UIColor(hex: 0xC8A070), UIColor(hex: 0xE23A3A))
            // L'insegna: una busta
            let ex = c.apex - 5.5, ey = c.top - 11
            Paint.fill(g, vr(ex, ey, 11, 7.5), UIColor(hex: 0xFAF6EE))
            Paint.stroke(g, vr(ex, ey, 11, 7.5), UIColor(hex: 0x3E4E6E), 0.6)
            vline(g, ex, ey, ex + 5.5, ey + 4, UIColor(hex: 0x3E4E6E), 0.6)
            vline(g, ex + 11, ey, ex + 5.5, ey + 4, UIColor(hex: 0x3E4E6E), 0.6)
            Paint.fill(g, Paint.circle(ex + 5.5, ey + 4.4, 1.1), UIColor(hex: 0xE23A3A))
            // Sacchi di lettere davanti
            for x in [c.x + 40, c.x + 46] as [CGFloat] {
                Paint.fill(g, Paint.ellipse(x, gy - 3, 3.6, 4.4), UIColor(hex: 0xC8A070))
                Paint.fill(g, vr(x - 1.4, gy - 8.6, 2.8, 2), UIColor(hex: 0xA8845A))
            }
            Paint.fill(g, vr(c.x + 44, gy - 10.5, 4, 2.6), UIColor(hex: 0xFAF6EE))
            drift(g, c.x - 2, gy, 6, 2.2)
        }
    }

    static func cookieoven(_ rare: Bool) -> ArtImage {
        Paint.image(70, 74, base: 8) { g in
            let gy: CGFloat = 66
            let c = cottage(g, cx: 35, gy: gy, w: 44, wallH: 25, roofH: 21, wall: UIColor(hex: 0xF2E4C8), roof: UIColor(hex: 0xB85A3E), tex: .plaster,
                            chimney: UIColor(hex: 0xB0766A))
            roofSnow(g, c, w: 44, roofH: 21)
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: c.x + 24, y: gy - 3))
            mouth.addLine(to: CGPoint(x: c.x + 24, y: gy - 11))
            mouth.addQuadCurve(to: CGPoint(x: c.x + 38, y: gy - 11), control: CGPoint(x: c.x + 31, y: gy - 19))
            mouth.addLine(to: CGPoint(x: c.x + 38, y: gy - 3))
            mouth.closeSubpath()
            Paint.stroke(g, mouth, UIColor(hex: 0xB0766A), 2.6)
            Paint.fill(g, mouth, UIColor(hex: 0x3A1E14))
            Paint.radial(g, [UIColor(hex: 0xFFC84A), UIColor(hex: 0xF2643A), UIColor(hex: 0x3A1E14, alpha: 0)], CGPoint(x: c.x + 31, y: gy - 4), 9, clip: mouth)
            door(g, c.x + 5, gy, 9, 15, UIColor(hex: 0x2E6A46))
            wreath(g, c.x + 9.5, gy - 10, 2.2)
            window(g, c.apex - 3, c.top - 10, 6, 6)
            // L'insegna: un biscotto a stella
            vline(g, c.x + 44, c.top + 5, c.x + 52, c.top + 5, UIColor(hex: 0x4A4A52), 1)
            Paint.fill(g, Paint.circle(c.x + 49, c.top + 11, 5), UIColor(hex: 0x8A5A3A))
            star(g, c.x + 49, c.top + 11, 3.6, UIColor(hex: rare ? 0xFFF2B0 : 0xE8B060))
            if rare { for (dx, dy) in [(-6.0, -6.0), (6.0, 5.0), (-4.0, 7.0)] as [(CGFloat, CGFloat)] { star(g, c.x + 49 + dx, c.top + 11 + dy, 1.4, UIColor(hex: 0xFFF2B0)) } }
            drift(g, c.x - 2, gy, 6, 2.2)
        }
    }

    static func icerink() -> ArtImage {
        Paint.image(76, 52, base: 20) { g in
            let cx: CGFloat = 38, cy: CGFloat = 30
            Paint.fill(g, vpoly([(cx - 36, cy), (cx, cy - 18), (cx + 36, cy), (cx, cy + 18)]), snowC)
            let ice = vpoly([(cx - 30, cy), (cx, cy - 15), (cx + 30, cy), (cx, cy + 15)])
            Paint.linear(g, ice, [UIColor(hex: 0xA8D8EE), UIColor(hex: 0xE4F4FB)], CGPoint(x: cx - 30, y: cy - 10), CGPoint(x: cx + 30, y: cy + 12))
            Paint.clipped(g, ice) {
                Paint.stroke(g, Paint.ellipse(cx - 4, cy + 2, 13, 5), UIColor.white.alpha(0.75), 0.5)
                Paint.stroke(g, Paint.ellipse(cx + 8, cy - 3, 8, 3), UIColor.white.alpha(0.75), 0.5)
                Paint.fill(g, vpoly([(cx - 12, cy - 18), (cx - 6, cy - 18), (cx - 20, cy + 18), (cx - 26, cy + 18)]), UIColor.white.alpha(0.25))
            }
            let wood = UIColor(hex: 0xC8322E)
            func rail(_ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat)) {
                vline(g, a.0, a.1 - 4, b.0, b.1 - 4, wood, 1.3)
                for k in 0...3 {
                    let t = CGFloat(k) / 3
                    Paint.fill(g, vr(a.0 + (b.0 - a.0) * t - 0.8, a.1 + (b.1 - a.1) * t - 6, 1.6, 6.5), UIColor(hex: 0xFAFAFA))
                }
            }
            rail((cx - 30, cy), (cx, cy - 15))
            rail((cx, cy - 15), (cx + 30, cy))
            // I pali con le lucine
            for (x, y) in [(cx - 30, cy), (cx + 30, cy)] as [(CGFloat, CGFloat)] { Paint.fill(g, vr(x - 0.9, y - 22, 1.8, 22), UIColor(hex: 0x6A4A36)) }
            let wire = CGMutablePath()
            wire.move(to: CGPoint(x: cx - 30, y: cy - 22))
            wire.addQuadCurve(to: CGPoint(x: cx + 30, y: cy - 22), control: CGPoint(x: cx, y: cy - 10))
            Paint.stroke(g, wire, UIColor(hex: 0x3A3A42), 0.5)
            for k in 1..<9 {
                let t = CGFloat(k) / 9
                let x = cx - 30 + 60 * t, y = cy - 22 + 24 * t * (1 - t) + 1
                let c = UIColor(hex: bulbs[k % 5])
                Paint.radial(g, [c.alpha(0.6), c.alpha(0)], CGPoint(x: x, y: y), 4, clip: nil)
                Paint.fill(g, Paint.circle(x, y, 1.3), c)
            }
            rail((cx - 30, cy), (cx - 8, cy + 11))
            rail((cx + 8, cy + 11), (cx + 30, cy))
        }
    }

    static func chestnutstall(_ rare: Bool) -> ArtImage {
        Paint.image(46, 52, base: 8) { g in
            let gy: CGFloat = 44, x: CGFloat = 22
            Paint.fill(g, Paint.ellipse(23, gy, 19, 3.6), UIColor(hex: 0x2E3A5A, alpha: 0.16))
            let wood = UIColor(hex: 0x9A7448)
            for px in [-11.0, 11.0] as [CGFloat] { Paint.fill(g, vr(x + px - 0.9, gy - 28, 1.8, 28), wood.shade(0.2)) }
            Paint.fill(g, vr(x - 12, gy - 11, 24, 11), wood)
            Paint.fill(g, vr(x - 12, gy - 11, 24, 2), wood.light(0.25))
            wallTex(g, CGRect(x: x - 12, y: gy - 9, width: 24, height: 9), wood, .planks)
            if rare {
                for k in 0..<4 {
                    let ax = x - 8 + CGFloat(k) * 5.4
                    vline(g, ax, gy - 13, ax, gy - 19, UIColor(hex: 0xC8A070), 0.7)
                    Paint.fill(g, Paint.circle(ax, gy - 14.5, 2.4), UIColor(hex: 0xC8222E))
                    Paint.fill(g, Paint.circle(ax - 0.8, gy - 15.3, 0.7), UIColor.white.alpha(0.8))
                }
            } else {
                // Il braciere con le castagne
                Paint.fill(g, Paint.ellipse(x - 3, gy - 12, 7, 2.4), UIColor(hex: 0x3A3A44))
                Paint.radial(g, [UIColor(hex: 0xFF9A3A, alpha: 0.7), UIColor(hex: 0xFF9A3A, alpha: 0)], CGPoint(x: x - 3, y: gy - 13), 8, clip: nil)
                for k in 0..<5 { Paint.fill(g, Paint.ellipse(x - 7 + CGFloat(k) * 2, gy - 12.6 - CGFloat(k % 2), 1.2, 0.9), UIColor(hex: 0x6A3E22)) }
                // I cartocci
                for cx2 in [x + 6, x + 9.5] as [CGFloat] { Paint.fill(g, vpoly([(cx2 - 1.8, gy - 15.5), (cx2 + 1.8, gy - 15.5), (cx2, gy - 11)]), UIColor(hex: 0xFAF6EE)) }
            }
            let tent = vpoly([(x - 15, gy - 25), (x - 11, gy - 34), (x + 11, gy - 34), (x + 15, gy - 25)])
            Paint.fill(g, tent, UIColor(hex: 0xC8322E))
            Paint.clipped(g, tent) {
                for k in 0..<4 { Paint.fill(g, vpoly([(x - 11 + CGFloat(k) * 7.3, gy - 34), (x - 11 + CGFloat(k) * 7.3 + 3.6, gy - 34), (x - 15 + CGFloat(k) * 10 + 5, gy - 25), (x - 15 + CGFloat(k) * 10, gy - 25)]), UIColor(hex: 0xFAF4EA)) }
            }
            Paint.fill(g, CGPath(roundedRect: CGRect(x: x - 12, y: gy - 37, width: 24, height: 4), cornerWidth: 2, cornerHeight: 2, transform: nil), snowC)
            for k in 0..<7 { Paint.fill(g, Paint.circle(x - 13 + CGFloat(k) * 4.3, gy - 25, 2), UIColor(hex: k % 2 == 0 ? 0xC8322E : 0xFAF4EA)) }
            drift(g, 5, gy, 5, 2)
        }
    }

    // MARK: Vigilia

    static func greattree() -> ArtImage {
        var r = RNG("greattree")
        return Paint.image(78, 128, base: 8) { g in
            let cx: CGFloat = 39, gy: CGFloat = 120
            Paint.radial(g, [UIColor(hex: 0xFFF2B0, alpha: 0.5), UIColor(hex: 0xFFF2B0, alpha: 0)], CGPoint(x: cx, y: 12), 18, clip: nil)
            xmasFir(g, cx: cx, gy: gy, top: 14, half: 33, count: 6, UIColor(hex: 0x24683E))
            // Il filo dorato, le palline e le lucine
            for k in 0..<4 {
                let y = 44 + CGFloat(k) * 17, hw = 10 + CGFloat(k) * 6
                let p = CGMutablePath()
                p.move(to: CGPoint(x: cx - hw, y: y))
                p.addQuadCurve(to: CGPoint(x: cx + hw, y: y - 4), control: CGPoint(x: cx, y: y + 7))
                Paint.stroke(g, p, UIColor(hex: 0xF2C84A, alpha: 0.85), 0.9)
            }
            for _ in 0..<14 {
                let t = r.range(0.18, 0.95)
                let x = cx + r.range(-1, 1) * 33 * t * 0.8, y = 14 + 96 * t
                Paint.fill(g, Paint.circle(x, y, 2), UIColor(hex: [0xE23A3A, 0xF2C84A, 0x5AB8F2][r.int(3)]))
                Paint.fill(g, Paint.circle(x - 0.6, y - 0.6, 0.6), UIColor.white.alpha(0.8))
            }
            fairyLights(g, cx: cx, top: 16, base: 108, half: 33, n: 22, &r)
            star(g, cx, 11, 6.5, UIColor(hex: 0xF2C84A))
            star(g, cx, 11, 3.4, UIColor(hex: 0xFFF6C8))
            // I regali sotto
            gift(g, cx - 20, gy + 1, 9, 7, UIColor(hex: 0xE23A3A), UIColor(hex: 0xF2C84A))
            gift(g, cx - 9, gy + 2, 7, 5.5, UIColor(hex: 0x5AB8F2), UIColor(hex: 0xFAFAFA))
            gift(g, cx + 10, gy + 1.5, 10, 8, UIColor(hex: 0xB58BE0), UIColor(hex: 0xF2C84A))
        }
    }

    /// La slitta: pattini ricurvi, cassone e un sacco di regali.
    private static func sleigh(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ c: UIColor) {
        let runner = CGMutablePath()
        runner.move(to: CGPoint(x: x + 24, y: y))
        runner.addLine(to: CGPoint(x: x + 2, y: y))
        runner.addQuadCurve(to: CGPoint(x: x - 2, y: y - 8), control: CGPoint(x: x - 5, y: y - 1))
        Paint.stroke(g, runner, UIColor(hex: 0xF2C84A), 1.3)
        for sx in [x + 6, x + 19] as [CGFloat] { vline(g, sx, y, sx, y - 3, UIColor(hex: 0xF2C84A), 1) }
        let body = CGMutablePath()
        body.move(to: CGPoint(x: x + 1, y: y - 3))
        body.addQuadCurve(to: CGPoint(x: x + 3, y: y - 12), control: CGPoint(x: x - 2, y: y - 9))
        body.addLine(to: CGPoint(x: x + 9, y: y - 9))
        body.addLine(to: CGPoint(x: x + 18, y: y - 9))
        body.addQuadCurve(to: CGPoint(x: x + 25, y: y - 14), control: CGPoint(x: x + 24, y: y - 9))
        body.addLine(to: CGPoint(x: x + 24, y: y - 3))
        body.closeSubpath()
        Paint.fill(g, Paint.ellipse(x + 16, y - 11, 5, 4.6), UIColor(hex: 0x8A5A3A))
        Paint.fill(g, vr(x + 12, y - 15, 3.4, 3), UIColor(hex: 0x5AB8F2))
        Paint.fill(g, body, c)
        Paint.stroke(g, body, c.shade(0.35), 0.6)
        vline(g, x + 3, y - 5.5, x + 23, y - 5.5, UIColor(hex: 0xF2C84A), 0.8)
    }

    static func sleighshed(_ rare: Bool) -> ArtImage {
        Paint.image(82, 68, base: 10) { g in
            let gy: CGFloat = 56
            let c = cottage(g, cx: 37, gy: gy, w: 48, wallH: 22, roofH: 18, wall: UIColor(hex: 0x8A5E40), roof: UIColor(hex: 0x4A3A3A), tex: .planks, depth: 11)
            roofSnow(g, c, w: 48, roofH: 18, depth: 11)
            // Il portone spalancato, buio dentro
            Paint.fill(g, vr(c.x + 7, gy - 19, 34, 19), UIColor(hex: 0x2A1E1E))
            Paint.stroke(g, vr(c.x + 7, gy - 19, 34, 19), UIColor(hex: 0xF4EEE0), 1)
            Paint.fill(g, Paint.circle(c.apex, c.top - 7, 2.6), UIColor(hex: 0xFFE7A0))
            Paint.stroke(g, Paint.circle(c.apex, c.top - 7, 2.6), UIColor(hex: 0xF4EEE0), 0.8)
            elf(g, c.x + 14, gy - 1)
            // La slitta, mezza fuori
            sleigh(g, c.x + 22, gy + 5, UIColor(hex: rare ? 0xF2C84A : 0xC8322E))
            if rare { star(g, c.x + 50, gy - 10, 2, UIColor(hex: 0xFFF2B0)); star(g, c.x + 26, gy - 8, 1.4, UIColor(hex: 0xFFF2B0)) }
            // Le redini appese
            vline(g, c.x + 3.5, gy - 15, c.x + 3.5, gy - 6, UIColor(hex: 0xC8322E), 0.9)
            for k in 0..<3 { Paint.fill(g, Paint.circle(c.x + 3.5, gy - 13 + CGFloat(k) * 3, 0.9), UIColor(hex: 0xF2C84A)) }
            drift(g, c.x - 2, gy, 7, 2.4)
        }
    }

    static func icecarousel() -> ArtImage {
        Paint.image(70, 70, base: 9) { g in
            let cx: CGFloat = 35, gy: CGFloat = 60
            Paint.fill(g, Paint.ellipse(cx, gy, 30, 5), UIColor(hex: 0x2E3A5A, alpha: 0.18))
            let ice = UIColor(hex: 0xBFE2F4), deep = UIColor(hex: 0x6AAAD8)
            // La pedana
            Paint.fill(g, vr(cx - 26, gy - 5, 52, 4), deep)
            Paint.fill(g, Paint.ellipse(cx, gy - 1, 26, 5), deep)
            Paint.fill(g, Paint.ellipse(cx, gy - 5, 26, 5), ice.light(0.3))
            Paint.fill(g, vr(cx - 2, 24, 4, gy - 29), ice)
            // I cavallini di ghiaccio sui pali
            for (x, dy) in [(-17.0, 0.0), (0.0, 3.0), (17.0, -1.0)] as [(CGFloat, CGFloat)] {
                let px = cx + x, py = gy - 14 + dy
                vline(g, px, 24, px, gy - 5, UIColor(hex: 0xF2C84A), 0.8)
                Paint.fill(g, Paint.ellipse(px, py, 5.4, 3), UIColor.white)
                Paint.fill(g, Paint.ellipse(px + 4.6, py - 3.4, 2.4, 2), UIColor.white)
                vline(g, px + 3.4, py - 1.6, px + 4.4, py - 3, UIColor.white, 2)
                for lx in [-3.2, 2.8] as [CGFloat] { vline(g, px + lx, py + 2, px + lx - 0.6, py + 6, UIColor.white, 1.2) }
                Paint.fill(g, vr(px - 2, py - 2.4, 4, 2), UIColor(hex: 0xE23A3A))
            }
            // Il tetto a spicchi, con la neve
            let roof = vpoly([(cx - 30, 26), (cx, 6), (cx + 30, 26)])
            Paint.fill(g, roof, deep)
            Paint.clipped(g, roof) {
                for k in 0..<6 where k % 2 == 0 {
                    Paint.fill(g, vpoly([(cx, 6), (cx - 30 + CGFloat(k) * 10, 26), (cx - 30 + CGFloat(k + 1) * 10, 26)]), UIColor.white)
                }
                Paint.fill(g, vpoly([(cx, 6), (cx + 30, 26), (cx + 12, 26)]), UIColor(hex: 0x2C3A5A, alpha: 0.18))
            }
            for k in 0..<7 { Paint.fill(g, Paint.circle(cx - 27 + CGFloat(k) * 9, 26.5, 2.6), k % 2 == 0 ? deep : UIColor.white) }
            for k in 0..<7 {
                let c = UIColor(hex: bulbs[k % 5])
                Paint.radial(g, [c.alpha(0.6), c.alpha(0)], CGPoint(x: cx - 27 + CGFloat(k) * 9, y: 30), 3.4, clip: nil)
                Paint.fill(g, Paint.circle(cx - 27 + CGFloat(k) * 9, 30, 1.1), c)
            }
            star(g, cx, 5, 3.6, UIColor(hex: 0xF2C84A))
        }
    }

    static func santahouse() -> ArtImage {
        Paint.image(86, 96, base: 9) { g in
            let gy: CGFloat = 87
            let trim = UIColor(hex: 0xFAF6EE)
            let c = cottage(g, cx: 42, gy: gy, w: 56, wallH: 40, roofH: 24, wall: UIColor(hex: 0xC8322E), roof: UIColor(hex: 0x6A2A26), tex: .planks, depth: 12)
            // Il camino più grande del mondo
            let chx = c.apex + 10
            Paint.fill(g, vr(chx, c.top - 30, 11, 26), UIColor(hex: 0xA85A4A))
            Paint.fill(g, vr(chx + 7, c.top - 30, 4, 26), UIColor(hex: 0x8A4438))
            Paint.fill(g, CGPath(roundedRect: CGRect(x: chx - 1.5, y: c.top - 34, width: 14, height: 5), cornerWidth: 2.4, cornerHeight: 2.4, transform: nil), snowC)
            smoke(g, chx + 5.5, c.top - 38)
            roofSnow(g, c, w: 56, roofH: 24, depth: 12)
            Paint.fill(g, vr(c.x, gy - 21, 56, 1.8), trim)
            // Porta col fiocco e la ghirlanda
            door(g, c.apex - 6, gy, 12, 18, UIColor(hex: 0x2E6A46))
            wreath(g, c.apex, gy - 10.5, 2.8)
            for x in [c.x + 6, c.x + 41] as [CGFloat] { window(g, x, gy - 15, 9, 9, shutters: UIColor(hex: 0x2E6A46)) }
            for x in [c.x + 6, c.x + 23.5, c.x + 41] as [CGFloat] { window(g, x, gy - 36, 9, 9) }
            window(g, c.apex - 3, c.top - 13, 6, 6)
            // Lucine lungo la grondaia
            for k in 0..<10 {
                let col = UIColor(hex: bulbs[k % 5])
                let x = c.x + 3 + CGFloat(k) * 5.6
                Paint.radial(g, [col.alpha(0.55), col.alpha(0)], CGPoint(x: x, y: gy - 23), 3.4, clip: nil)
                Paint.fill(g, Paint.circle(x, gy - 23, 1.1), col)
            }
            // Bastoncini di zucchero ai lati della porta
            for s in [-1.0, 1.0] as [CGFloat] {
                let x = c.apex + s * 10
                vline(g, x, gy, x, gy - 9, UIColor(hex: 0xFAFAFA), 1.6)
                let hook = CGMutablePath()
                hook.addArc(center: CGPoint(x: x + s * 1.8, y: gy - 9), radius: 1.8, startAngle: s > 0 ? .pi : 0, endAngle: s > 0 ? 0 : .pi, clockwise: s < 0)
                Paint.stroke(g, hook, UIColor(hex: 0xFAFAFA), 1.6)
                for k in 0..<3 { vline(g, x - 0.8, gy - 2 - CGFloat(k) * 3, x + 0.8, gy - 3 - CGFloat(k) * 3, UIColor(hex: 0xE23A3A), 0.8) }
            }
            drift(g, c.x - 3, gy, 8, 2.6)
            drift(g, c.x + 62, gy - 3, 8, 2.6)
        }
    }

    // MARK: Leggende

    static func icepalace() -> ArtImage {
        Paint.image(96, 124, base: 9) { g in
            let gy: CGFloat = 115
            Paint.fill(g, Paint.ellipse(48, gy, 42, 5), UIColor(hex: 0x2E3A5A, alpha: 0.18))
            Paint.radial(g, [UIColor(hex: 0xCFF2FF, alpha: 0.45), UIColor(hex: 0xCFF2FF, alpha: 0)], CGPoint(x: 48, y: 60), 60, clip: nil)
            let ice = UIColor(hex: 0xBFE2F4), roof = UIColor(hex: 0x7AB8E8)
            // La torre centrale, altissima
            let kx = shaft(g, cx: 49, top: 34, gy: gy - 6, w: 22, depth: 8, wall: ice, tex: .plaster)
            spire(g, fx: kx, y: 34, w: 22, depth: 8, h: 30, roof)
            for y in [46.0, 64.0, 82.0] as [CGFloat] {
                Paint.fill(g, CGPath(roundedRect: CGRect(x: kx + 8.5, y: y, width: 5, height: 10), cornerWidth: 2.5, cornerHeight: 2.5, transform: nil), UIColor(hex: 0xEAF8FF))
            }
            // Le torri ai lati
            for (cx, top, h) in [(21.0, 62.0, 22.0), (78.0, 68.0, 20.0)] as [(CGFloat, CGFloat, CGFloat)] {
                let fx = shaft(g, cx: cx, top: top, gy: gy, w: 15, depth: 6, wall: ice.light(0.15), tex: .plaster)
                spire(g, fx: fx, y: top, w: 15, depth: 6, h: h, roof.light(0.1))
                Paint.fill(g, CGPath(roundedRect: CGRect(x: fx + 5.5, y: top + 10, width: 4, height: 8), cornerWidth: 2, cornerHeight: 2, transform: nil), UIColor(hex: 0xEAF8FF))
            }
            // Il corpo davanti, con il portale
            let bx: CGFloat = 28, bw: CGFloat = 44, bt: CGFloat = 86
            let body = vr(bx, bt, bw, gy - bt)
            Paint.linear(g, body, [UIColor(hex: 0xDFF2FA), ice], CGPoint(x: bx, y: bt), CGPoint(x: bx + bw, y: gy))
            battlements(g, bx, bt, bw, UIColor(hex: 0xEAF8FF), n: 7)
            let gate = CGMutablePath()
            gate.move(to: CGPoint(x: 43, y: gy))
            gate.addLine(to: CGPoint(x: 43, y: gy - 12))
            gate.addQuadCurve(to: CGPoint(x: 57, y: gy - 12), control: CGPoint(x: 50, y: gy - 24))
            gate.addLine(to: CGPoint(x: 57, y: gy))
            gate.closeSubpath()
            Paint.linear(g, gate, [UIColor(hex: 0x4A8AC8), UIColor(hex: 0x8AC8F2)], CGPoint(x: 50, y: gy - 20), CGPoint(x: 50, y: gy))
            Paint.stroke(g, gate, UIColor.white.alpha(0.9), 1)
            // Riflessi e ghiaccioli
            for (x, y, h) in [(32.0, 90.0, 16.0), (66.0, 92.0, 12.0), (kx + 3, 40.0, 30.0)] as [(CGFloat, CGFloat, CGFloat)] {
                Paint.fill(g, vr(x, y, 1.6, h), UIColor.white.alpha(0.5))
            }
            for k in 0..<6 {
                let x = bx + 4 + CGFloat(k) * 7.2
                Paint.fill(g, vpoly([(x - 1, bt + 1), (x + 1, bt + 1), (x, bt + 5 + CGFloat(k % 2) * 2)]), UIColor.white.alpha(0.85))
            }
            var r = RNG("icepalace")
            for _ in 0..<8 { star(g, r.range(8, 88), r.range(10, 100), r.range(0.8, 1.6), .white) }
        }
    }

    static func polarstar() -> ArtImage {
        var r = RNG("polarstar")
        return Paint.image(56, 86, base: 8) { g in
            let cx: CGFloat = 28, gy: CGFloat = 78
            drift(g, cx, gy, 16, 4)
            // La scia di luce che scende fino a terra
            let beam = vpoly([(cx - 3, 30), (cx + 3, 30), (cx + 10, gy - 1), (cx - 10, gy - 1)])
            Paint.linear(g, beam, [UIColor(hex: 0xFFF6C8, alpha: 0.75), UIColor(hex: 0xFFF6C8, alpha: 0.05)], CGPoint(x: cx, y: 30), CGPoint(x: cx, y: gy))
            Paint.radial(g, [UIColor(hex: 0xFFF6C8, alpha: 0.9), UIColor(hex: 0xFFE27A, alpha: 0.3), UIColor(hex: 0xFFE27A, alpha: 0)], CGPoint(x: cx, y: 26), 26, clip: nil)
            // Quattro raggi lunghi e la stella
            for (dx, dy) in [(0.0, 22.0), (22.0, 0.0), (0.0, -22.0), (-22.0, 0.0)] as [(CGFloat, CGFloat)] {
                let px: CGFloat = dy == 0 ? 0 : 2.2, py: CGFloat = dx == 0 ? 0 : 2.2
                Paint.fill(g, vpoly([(cx + dx, 26 + dy), (cx + px, 26 + py), (cx - px, 26 - py)]), UIColor(hex: 0xFFFBE8))
            }
            star(g, cx, 26, 12, UIColor(hex: 0xF2C84A))
            star(g, cx, 26, 7.5, UIColor(hex: 0xFFF6C8))
            Paint.fill(g, Paint.circle(cx, 26, 2.4), .white)
            for _ in 0..<10 { star(g, r.range(6, 50), r.range(6, gy - 6), r.range(0.7, 1.5), UIColor(hex: 0xFFF6C8)) }
        }
    }

    // MARK: Nati da soli

    static func santaFlora(_ id: String, _ r: inout RNG) -> ArtImage? {
        switch id {
        case "snowmound":
            let big = r.chance(0.5)
            return Paint.image(24, 12, base: 4) { g in
                drift(g, 12, 8, big ? 10 : 7, big ? 3.6 : 2.6)
                if big { drift(g, 6, 9, 4.5, 2) }
            }
        case "holly":
            var rr = RNG("holly\(r.int(3))")
            return Paint.image(22, 18, base: 4) { g in
                drift(g, 11, 14, 8, 2.4)
                for _ in 0..<7 { leaf(g, 11 + rr.range(-2, 2), 12 + rr.range(-1, 1), rr.range(-3.6, 0.4), rr.range(5, 7), UIColor(hex: [0x2E7A46, 0x3E8E52, 0x246A3C][rr.int(3)])) }
                for (x, y) in [(10.0, 10.0), (12.6, 11.0), (11.0, 12.6)] as [(CGFloat, CGFloat)] {
                    Paint.fill(g, Paint.circle(x, y, 1.5), UIColor(hex: 0xD8222E))
                    Paint.fill(g, Paint.circle(x - 0.4, y - 0.4, 0.4), UIColor.white.alpha(0.8))
                }
            }
        case "candycane":
            return Paint.image(16, 24, base: 4) { g in
                drift(g, 8, 20, 6, 2)
                let cane = CGMutablePath()
                cane.move(to: CGPoint(x: 6, y: 20))
                cane.addLine(to: CGPoint(x: 6, y: 8))
                cane.addArc(center: CGPoint(x: 9, y: 8), radius: 3, startAngle: .pi, endAngle: 0, clockwise: false)
                Paint.stroke(g, cane, UIColor(hex: 0xFAFAFA), 2.6)
                Paint.clipped(g, cane.copy(strokingWithWidth: 2.6, lineCap: .round, lineJoin: .round, miterLimit: 1)) {
                    for k in 0..<9 { vline(g, 2, 21 - CGFloat(k) * 2.6, 14, 18 - CGFloat(k) * 2.6, UIColor(hex: 0xE23A3A), 1) }
                }
            }
        case "giftbox":
            let k = r.int(3)
            return Paint.image(18, 18, base: 4) { g in
                drift(g, 9, 14, 7, 2.2)
                gift(g, 4.5, 14, 9, 7, UIColor(hex: [0xE23A3A, 0x5AB8F2, 0x3E9A5A][k]), UIColor(hex: k == 1 ? 0xFAFAFA : 0xF2C84A))
            }
        case "snowlantern":
            return Paint.image(16, 26, base: 4) { g in
                drift(g, 8, 22, 6, 2)
                let iron = UIColor(hex: 0x3A3A44)
                Paint.radial(g, [UIColor(hex: 0xFFD27A, alpha: 0.7), UIColor(hex: 0xFFD27A, alpha: 0)], CGPoint(x: 8, y: 14), 9, clip: nil)
                Paint.fill(g, vr(4.5, 9, 7, 11), UIColor(hex: 0xFFE7A0))
                Paint.stroke(g, vr(4.5, 9, 7, 11), iron, 0.8)
                vline(g, 8, 9, 8, 20, iron, 0.5)
                Paint.fill(g, vpoly([(3.5, 9), (8, 5), (12.5, 9)]), iron)
                Paint.fill(g, CGPath(roundedRect: CGRect(x: 3.5, y: 4.6, width: 9, height: 2.6), cornerWidth: 1.3, cornerHeight: 1.3, transform: nil), snowC)
                Paint.stroke(g, Paint.circle(8, 3.4, 1.3), iron, 0.6)
            }
        case "fallenstar":
            return Paint.image(18, 16, base: 4) { g in
                drift(g, 9, 12, 7, 2.2)
                Paint.radial(g, [UIColor(hex: 0xFFF2B0, alpha: 0.8), UIColor(hex: 0xFFF2B0, alpha: 0)], CGPoint(x: 9, y: 8), 8, clip: nil)
                star(g, 9, 8, 4.4, UIColor(hex: 0xF2C84A))
                star(g, 9, 8, 2.2, UIColor(hex: 0xFFF6C8))
            }
        default: return nil
        }
    }

    // MARK: Evolute

    static func santaEvolved(_ id: String, rare: Bool, front: Bool, _ g: CGContext, _ r: inout RNG) {
        guard front else { return }
        switch id {
        case "elftent":
            for x in [9.0, 37.0] as [CGFloat] {
                vline(g, x, 40, x, 27, UIColor(hex: 0x6A4A36), 0.9)
                Paint.radial(g, [UIColor(hex: 0xFFD27A, alpha: 0.7), UIColor(hex: 0xFFD27A, alpha: 0)], CGPoint(x: x, y: 27), 6, clip: nil)
                Paint.fill(g, vr(x - 1.8, 24.5, 3.6, 4.6), UIColor(hex: 0xFFE7A0))
                Paint.stroke(g, vr(x - 1.8, 24.5, 3.6, 4.6), UIColor(hex: 0x3A3A44), 0.6)
            }
        case "littlefir":
            star(g, 21, 8, 4.2, UIColor(hex: 0xF2C84A))
            star(g, 21, 8, 2, UIColor(hex: 0xFFF6C8))
            var rr = RNG("littlefirE")
            for i in 0..<6 { let t = rr.range(0.3, 0.9); Paint.fill(g, Paint.circle(21 + rr.range(-1, 1) * 13 * t, 8 + 32 * t, 1.3), UIColor(hex: bulbs[i % 5])) }
        case "snowman":
            Paint.fill(g, CGPath(roundedRect: CGRect(x: 12.5, y: 25.4, width: 13, height: 3), cornerWidth: 1.5, cornerHeight: 1.5, transform: nil), UIColor(hex: 0xD8222E))
            Paint.fill(g, vr(21, 27, 3, 8), UIColor(hex: 0xD8222E))
            for k in 0..<3 { vline(g, 21, 29 + CGFloat(k) * 2.2, 24, 29 + CGFloat(k) * 2.2, UIColor(hex: 0xFAFAFA), 0.6) }
        case "giftpile":
            let gold = UIColor(hex: 0xF2C84A)
            gift(g, 8, 13, 9, 7, UIColor(hex: rare ? 0xFFE08A : 0xF2843A), rare ? UIColor(hex: 0xE23A3A) : gold)
            gift(g, 26, 12, 10, 8, UIColor(hex: rare ? 0xE8B03A : 0xF27AA8), rare ? UIColor(hex: 0xE23A3A) : UIColor(hex: 0xFAFAFA))
            gift(g, 17, 6, 8, 6, UIColor(hex: rare ? 0xF2C84A : 0x7AD88A), rare ? UIColor(hex: 0xE23A3A) : gold)
        case "gingerhouse":
            let candy: [UInt32] = [0xE23A3A, 0x5AB8F2, 0xF2C84A, 0x7AD88A, 0xF27AA8]
            for k in 0..<8 {
                let t = (CGFloat(k) + 0.5) / 8
                let left = k % 2 == 0
                let x = 27 + (left ? -1 : 1) * 19 * (1 - t), y = 39 - 20 * t
                Paint.fill(g, Paint.circle(x, y, 1.7), UIColor(hex: candy[k % 5]))
                Paint.fill(g, Paint.circle(x - 0.5, y - 0.5, 0.5), UIColor.white.alpha(0.8))
            }
            for x in [18.0, 36.0] as [CGFloat] {
                vline(g, x, 60, x, 51, UIColor(hex: 0xFAFAFA), 1.6)
                for k in 0..<3 { vline(g, x - 0.8, 58 - CGFloat(k) * 3, x + 0.8, 57 - CGFloat(k) * 3, UIColor(hex: 0xE23A3A), 0.8) }
                Paint.fill(g, Paint.circle(x, 50, 2.2), UIColor(hex: 0xE23A3A))
                Paint.stroke(g, Paint.circle(x, 50, 1.1), UIColor(hex: 0xFAFAFA), 0.6)
            }
        case "lightfir":
            gift(g, 12, 72, 8, 6.5, UIColor(hex: 0xE23A3A), UIColor(hex: 0xF2C84A))
            gift(g, 21, 73, 7, 5, UIColor(hex: 0x5AB8F2), UIColor(hex: 0xFAFAFA))
            gift(g, 32, 72.5, 9, 7, UIColor(hex: 0x3E9A5A), UIColor(hex: 0xE23A3A))
        case "cookieoven":
            // Vassoi di biscotti a raffreddare
            for x in [27.5, 61.0] as [CGFloat] {
                Paint.fill(g, vr(x - 4.5, 61, 9, 1.4), UIColor(hex: 0x8A9AAA))
                vline(g, x - 3.4, 62.4, x - 3.4, 66, UIColor(hex: 0x6A4A36), 0.8)
                vline(g, x + 3.4, 62.4, x + 3.4, 66, UIColor(hex: 0x6A4A36), 0.8)
                for k in 0..<3 {
                    Paint.fill(g, Paint.circle(x - 2.8 + CGFloat(k) * 2.8, 59.8, 1.3), UIColor(hex: 0xC8843A))
                    Paint.fill(g, Paint.circle(x - 3.1 + CGFloat(k) * 2.8, 59.5, 0.4), UIColor(hex: 0x6A3E22))
                }
            }
        default: break
        }
    }
}
