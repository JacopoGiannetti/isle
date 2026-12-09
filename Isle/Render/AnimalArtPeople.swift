import UIKit

/// Le persone: abitanti del Villaggio ed elfi. Stessi pezzi degli animali (corpo, testa, occhio, gambe),
/// ma disegnati a mano: un torso col vestito e una faccia col cappello del mestiere.
extension AnimalArt {
    private static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath {
        CGPath(rect: CGRect(x: x, y: y, width: w, height: h), transform: nil)
    }

    private static func poly(_ pts: [(CGFloat, CGFloat)]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) })
        p.closeSubpath()
        return p
    }

    /// Il torso: `body` è il vestito, `belly` il grembiule, `accent` bottoni e fibbia, `dark` la cintura.
    static func personBody(_ l: Look, _ p: Person, w: CGFloat, h: CGFloat, cx: CGFloat, cy: CGFloat) -> ArtImage {
        Paint.image(w, h, base: h - cy) { g in
            let suit = c(l.body), bw = l.bodyW, bh = l.bodyH
            let torso = CGPath(roundedRect: CGRect(x: cx - bw / 2, y: cy - bh / 2, width: bw, height: bh),
                               cornerWidth: bw * 0.32, cornerHeight: bw * 0.32, transform: nil)
            Paint.fill(g, torso, suit)
            Paint.clipped(g, torso) {
                Paint.fill(g, rect(cx - bw / 2, cy - bh / 2, bw * 0.3, bh), suit.shade(0.28))
                if p.stripes { for k in 0..<4 { Paint.fill(g, rect(cx - bw, cy - bh / 2 + 1 + CGFloat(k) * bh / 4, bw * 2, bh / 8), c(l.belly)) } }
                if p.apron {
                    Paint.fill(g, rect(cx - bw * 0.05, cy - bh * 0.22, bw, bh), c(l.belly))
                    Paint.fill(g, rect(cx - bw, cy - bh * 0.22, bw * 2, 0.8), c(l.belly).shade(0.25))
                } else {
                    Paint.fill(g, rect(cx - bw, cy + bh * 0.12, bw * 2, bh * 0.14), c(l.dark))
                    Paint.fill(g, rect(cx + bw * 0.12, cy + bh * 0.1, bh * 0.18, bh * 0.18), c(l.accent))
                    Paint.fill(g, Paint.circle(cx + bw * 0.2, cy - bh * 0.18, 0.6), c(l.accent))
                }
            }
            // Il braccio davanti, con la mano
            let arm = CGMutablePath()
            arm.move(to: CGPoint(x: cx + bw * 0.02, y: cy - bh * 0.28))
            arm.addQuadCurve(to: CGPoint(x: cx + bw * 0.3, y: cy + bh * 0.16), control: CGPoint(x: cx + bw * 0.05, y: cy + bh * 0.1))
            Paint.stroke(g, arm, suit.shade(0.3), bw * 0.3)
            Paint.stroke(g, arm, suit.shade(0.1), bw * 0.2)
            Paint.fill(g, Paint.circle(cx + bw * 0.32, cy + bh * 0.2, bw * 0.13), c(p.skin))
        }
    }

    /// La faccia, di tre quarti verso destra: l'occhio è un pezzo a parte, come per gli animali.
    static func personHead(_ l: Look, _ p: Person, sleeping: Bool) -> ArtImage {
        let r = l.headR
        let w = r * 2 + 26, h = r * 2 + 30
        let cx = w / 2, cy = h - r - 8
        return Paint.image(w, h, base: h - cy) { g in
            let skin = c(p.skin), hair = c(p.hair), hat = c(l.accent)
            // I capelli dietro
            if p.hat != .hood { Paint.fill(g, Paint.circle(cx - r * 0.18, cy - r * 0.1, r * 1.02), hair) }
            if p.hat == .kerchief || p.longHair { Paint.fill(g, Paint.ellipse(cx - r * 0.6, cy + r * 0.5, r * 0.5, r * 0.9), hair) }
            // L'orecchio: a punta per gli elfi
            if p.pointed {
                Paint.fill(g, poly([(cx - r * 0.5, cy - r * 0.25), (cx - r * 1.55, cy - r * 0.75), (cx - r * 0.55, cy + r * 0.35)]), skin.shade(0.12))
            }
            let face = Paint.circle(cx, cy, r)
            Paint.fill(g, face, skin)
            Paint.clipped(g, face) {
                Paint.fill(g, Paint.circle(cx - r * 1.1, cy + r * 0.2, r), skin.shade(0.14))
                if let icing = p.icing {
                    // L'omino di pan di zenzero: un sorriso e un ricciolo di glassa
                    let smile = CGMutablePath()
                    smile.move(to: CGPoint(x: cx + r * 0.05, y: cy + r * 0.45))
                    smile.addQuadCurve(to: CGPoint(x: cx + r * 0.75, y: cy + r * 0.35), control: CGPoint(x: cx + r * 0.45, y: cy + r * 0.8))
                    Paint.stroke(g, smile, c(icing), 0.9)
                    Paint.stroke(g, Paint.circle(cx, cy, r * 0.92), c(icing).alpha(0.9), 0.7)
                }
            }
            if !p.pointed { Paint.fill(g, Paint.circle(cx - r * 0.55, cy + r * 0.12, r * 0.24), skin.shade(0.14)) }
            Paint.fill(g, Paint.circle(cx + r * 0.55, cy + r * 0.42, r * 0.22), UIColor(hex: 0xF29A9A, alpha: 0.75))
            Paint.fill(g, Paint.circle(cx + r * 0.98, cy + r * 0.16, r * 0.17), skin.shade(0.1))
            if let beard = p.beard {
                let b = CGMutablePath()
                b.move(to: CGPoint(x: cx - r * 0.75, y: cy + r * 0.25))
                b.addQuadCurve(to: CGPoint(x: cx + r * 0.95, y: cy + r * 0.45), control: CGPoint(x: cx + r * 0.1, y: cy + r * 0.55))
                b.addQuadCurve(to: CGPoint(x: cx + r * 0.2, y: cy + r * (p.hat == .santa ? 1.9 : 1.45)), control: CGPoint(x: cx + r * 1.0, y: cy + r * 1.3))
                b.addQuadCurve(to: CGPoint(x: cx - r * 0.75, y: cy + r * 0.25), control: CGPoint(x: cx - r * 0.7, y: cy + r * 1.25))
                Paint.fill(g, b, c(beard))
                Paint.fill(g, Paint.ellipse(cx + r * 0.55, cy + r * 0.5, r * 0.42, r * 0.16), c(beard).light(0.2))
            }
            if sleeping {
                let e = CGMutablePath()
                e.move(to: CGPoint(x: cx + r * 0.1, y: cy - r * 0.02))
                e.addQuadCurve(to: CGPoint(x: cx + r * 0.6, y: cy - r * 0.02), control: CGPoint(x: cx + r * 0.35, y: cy + r * 0.22))
                Paint.stroke(g, e, UIColor(hex: 0x2A2020), 1)
            }
            personHat(g, p.hat, cx: cx, cy: cy, r: r, hat, band: c(l.belly), hair: hair)
        }
    }

    private static func personHat(_ g: CGContext, _ kind: Person.Hat, cx: CGFloat, cy: CGFloat, r: CGFloat, _ col: UIColor, band: UIColor, hair: UIColor) {
        let top = cy - r
        switch kind {
        case .none:
            // Solo i capelli: un ciuffo sulla fronte
            let fringe = CGMutablePath()
            fringe.move(to: CGPoint(x: cx - r * 1.0, y: cy - r * 0.1))
            fringe.addQuadCurve(to: CGPoint(x: cx + r * 0.75, y: cy - r * 0.62), control: CGPoint(x: cx - r * 0.5, y: cy - r * 1.6))
            fringe.addQuadCurve(to: CGPoint(x: cx - r * 1.0, y: cy - r * 0.1), control: CGPoint(x: cx - r * 0.1, y: cy - r * 0.55))
            Paint.fill(g, fringe, hair)
        case .elf, .santa:
            // Cono che ricade all'indietro, col bordo di pelo e il pompon
            let cone = CGMutablePath()
            cone.move(to: CGPoint(x: cx - r * 1.02, y: cy - r * 0.42))
            cone.addQuadCurve(to: CGPoint(x: cx - r * 1.5, y: top - r * 0.95), control: CGPoint(x: cx - r * 0.75, y: top - r * 1.3))
            cone.addQuadCurve(to: CGPoint(x: cx + r * 0.98, y: cy - r * 0.48), control: CGPoint(x: cx + r * 0.25, y: top - r * 1.0))
            cone.closeSubpath()
            Paint.fill(g, cone, col)
            Paint.clipped(g, cone) { Paint.fill(g, rect(cx - r * 2, top - r * 2, r * 1.5, r * 4), col.shade(0.22)) }
            let brim = CGPath(roundedRect: CGRect(x: cx - r * 1.12, y: cy - r * 0.72, width: r * 2.24, height: r * 0.5),
                              cornerWidth: r * 0.25, cornerHeight: r * 0.25, transform: nil)
            Paint.fill(g, brim, kind == .santa ? UIColor(hex: 0xFAFAFA) : band)
            Paint.fill(g, Paint.circle(cx - r * 1.5, top - r * 0.9, r * 0.3), kind == .santa ? UIColor(hex: 0xFAFAFA) : UIColor(hex: 0xF2C84A))
        case .straw:
            let straw = UIColor(hex: 0xE8C878)
            Paint.fill(g, Paint.ellipse(cx, cy - r * 0.55, r * 1.55, r * 0.32), straw.shade(0.2))
            Paint.fill(g, Paint.ellipse(cx, cy - r * 0.6, r * 1.5, r * 0.28), straw)
            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: cx - r * 0.85, y: cy - r * 0.6))
            dome.addQuadCurve(to: CGPoint(x: cx + r * 0.85, y: cy - r * 0.6), control: CGPoint(x: cx, y: top - r * 1.0))
            Paint.fill(g, dome, straw)
            Paint.fill(g, rect(cx - r * 0.8, cy - r * 0.82, r * 1.6, r * 0.2), col)
        case .toque:
            let white = UIColor(hex: 0xFAFAF6)
            Paint.fill(g, rect(cx - r * 0.78, cy - r * 1.1, r * 1.56, r * 0.6), white.shade(0.08))
            for (dx, dy, s) in [(-0.5, -1.45, 0.6), (0.1, -1.62, 0.7), (0.6, -1.4, 0.55)] as [(CGFloat, CGFloat, CGFloat)] {
                Paint.fill(g, Paint.circle(cx + r * dx, cy + r * dy, r * s), white)
            }
        case .cap:
            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: cx - r * 1.05, y: cy - r * 0.45))
            dome.addQuadCurve(to: CGPoint(x: cx + r * 0.95, y: cy - r * 0.55), control: CGPoint(x: cx - r * 0.1, y: top - r * 0.85))
            dome.closeSubpath()
            Paint.fill(g, dome, col)
            Paint.fill(g, CGPath(roundedRect: CGRect(x: cx + r * 0.3, y: cy - r * 0.68, width: r * 1.15, height: r * 0.26),
                                 cornerWidth: r * 0.13, cornerHeight: r * 0.13, transform: nil), col.shade(0.3))
        case .kerchief, .hood:
            let scarf = CGMutablePath()
            scarf.move(to: CGPoint(x: cx - r * 1.08, y: cy + r * 0.3))
            scarf.addQuadCurve(to: CGPoint(x: cx + r * 0.72, y: cy - r * 0.72), control: CGPoint(x: cx - r * 1.0, y: top - r * 0.55))
            scarf.addQuadCurve(to: CGPoint(x: cx - r * 0.45, y: cy - r * 0.05), control: CGPoint(x: cx + r * 0.1, y: cy - r * 0.45))
            scarf.addQuadCurve(to: CGPoint(x: cx - r * 1.08, y: cy + r * 0.3), control: CGPoint(x: cx - r * 0.6, y: cy + r * 0.4))
            Paint.fill(g, scarf, col)
            Paint.fill(g, Paint.circle(cx - r * 1.05, cy + r * 0.45, r * 0.24), col.shade(0.2))
        case .shako:
            // Il cappello alto dello schiaccianoci
            Paint.fill(g, rect(cx - r * 0.8, top - r * 1.25, r * 1.6, r * 1.7), col)
            Paint.fill(g, rect(cx - r * 0.8, top - r * 1.25, r * 0.5, r * 1.7), col.shade(0.25))
            Paint.fill(g, rect(cx - r * 0.86, cy - r * 0.78, r * 1.72, r * 0.26), UIColor(hex: 0xF2C84A))
            Paint.fill(g, Paint.circle(cx + r * 0.1, top - r * 0.5, r * 0.26), UIColor(hex: 0xF2C84A))
            Paint.fill(g, Paint.ellipse(cx, top - r * 1.25, r * 0.8, r * 0.16), col.light(0.2))
        }
    }

    /// Pantaloni e scarpe.
    static func personLeg(_ l: Look, _ p: Person, far: Bool) -> ArtImage {
        let w = max(3.2, l.bodyW * 0.3), len = l.legLen + 3
        return Paint.image(w + 3, len + 2, base: len + 1) { g in
            let col = c(p.pants ?? l.dark)
            Paint.fill(g, CGPath(roundedRect: CGRect(x: 1, y: 1, width: w, height: len), cornerWidth: w / 2, cornerHeight: w / 2, transform: nil),
                       far ? col.shade(0.35) : col.shade(0.08))
            Paint.fill(g, CGPath(roundedRect: CGRect(x: 1, y: len - 1.4, width: w + 1.6, height: 2.4), cornerWidth: 1.2, cornerHeight: 1.2, transform: nil),
                       UIColor(hex: 0x4A3424).shade(far ? 0.3 : 0))
        }
    }
}
