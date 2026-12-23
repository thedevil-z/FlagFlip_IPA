import UIKit

/// 卡片出图：竖 1080×1920 / 方 1080×1080。
/// 变体按 flag.id 哈希锁定，无用户自选；兑现/翻车各 12 套偏可爱配色。
enum CardRenderer {
    struct CardVariant {
        let emoji: String
        let grad1: UIColor
        let grad2: UIColor
        let bigLine: String
        let badge: String
    }

    /// 兑现 12 套（马卡龙 / 软糖感）
    private static let keptVariants: [CardVariant] = [
        .init(emoji: "🥳", grad1: UIColor(hex: 0xFF8FB8), grad2: UIColor(hex: 0xF472B6), bigLine: "Done cute", badge: "Bloom"),
        .init(emoji: "😆", grad1: UIColor(hex: 0xFBCFE8), grad2: UIColor(hex: 0xEC4899), bigLine: "Sweet win", badge: "Cupcake"),
        .init(emoji: "🤩", grad1: UIColor(hex: 0xA5B4FC), grad2: UIColor(hex: 0x6366F1), bigLine: "Rainbow kept", badge: "Rainbow"),
        .init(emoji: "😊", grad1: UIColor(hex: 0xFDE68A), grad2: UIColor(hex: 0xF59E0B), bigLine: "Hop done", badge: "Bunny"),
        .init(emoji: "😺", grad1: UIColor(hex: 0xC4B5FD), grad2: UIColor(hex: 0x8B5CF6), bigLine: "Sparkle", badge: "Spark"),
        .init(emoji: "🥰", grad1: UIColor(hex: 0xFDA4AF), grad2: UIColor(hex: 0xFB7185), bigLine: "Treat kept", badge: "Dango"),
        .init(emoji: "😎", grad1: UIColor(hex: 0x86EFAC), grad2: UIColor(hex: 0x16A34A), bigLine: "Lucky kept", badge: "Clover"),
        .init(emoji: "🤗", grad1: UIColor(hex: 0x7DD3FC), grad2: UIColor(hex: 0x0284C7), bigLine: "Bubble ok", badge: "Bubble"),
        .init(emoji: "😁", grad1: UIColor(hex: 0xFB7185), grad2: UIColor(hex: 0xE11D48), bigLine: "Berry done", badge: "Berry"),
        .init(emoji: "😌", grad1: UIColor(hex: 0xFCD34D), grad2: UIColor(hex: 0xD97706), bigLine: "Soft win", badge: "Teddy"),
        .init(emoji: "😚", grad1: UIColor(hex: 0xF9A8D4), grad2: UIColor(hex: 0xDB2777), bigLine: "Ribbon kept", badge: "Ribbon"),
        .init(emoji: "😸", grad1: UIColor(hex: 0xBAE6FD), grad2: UIColor(hex: 0x38BDF8), bigLine: "Cloud kept", badge: "Cloud")
    ]

    /// 翻车 12 套（软萌自嘲，不吓人）
    private static let flippedVariants: [CardVariant] = [
        .init(emoji: "😭", grad1: UIColor(hex: 0xFDBA74), grad2: UIColor(hex: 0xEA580C), bigLine: "Melted", badge: "Melt"),
        .init(emoji: "🫠", grad1: UIColor(hex: 0xFDA4AF), grad2: UIColor(hex: 0xE11D48), bigLine: "Meowps", badge: "Kitty"),
        .init(emoji: "🤡", grad1: UIColor(hex: 0xC4B5FD), grad2: UIColor(hex: 0x7C3AED), bigLine: "Snooze", badge: "Nap"),
        .init(emoji: "😵", grad1: UIColor(hex: 0xFDE047), grad2: UIColor(hex: 0xCA8A04), bigLine: "Honk", badge: "Clown"),
        .init(emoji: "🤦", grad1: UIColor(hex: 0x93C5FD), grad2: UIColor(hex: 0x2563EB), bigLine: "Rain day", badge: "Rain"),
        .init(emoji: "😿", grad1: UIColor(hex: 0xFCD34D), grad2: UIColor(hex: 0xB45309), bigLine: "Dumpling", badge: "Oops"),
        .init(emoji: "😬", grad1: UIColor(hex: 0xFDBA74), grad2: UIColor(hex: 0xC2410C), bigLine: "Fallen", badge: "Leaf"),
        .init(emoji: "🙃", grad1: UIColor(hex: 0xF9A8D4), grad2: UIColor(hex: 0xBE185D), bigLine: "Popped", badge: "Pop"),
        .init(emoji: "😳", grad1: UIColor(hex: 0x86EFAC), grad2: UIColor(hex: 0x15803D), bigLine: "Ribbit", badge: "Frog"),
        .init(emoji: "😔", grad1: UIColor(hex: 0xFBCFE8), grad2: UIColor(hex: 0xDB2777), bigLine: "Hole day", badge: "Donut"),
        .init(emoji: "🥴", grad1: UIColor(hex: 0xA5B4FC), grad2: UIColor(hex: 0x4338CA), bigLine: "Slip", badge: "Penguin"),
        .init(emoji: "😣", grad1: UIColor(hex: 0xDDD6FE), grad2: UIColor(hex: 0x6D28D9), bigLine: "Moon miss", badge: "Moon")
    ]

