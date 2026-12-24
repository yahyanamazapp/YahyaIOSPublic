//
//  StoryShare.swift
//  Jarvis
//
//  Картинка для сторис Инстаграма: сверху «Адам» с описанием, снизу дуа или хадис с транскрипцией.
//

import UIKit

@MainActor
enum StoryShare {

    struct Content {
        let label: String
        let subLabel: String?
        let arabic: String?
        let transcription: String?
        let body: String?
        let source: String
    }

    private static let storySize = CGSize(width: 1080, height: 1920)
    private static let contentLeft: CGFloat = 102
    private static let contentWidth: CGFloat = 876
    private static let contentTop: CGFloat = 702
    private static let contentHeight: CGFloat = 896

    private static let gold = UIColor(red: 233 / 255, green: 195 / 255, blue: 117 / 255, alpha: 1)
    private static let panelColor = UIColor(red: 13 / 255, green: 37 / 255, blue: 27 / 255, alpha: 1)
    private static let textColor = UIColor(red: 244 / 255, green: 241 / 255, blue: 234 / 255, alpha: 1)
    private static let softColor = UIColor(red: 228 / 255, green: 224 / 255, blue: 214 / 255, alpha: 1)
    private static let mutedColor = UIColor(red: 155 / 255, green: 158 / 255, blue: 150 / 255, alpha: 1)

    static func content(for dua: Dua) -> Content {
        Content(
            label: "ДУА",
            subLabel: nil,
            arabic: dua.arabic,
            transcription: dua.transcription,
            body: dua.translation,
            source: dua.source
        )
    }

    static func content(forHadith hadith: String, extra: HadithExtra?) -> Content {
        Content(
            label: "ХАДИС",
            subLabel: extra?.note.uppercased(),
            arabic: extra?.arabic,
            transcription: extra?.transcription,
            body: hadith,
            source: "Сахих аль-Бухари"
        )
    }

    // MARK: - Image

    static func makeImage(_ content: Content) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: storySize, format: format)
        return renderer.image { context in
            let cg = context.cgContext
            drawBackground(cg)
            drawHeader()
            let available = contentHeight
            var scale: CGFloat = 1
            while scale > 0.42 && measureContent(content, scale: scale) > available {
                scale -= 0.04
            }
            drawContent(content, scale: scale)
            drawFooter()
        }
    }

    private static func drawBackground(_ cg: CGContext) {
        let colors = [
            UIColor(red: 24 / 255, green: 74 / 255, blue: 54 / 255, alpha: 1).cgColor,
            UIColor(red: 5 / 255, green: 21 / 255, blue: 16 / 255, alpha: 1).cgColor,
        ] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
            cg.saveGState()
            cg.clip(to: CGRect(origin: .zero, size: storySize))
            cg.drawRadialGradient(
                gradient,
                startCenter: CGPoint(x: 540, y: 300),
                startRadius: 0,
                endCenter: CGPoint(x: 540, y: 300),
                endRadius: 1250,
                options: [.drawsAfterEndLocation]
            )
            cg.restoreGState()
        }

        let border = UIBezierPath(
            roundedRect: CGRect(x: 44, y: 44, width: storySize.width - 88, height: storySize.height - 88),
            cornerRadius: 64
        )
        border.lineWidth = 4
        gold.withAlphaComponent(0.28).setStroke()
        border.stroke()

        let panelRect = CGRect(x: 48, y: 650, width: storySize.width - 96, height: 1000)
        let panel = UIBezierPath(roundedRect: panelRect, cornerRadius: 48)
        panelColor.setFill()
        panel.fill()
        panel.lineWidth = 3
        gold.withAlphaComponent(0.28).setStroke()
        panel.stroke()
    }

    private static func motifImage() -> UIImage {
        let size = CGSize(width: 300, height: 220)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            let cg = context.cgContext
            let cx: CGFloat = 130
            let cy: CGFloat = 110
            let r: CGFloat = 70
            cg.setFillColor(gold.cgColor)
            cg.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            cg.setBlendMode(.clear)
            let ir = r * 0.8
            cg.fillEllipse(
                in: CGRect(
                    x: cx + r * 0.5 - ir,
                    y: cy - r * 0.36 - ir,
                    width: ir * 2,
                    height: ir * 2
                )
            )
            cg.setBlendMode(.normal)

            let sx = cx + r * 1.48
            let sy = cy - r * 0.8
            let outerR = r * 0.36
            let innerR = outerR * 0.42
            let star = UIBezierPath()
            for i in 0..<16 {
                let rad = i % 2 == 0 ? outerR : innerR
                let angle = (-90.0 + Double(i) * 22.5) * .pi / 180.0
                let point = CGPoint(
                    x: sx + CGFloat(cos(angle)) * rad,
                    y: sy + CGFloat(sin(angle)) * rad
                )
                if i == 0 {
                    star.move(to: point)
                } else {
                    star.addLine(to: point)
                }
            }
            star.close()
            gold.setStroke()
            star.lineWidth = 4
            star.stroke()
        }
    }

    private static func drawHeader() {
        motifImage().draw(in: CGRect(x: 370, y: 152, width: 300, height: 220))

        let titleBase = UIFont.systemFont(ofSize: 104, weight: .bold)
        let titleDescriptor = titleBase.fontDescriptor.withDesign(.serif) ?? titleBase.fontDescriptor
        let titleFont = UIFont(descriptor: titleDescriptor, size: 104)
        drawCentered("АДАМ", y: 376, font: titleFont, color: gold, kern: 16, height: 130)

        drawCentered(
            "МУСУЛЬМАНСКИЙ ПОМОЩНИК",
            y: 504,
            font: .systemFont(ofSize: 30, weight: .semibold),
            color: UIColor(red: 214 / 255, green: 210 / 255, blue: 200 / 255, alpha: 1),
            kern: 3,
            height: 44
        )
        drawCentered(
            "намаз · хадисы · дуа · тасбих",
            y: 558,
            font: .systemFont(ofSize: 26, weight: .regular),
            color: gold,
            kern: 1.5,
            height: 40
        )
    }

    private static func drawFooter() {
        drawCentered(
            "@adam.namaz",
            y: 1702,
            font: .systemFont(ofSize: 30, weight: .semibold),
            color: gold,
            kern: 1.8,
            height: 44
        )
    }

    private static func drawCentered(
        _ text: String,
        y: CGFloat,
        font: UIFont,
        color: UIColor,
        kern: CGFloat,
        height: CGFloat
    ) {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: style,
            .kern: kern,
        ]
        NSAttributedString(string: text, attributes: attributes).draw(
            with: CGRect(x: 0, y: y, width: storySize.width, height: height),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        )
    }

    // MARK: - Content

    private static func attributes(
        font: UIFont,
        color: UIColor,
        alignment: NSTextAlignment,
        lineSpacing: CGFloat,
        rtl: Bool,
        kern: CGFloat = 0
    ) -> [NSAttributedString.Key: Any] {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineSpacing = lineSpacing
        style.baseWritingDirection = rtl ? .rightToLeft : .leftToRight
        var result: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: style,
        ]
        if kern != 0 {
            result[.kern] = kern
        }
        return result
    }

    private static func textHeight(_ text: String, attributes: [NSAttributedString.Key: Any], width: CGFloat) -> CGFloat {
        NSAttributedString(string: text, attributes: attributes)
            .boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            )
            .height
            .rounded(.up)
    }

    private static func drawText(_ text: String, attributes: [NSAttributedString.Key: Any], rect: CGRect) {
        NSAttributedString(string: text, attributes: attributes).draw(
            with: rect,
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        )
    }

    private static func contentBlocks(_ content: Content, scale: CGFloat) -> [(text: String, attributes: [NSAttributedString.Key: Any], gap: CGFloat)] {
        var blocks: [(String, [NSAttributedString.Key: Any], CGFloat)] = []
        blocks.append((
            content.label,
            attributes(
                font: .systemFont(ofSize: 28 * scale, weight: .bold),
                color: gold,
                alignment: .left,
                lineSpacing: 0,
                rtl: false,
                kern: 4
            ),
            12 * scale
        ))
        if let arabic = content.arabic, !arabic.isEmpty {
            blocks.append((
                arabic,
                attributes(
                    font: .systemFont(ofSize: 54 * scale, weight: .regular),
                    color: textColor,
                    alignment: .right,
                    lineSpacing: 8 * scale,
                    rtl: true
                ),
                14 * scale
            ))
        }
        if let body = content.body, !body.isEmpty {
            blocks.append((
                body,
                attributes(
                    font: .systemFont(ofSize: 34 * scale, weight: .regular),
                    color: textColor,
                    alignment: .left,
                    lineSpacing: 5 * scale,
                    rtl: false
                ),
                12 * scale
            ))
        }
        if let subLabel = content.subLabel, !subLabel.isEmpty {
            blocks.append((
                subLabel,
                attributes(
                    font: .systemFont(ofSize: 24 * scale, weight: .bold),
                    color: gold,
                    alignment: .left,
                    lineSpacing: 0,
                    rtl: false,
                    kern: 2.4
                ),
                8 * scale
            ))
        }
        if let transcription = content.transcription, !transcription.isEmpty {
            blocks.append((
                "КАК ЧИТАТЬ",
                attributes(
                    font: .systemFont(ofSize: 22 * scale, weight: .bold),
                    color: gold,
                    alignment: .left,
                    lineSpacing: 0,
                    rtl: false,
                    kern: 3
                ),
                6 * scale
            ))
            blocks.append((
                transcription,
                attributes(
                    font: .systemFont(ofSize: 32 * scale, weight: .regular),
                    color: softColor,
                    alignment: .left,
                    lineSpacing: 4 * scale,
                    rtl: false
                ),
                12 * scale
            ))
        }
        blocks.append((
            content.source,
            attributes(
                font: .systemFont(ofSize: 24 * scale, weight: .regular),
                color: mutedColor,
                alignment: .left,
                lineSpacing: 0,
                rtl: false
            ),
            0
        ))
        return blocks
    }

    private static func measureContent(_ content: Content, scale: CGFloat) -> CGFloat {
        let blocks = contentBlocks(content, scale: scale)
        var total: CGFloat = 0
        for (index, block) in blocks.enumerated() {
            if index > 0 {
                total += 18 * scale
            }
            total += textHeight(block.text, attributes: block.attributes, width: contentWidth) + block.gap
        }
        return total
    }

    private static func drawContent(_ content: Content, scale: CGFloat) {
        let blocks = contentBlocks(content, scale: scale)
        var y = contentTop
        for (index, block) in blocks.enumerated() {
            if index > 0 {
                y += 18 * scale
            }
            let height = textHeight(block.text, attributes: block.attributes, width: contentWidth)
            drawText(
                block.text,
                attributes: block.attributes,
                rect: CGRect(x: contentLeft, y: y, width: contentWidth, height: height + 4)
            )
            y += height + block.gap
        }
    }

    // MARK: - Sharing

    static func share(image: UIImage, fallbackText: String) {
        guard let png = image.pngData() else {
            presentShareSheet(items: [fallbackText])
            return
        }
        let items: [[String: Any]] = [
            ["com.instagram.sharedSticker.backgroundImage": png],
        ]
        UIPasteboard.general.setItems(items, options: [.expirationDate: Date().addingTimeInterval(300)])
        if let url = URL(string: "instagram-stories://share") {
            UIApplication.shared.open(url, options: [:]) { success in
                if !success {
                    Task { @MainActor in
                        presentShareSheet(items: [image, fallbackText])
                    }
                }
            }
        } else {
            presentShareSheet(items: [image, fallbackText])
        }
    }

    private static func presentShareSheet(items: [Any]) {
        guard let controller = topViewController() else {
            return
        }
        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = controller.view
        activity.popoverPresentationController?.sourceRect = CGRect(
            x: controller.view.bounds.midX,
            y: controller.view.bounds.midY,
            width: 1,
            height: 1
        )
        controller.present(activity, animated: true)
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes
            .first { $0.activationState == .foregroundActive }?
            .windows.first { $0.isKeyWindow }
            ?? scenes.first?.windows.first { $0.isKeyWindow }
        var controller = window?.rootViewController
        while let presented = controller?.presentedViewController {
            controller = presented
        }
        if let navigation = controller as? UINavigationController {
            return navigation.visibleViewController ?? navigation
        }
        if let tab = controller as? UITabBarController {
            return tab.selectedViewController ?? tab
        }
        return controller
    }
}