    static func variantCount(_ flag: Flag) -> Int {
        (flag.status == .completed ? keptVariants : flippedVariants).count
    }

    /// 按 flag.id 的 Kotlin 哈希锁定变体，和 Android 选中同一套。
    static func variantFor(_ flag: Flag, indexOverride: Int? = nil) -> CardVariant {
        let pool = flag.status == .completed ? keptVariants : flippedVariants
        let idx = indexOverride.map { mod(Int32($0), pool.count) } ?? mod(kotlinHash(flag.id), pool.count)
        return pool[idx]
    }

    /// 6 种版式。用完整哈希，短 id 也能落到不同版式，并与 Android 一致。
    static func cardLayout(_ id: String) -> Int {
        mod(kotlinHash(id), 6)
    }

    static func faceEmoji(_ id: String, kept: Bool) -> String {
        let pool = kept ? keptFaces : flippedFaces
        return pool[mod(kotlinHash(id), pool.count)]
    }

    private static let keptFaces = ["🥳", "😆", "🤩", "😊", "😺", "🥰", "😎", "🤗", "😁", "😌", "😚", "😸"]
    private static let flippedFaces = ["😭", "🫠", "🤡", "😵", "🤦", "😿", "😬", "🙃", "😳", "😔", "🥴", "😣"]

    /// 竖版 + 方版 PNG 写入临时目录。
    static func renderPngFiles(_ flag: Flag) -> (URL, URL) {
        let slot = mod(kotlinHash(flag.id), variantCount(flag))
        let dir = FileManager.default.temporaryDirectory
        let portrait = dir.appendingPathComponent("flagflip_\(flag.id)_v\(slot)_p.png")
        let square = dir.appendingPathComponent("flagflip_\(flag.id)_v\(slot)_s.png")
        let v = variantFor(flag)
        draw(flag, to: portrait, width: 1080, height: 1920, square: false, variant: v)
        draw(flag, to: square, width: 1080, height: 1080, square: true, variant: v)
        return (portrait, square)
    }

    static func previewImage(_ flag: Flag, square: Bool = false) -> UIImage {
        let v = variantFor(flag)
        let w = 1080
        let h = square ? 1080 : 1920
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: w, height: h), format: format)
        return renderer.image { ctx in
            paint(ctx.cgContext, flag: flag, w: w, h: h, square: square, variant: v)
        }
    }

    private static func draw(_ flag: Flag, to url: URL, width: Int, height: Int, square: Bool, variant: CardVariant) {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format)
        let img = renderer.image { ctx in
            paint(ctx.cgContext, flag: flag, w: width, h: height, square: square, variant: variant)
        }
        try? img.pngData()?.write(to: url, options: .atomic)
    }

    private static func paint(_ c: CGContext, flag: Flag, w: Int, h: Int, square: Bool, variant: CardVariant) {
        let u = CGFloat(w) / 1080
        let pad: CGFloat = 64 * u
        let colors = [variant.grad1.cgColor, variant.grad2.cgColor] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
            c.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: h), options: [])
        }
        drawFrame(c, w: CGFloat(w), h: CGFloat(h), u: u)

        // 左上柔光
        c.setFillColor(UIColor.white.withAlphaComponent(0.16).cgColor)
        c.fillEllipse(in: CGRect(x: -CGFloat(w) * 0.2, y: -CGFloat(h) * 0.05, width: CGFloat(w) * 0.9, height: CGFloat(h) * 0.45))

        let quote = CardCopyText.copyLine(flag)
        let cat = L10n.t(flag.category.l10nKey)
        let due = DayHelper.date(fromEpochDay: flag.dueEpochDay)
        let dc = Calendar.current.dateComponents([.month, .day], from: due)
        let dueLine = L10n.tf("date_md", dc.month ?? 0, dc.day ?? 0) + " · " + cat
        let kept = flag.status == .completed
        let failReason = kept ? nil : flag.failReason
        let body = flag.reason.flatMap { $0.isEmpty ? nil : $0 } ?? quote
        let big = L10n.t(kept ? "card_big_kept" : "card_big_flipped")
        let badgeText = L10n.t(kept ? "card_badge_kept" : "card_badge_flipped")

        drawText(c, "FlagFlip", x: pad, y: pad + 10 * u, size: 48 * u, bold: true, color: .white, align: .left)

        let badge = badgeText as NSString
        let badgeFont = UIFont.boldSystemFont(ofSize: 28 * u)
        let badgeW = badge.size(withAttributes: [.font: badgeFont]).width + 48 * u
        let badgeRect = CGRect(x: CGFloat(w) - pad - badgeW, y: pad, width: badgeW, height: 56 * u)
        c.setFillColor(UIColor.white.withAlphaComponent(0.22).cgColor)
        let badgePath = UIBezierPath(roundedRect: badgeRect, cornerRadius: 28 * u)
        c.addPath(badgePath.cgPath)
        c.fillPath()
        drawText(c, badgeText, x: CGFloat(w) - pad - 24 * u, y: pad + 12 * u, size: 28 * u, bold: true, color: .white, align: .right)

        let cx = CGFloat(w) / 2
        let layout = cardLayout(flag.id)
        let markR = (square ? 92 : 128) * u
        if layout == 2 {
            c.setFillColor(UIColor.white.withAlphaComponent(0.14).cgColor)
            c.fill(CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h) * 0.34))
        }
        if layout == 4 {
            drawText(c, variant.emoji, x: cx, y: CGFloat(h) * 0.34, size: (square ? 220 : 320) * u, bold: false, color: UIColor.white.withAlphaComponent(0.22), align: .center)
        }
        drawFaceMark(c, cx: cx, cy: CGFloat(h) * (square ? 0.20 : 0.18), r: markR, emoji: variant.emoji, layout: layout)

        let bigSize = (big.count > 6 ? (square ? 46 : 58) : (square ? 68 : 88)) * u
        drawText(c, big, x: cx, y: CGFloat(h) * (square ? 0.42 : 0.40), size: bigSize, bold: true, color: .white, align: .center)
        let titleSize = (square ? 34 : 40) * u
        drawText(c, fitLine(flag.title, size: titleSize, maxWidth: CGFloat(w) - pad * 2), x: cx, y: CGFloat(h) * (square ? 0.52 : 0.50), size: titleSize, bold: false, color: .white, align: .center)
        drawText(c, dueLine, x: cx, y: CGFloat(h) * (square ? 0.58 : 0.56), size: (square ? 26 : 30) * u, bold: false, color: UIColor.white.withAlphaComponent(0.85), align: .center)

        var yQuote = CGFloat(h) * (square ? 0.68 : 0.64)
        if let fr = failReason, !fr.isEmpty {
            drawText(c, L10n.t("card_fail_reason_label") + "：" + fr, x: cx, y: yQuote, size: (square ? 28 : 34) * u, bold: false, color: UIColor.white.withAlphaComponent(0.9), align: .center)
            yQuote = CGFloat(h) * (square ? 0.78 : 0.72)
        }
        drawText(c, "「\(body)」", x: cx, y: yQuote, size: (square ? 30 : 38) * u, bold: false, color: .white, align: .center)
        drawText(c, L10n.t("card_watermark"), x: cx, y: CGFloat(h) - (square ? 70 : 120) * u, size: (square ? 22 : 28) * u, bold: false, color: UIColor.white.withAlphaComponent(0.55), align: .center)
        drawText(c, "flagflip.app", x: cx, y: CGFloat(h) - (square ? 40 : 80) * u, size: (square ? 18 : 24) * u, bold: false, color: UIColor.white.withAlphaComponent(0.35), align: .center)
    }

    /// 与 Kotlin String.hashCode 一致，卡片配色和版式两端相同。
    private static func kotlinHash(_ s: String) -> Int32 {
        var h: Int32 = 0
        for unit in s.utf16 {
            h = h &* 31 &+ Int32(unit)
        }
        return h
    }

    private static func mod(_ value: Int32, _ n: Int) -> Int {
        let m = value % Int32(n)
        return Int(m < 0 ? m + Int32(n) : m)
    }

    /// 表情章：圆章、贴纸、双环、放射。大水印由调用方另画。
    private static func drawFaceMark(_ c: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, emoji: String, layout: Int) {
        c.setFillColor(UIColor.white.withAlphaComponent(layout == 1 ? 0.92 : 0.18).cgColor)
        c.setStrokeColor(UIColor.white.cgColor)
        c.setLineWidth(r * 0.06)
        switch layout {
        case 1:
            let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
            c.addPath(UIBezierPath(roundedRect: rect, cornerRadius: r * 0.32).cgPath)
            c.fillPath()
        case 3:
            c.fillEllipse(in: CGRect(x: cx - r * 0.86, y: cy - r * 0.86, width: r * 1.72, height: r * 1.72))
            c.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            c.setLineWidth(r * 0.03)
            let inner = r * 0.72
            c.strokeEllipse(in: CGRect(x: cx - inner, y: cy - inner, width: inner * 2, height: inner * 2))
        case 5:
            let path = UIBezierPath()
            let spikes = 10
            for i in 0..<(spikes * 2) {
                let rad: CGFloat = i % 2 == 0 ? r : r * 0.68
                let a = CGFloat(i) * .pi / CGFloat(spikes) - .pi / 2
                let p = CGPoint(x: cx + cos(a) * rad, y: cy + sin(a) * rad)
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            path.close()
            c.addPath(path.cgPath)
            c.drawPath(using: .fillStroke)
        default:
            c.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            c.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        }
        drawText(c, emoji, x: cx, y: cy - r * 0.42, size: r * 1.05, bold: false, color: .black, align: .center)
    }

    /// 旧结果印保留，卡片已改走表情章。
    private static func drawOutcomeSeal(_ c: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, kept: Bool) {
        c.setFillColor(UIColor.white.withAlphaComponent(0.18).cgColor)
        c.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        c.setStrokeColor(UIColor.white.cgColor)
        c.setLineWidth(r * 0.07)
        c.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        c.setLineWidth(r * 0.035)
        let inner = r * 0.74
        c.strokeEllipse(in: CGRect(x: cx - inner, y: cy - inner, width: inner * 2, height: inner * 2))
        c.setLineWidth(r * 0.16)
        c.setLineCap(.round)
        c.setLineJoin(.round)
        if kept {
            c.move(to: CGPoint(x: cx - r * 0.38, y: cy + r * 0.02))
            c.addLine(to: CGPoint(x: cx - r * 0.08, y: cy + r * 0.32))
            c.addLine(to: CGPoint(x: cx + r * 0.42, y: cy - r * 0.30))
        } else {
            let d = r * 0.32
            c.move(to: CGPoint(x: cx - d, y: cy - d))
            c.addLine(to: CGPoint(x: cx + d, y: cy + d))
            c.move(to: CGPoint(x: cx + d, y: cy - d))
            c.addLine(to: CGPoint(x: cx - d, y: cy + d))
        }
        c.strokePath()
    }

    private static func proofMark(_ id: String) -> Int {
        abs(id.hashValue / 32) % 6
    }

    private static func drawFrame(_ c: CGContext, w: CGFloat, h: CGFloat, u: CGFloat) {
        c.setStrokeColor(UIColor.white.withAlphaComponent(0.45).cgColor)
        c.setLineWidth(3 * u)
        let inset = 36 * u
        let rect = CGRect(x: inset, y: inset, width: w - inset * 2, height: h - inset * 2)
        c.addPath(UIBezierPath(roundedRect: rect, cornerRadius: 28 * u).cgPath)
        c.strokePath()
        c.setStrokeColor(UIColor.white.withAlphaComponent(0.85).cgColor)
        c.setLineWidth(6 * u)
        let m = 52 * u
        let arm = 42 * u
        func corner(_ x: CGFloat, _ y: CGFloat, _ dx: CGFloat, _ dy: CGFloat) {
            c.move(to: CGPoint(x: x, y: y))
            c.addLine(to: CGPoint(x: x + dx * arm, y: y))
            c.move(to: CGPoint(x: x, y: y))
            c.addLine(to: CGPoint(x: x, y: y + dy * arm))
        }
        corner(m, m, 1, 1)
        corner(w - m, m, -1, 1)
        corner(m, h - m, 1, -1)
        corner(w - m, h - m, -1, -1)
        c.strokePath()
    }

    private static func drawProofMark(_ c: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, style: Int, emoji: String, emojiSize: CGFloat) {
        c.setStrokeColor(UIColor.white.cgColor)
        c.setFillColor(UIColor.white.withAlphaComponent(0.18).cgColor)
        c.setLineWidth(r * 0.08)
        let path = UIBezierPath()
        switch style {
        case 0:
            c.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            c.drawPath(using: .fillStroke)
            c.addEllipse(in: CGRect(x: cx - r * 0.72, y: cy - r * 0.72, width: r * 1.44, height: r * 1.44))
            c.strokePath()
        case 1:
            c.addEllipse(in: CGRect(x: cx - r * 0.78, y: cy - r * 0.78, width: r * 1.56, height: r * 1.56))
            c.drawPath(using: .fillStroke)
            for i in 0..<12 {
                let a = CGFloat(i) * .pi / 6
                c.move(to: CGPoint(x: cx + cos(a) * r * 0.72, y: cy + sin(a) * r * 0.72))
                c.addLine(to: CGPoint(x: cx + cos(a) * r, y: cy + sin(a) * r))
            }
            c.strokePath()
        case 3:
            for i in 0..<16 {
                let rad: CGFloat = i % 2 == 0 ? r : r * 0.48
                let a = CGFloat(i) * .pi / 8 - .pi / 2
                let p = CGPoint(x: cx + cos(a) * rad, y: cy + sin(a) * rad)
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            path.close()
            c.addPath(path.cgPath)
            c.drawPath(using: .fillStroke)
        case 4:
            path.move(to: CGPoint(x: cx, y: cy - r))
            path.addLine(to: CGPoint(x: cx + r * 0.72, y: cy))
            path.addLine(to: CGPoint(x: cx, y: cy + r))
            path.addLine(to: CGPoint(x: cx - r * 0.72, y: cy))
            path.close()
            c.addPath(path.cgPath)
            c.drawPath(using: .fillStroke)
        case 5:
            path.move(to: CGPoint(x: cx - r * 0.95, y: cy - r * 0.42))
            path.addLine(to: CGPoint(x: cx + r * 0.95, y: cy - r * 0.42))
            path.addLine(to: CGPoint(x: cx + r * 0.95, y: cy + r * 0.38))
            path.addLine(to: CGPoint(x: cx + r * 0.55, y: cy + r * 0.85))
            path.addLine(to: CGPoint(x: cx, y: cy + r * 0.38))
            path.addLine(to: CGPoint(x: cx - r * 0.55, y: cy + r * 0.85))
            path.addLine(to: CGPoint(x: cx - r * 0.95, y: cy + r * 0.38))
            path.close()
            c.addPath(path.cgPath)
            c.drawPath(using: .fillStroke)
        default:
            path.move(to: CGPoint(x: cx, y: cy - r))
            path.addLine(to: CGPoint(x: cx + r * 0.86, y: cy - r * 0.55))
            path.addLine(to: CGPoint(x: cx + r * 0.7, y: cy + r * 0.25))
            path.addQuadCurve(to: CGPoint(x: cx - r * 0.7, y: cy + r * 0.25), controlPoint: CGPoint(x: cx, y: cy + r * 1.15))
            path.addLine(to: CGPoint(x: cx - r * 0.86, y: cy - r * 0.55))
            path.close()
            c.addPath(path.cgPath)
            c.drawPath(using: .fillStroke)
        }
        drawText(c, emoji, x: cx, y: cy - emojiSize * 0.35, size: emojiSize, bold: false, color: .white, align: .center)
    }

    /// 系统判定换成对应语言；其余口语句按挑战 id 锁定。
    private static func challengeQuote(_ ch: Challenge) -> String {
        if ch.failReason == "提前结束" { return L10n.t("challenge_big_early") }
        if ch.failReason == "打卡率未达 80%" { return L10n.t("challenge_big_short") }
        return ChallengeCopyText.displayLine(ch)
    }

    /// 按绘制宽度截断，避免标题被固定字数切坏。
    private static func fitLine(_ text: String, size: CGFloat, maxWidth: CGFloat) -> String {
        let font = UIFont.systemFont(ofSize: size)
        let attrs: [NSAttributedString.Key: Any] = [.font: font]
        if (text as NSString).size(withAttributes: attrs).width <= maxWidth { return text }
        let chars = Array(text)
        var end = chars.count
        while end > 0 {
            let candidate = String(chars.prefix(end)) + "…"
            if (candidate as NSString).size(withAttributes: attrs).width <= maxWidth { return candidate }
            end -= 1
        }
        return "…"
    }

    private static func drawText(_ c: CGContext, _ text: String, x: CGFloat, y: CGFloat, size: CGFloat, bold: Bool, color: UIColor, align: NSTextAlignment) {
        let para = NSMutableParagraphStyle()
        para.alignment = align
        let attrs: [NSAttributedString.Key: Any] = [
            .font: bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size),
            .foregroundColor: color,
            .paragraphStyle: para
        ]
        let ns = text as NSString
        let tw = ns.size(withAttributes: attrs).width
        let drawX: CGFloat
        switch align {
        case .center: drawX = x - tw / 2
        case .right: drawX = x - tw
        default: drawX = x
        }
        ns.draw(at: CGPoint(x: drawX, y: y), withAttributes: attrs)
    }

    /// 挑战结果图：竖版预览和导出共用，带固定对勾 / 叉。
    static func challengePreview(_ c: Challenge) -> UIImage {
        renderChallenge(c, width: 1080, height: 1920)
    }

    static func challengePngFiles(_ c: Challenge) -> (URL, URL) {
        let dir = FileManager.default.temporaryDirectory
        let portrait = dir.appendingPathComponent("flagflip_ch_\(c.id)_p.png")
        let square = dir.appendingPathComponent("flagflip_ch_\(c.id)_s.png")
        try? renderChallenge(c, width: 1080, height: 1920).pngData()?.write(to: portrait, options: .atomic)
        try? renderChallenge(c, width: 1080, height: 1080).pngData()?.write(to: square, options: .atomic)
        return (portrait, square)
    }

    private static func renderChallenge(_ c: Challenge, width: Int, height: Int) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format)
        return renderer.image { ctx in
            paintChallenge(ctx.cgContext, c, w: width, h: height)
        }
    }

    private static func paintChallenge(_ c: CGContext, _ ch: Challenge, w: Int, h: Int) {
        let kept = ch.status == .completed
        let top = kept ? UIColor(hex: 0x22C55E) : UIColor(hex: 0xEF4444)
        let bottom = kept ? UIColor(hex: 0x1F7A4D) : UIColor(hex: 0xB92E33)
        let colors = [top.cgColor, bottom.cgColor] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
            c.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: h), options: [])
        }
        let u = CGFloat(w) / 1080
        let pad = 64 * u
        drawText(c, L10n.t("wall_filter_challenge"), x: pad, y: pad, size: 48 * u, bold: true, color: .white, align: .left)
        let badge = L10n.t(kept ? "card_badge_kept" : "card_badge_flipped")
        drawText(c, badge, x: CGFloat(w) - pad, y: pad, size: 32 * u, bold: true, color: .white, align: .right)
        let cx = CGFloat(w) / 2
        let layout = cardLayout(ch.id)
        let face = faceEmoji(ch.id, kept: kept)
        if layout == 4 {
            drawText(c, face, x: cx, y: CGFloat(h) * 0.28, size: 240 * u, bold: false, color: UIColor.white.withAlphaComponent(0.22), align: .center)
        }
        drawFaceMark(c, cx: cx, cy: CGFloat(h) * 0.22, r: 120 * u, emoji: face, layout: layout)
        let bigKey = kept ? "challenge_big_pass" : (ch.failReason == "提前结束" ? "challenge_big_early" : "challenge_big_short")
        drawText(c, L10n.t(bigKey), x: cx, y: CGFloat(h) * 0.40, size: 72 * u, bold: true, color: .white, align: .center)
        let titleSize = 40 * u
        drawText(c, fitLine(ch.title, size: titleSize, maxWidth: CGFloat(w) - pad * 2), x: cx, y: CGFloat(h) * 0.48, size: titleSize, bold: false, color: .white, align: .center)
        let pct = ch.totalDays > 0 ? ch.doneCount * 100 / ch.totalDays : 0
        drawText(c, L10n.tf("challenge_stats_line", ch.doneCount, ch.totalDays, pct, ch.longestStreak()), x: cx, y: CGFloat(h) * 0.54, size: 30 * u, bold: false, color: UIColor.white.withAlphaComponent(0.85), align: .center)
        let quote = challengeQuote(ch)
        drawText(c, "「\(quote)」", x: cx, y: CGFloat(h) * 0.62, size: 34 * u, bold: true, color: .white, align: .center)
        drawText(c, L10n.t("card_watermark"), x: cx, y: CGFloat(h) - 120 * u, size: 26 * u, bold: false, color: UIColor.white.withAlphaComponent(0.55), align: .center)
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}
