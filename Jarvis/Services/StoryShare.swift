//
//  StoryShare.swift
//  Jarvis
//
//  Картинка для сторис Инстаграма: сверху «Яхья» с описанием, снизу дуа или хадис с транскрипцией.
//

import AVFoundation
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
    private static let contentLeft: CGFloat = 92
    private static let contentWidth: CGFloat = 896
    private static let contentTop: CGFloat = 522
    private static let contentHeight: CGFloat = 1106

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
            source: hadithSource(hadith)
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

        let panelRect = CGRect(x: 48, y: 470, width: storySize.width - 96, height: 1210)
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
        if let logo = UIImage(named: "yahya_logo") {
            logo.draw(in: CGRect(x: 390, y: 58, width: 300, height: 300))
            drawCentered(
                "намаз · хадисы · дуа · тасбих",
                y: 372,
                font: .systemFont(ofSize: 22, weight: .regular),
                color: gold,
                kern: 1.2,
                height: 34
            )
            return
        }
        motifImage().draw(in: CGRect(x: 409, y: 109, width: 210, height: 154))

        let titleBase = UIFont.systemFont(ofSize: 86, weight: .bold)
        let titleDescriptor = titleBase.fontDescriptor.withDesign(.serif) ?? titleBase.fontDescriptor
        let titleFont = UIFont(descriptor: titleDescriptor, size: 86)
        drawCentered("ЯХЬЯ", y: 254, font: titleFont, color: gold, kern: 13, height: 112)

        drawCentered(
            "МУСУЛЬМАНСКИЙ ПОМОЩНИК",
            y: 350,
            font: .systemFont(ofSize: 25, weight: .semibold),
            color: UIColor(red: 214 / 255, green: 210 / 255, blue: 200 / 255, alpha: 1),
            kern: 2.5,
            height: 38
        )
        drawCentered(
            "намаз · хадисы · дуа · тасбих",
            y: 392,
            font: .systemFont(ofSize: 22, weight: .regular),
            color: gold,
            kern: 1.2,
            height: 34
        )
    }

    private static func drawFooter() {
        drawCentered(
            "@yahya.namaz",
            y: 1704,
            font: .systemFont(ofSize: 28, weight: .semibold),
            color: gold,
            kern: 1.7,
            height: 42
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
        presentShareSheet(items: [image, fallbackText])
    }

    static func makeSchedule(
        cityName: String,
        dateText: String,
        rows: [(name: String, time: String, isNext: Bool)]
    ) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: storySize, format: format).image { context in
            let cg = context.cgContext
            drawBackground(cg)
            drawHeader()
            var y: CGFloat = 548
            drawCentered(
                "РАСПИСАНИЕ НАМАЗА",
                y: y,
                font: .systemFont(ofSize: 28, weight: .bold),
                color: gold,
                kern: 4,
                height: 40
            )
            y += 62
            drawCentered(
                cityName,
                y: y,
                font: .systemFont(ofSize: 66, weight: .bold),
                color: textColor,
                kern: 1,
                height: 88
            )
            y += 102
            drawCentered(
                dateText,
                y: y,
                font: .systemFont(ofSize: 30, weight: .regular),
                color: gold,
                kern: 1,
                height: 44
            )
            y += 96
            for row in rows {
                drawCentered(
                    "\(row.name) — \(row.time)",
                    y: y,
                    font: .systemFont(ofSize: 48, weight: row.isNext ? .bold : .semibold),
                    color: row.isNext ? gold : textColor,
                    kern: 0.5,
                    height: 66
                )
                y += 88
            }
            drawFooter()
        }
    }

    static func shareSchedule(
        cityName: String,
        dateText: String,
        rows: [(name: String, time: String, isNext: Bool)],
        fallbackText: String
    ) {
        guard let image = makeSchedule(cityName: cityName, dateText: dateText, rows: rows) else { return }
        share(image: image, fallbackText: fallbackText)
    }

    static func audioURL(for dua: Dua) -> URL? {
        if let audio = dua.audio, !audio.isEmpty {
            let name = ((audio as NSString).lastPathComponent as NSString).deletingPathExtension
            if let url = Bundle.main.url(forResource: name, withExtension: "mp3") {
                return url
            }
        }
        return ContentSpeech.ayahURLs(source: dua.source).first
    }

    static func shareVideo(image: UIImage, audioURL: URL, fallbackText: String) async {
        guard let local = await localAudioFile(from: audioURL),
              let video = await makeVideo(image: image, audioURL: local) else {
            share(image: image, fallbackText: fallbackText)
            return
        }
        UIPasteboard.general.string = fallbackText
        presentShareSheet(items: [video, fallbackText])
    }

    private static func localAudioFile(from url: URL) async -> URL? {
        if url.isFileURL { return url }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200, !data.isEmpty else {
                return nil
            }
            let destination = FileManager.default.temporaryDirectory
                .appendingPathComponent("dua-audio-\(UUID().uuidString).mp3")
            try data.write(to: destination)
            return destination
        } catch {
            return nil
        }
    }

    private static func makeVideo(image: UIImage, audioURL: URL) async -> URL? {
        let output = FileManager.default.temporaryDirectory
            .appendingPathComponent("yahya-dua-\(UUID().uuidString).mp4")
        try? FileManager.default.removeItem(at: output)
        guard let writer = try? AVAssetWriter(outputURL: output, fileType: .mp4) else { return nil }
        let width = Int(storySize.width)
        let height = Int(storySize.height)
        let fps: Int32 = 10

        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 5_000_000,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            ],
        ])
        videoInput.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: videoInput,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: width,
                kCVPixelBufferHeightKey as String: height,
            ]
        )
        let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 96_000,
        ])
        audioInput.expectsMediaDataInRealTime = false
        guard writer.canAdd(videoInput), writer.canAdd(audioInput) else { return nil }
        writer.add(videoInput)
        writer.add(audioInput)

        let asset = AVURLAsset(url: audioURL)
        guard let reader = try? AVAssetReader(asset: asset) else { return nil }
        guard let tracks = try? await asset.loadTracks(withMediaType: .audio),
              let track = tracks.first else { return nil }
        let readerOutput = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false,
        ])
        readerOutput.alwaysCopiesSampleData = false
        guard reader.canAdd(readerOutput) else { return nil }
        reader.add(readerOutput)

        let loaded = (try? await asset.load(.duration)) ?? .zero
        let seconds = CMTimeGetSeconds(loaded)
        let totalSeconds = (seconds.isFinite && seconds > 0) ? min(seconds, 60) : 6

        guard writer.startWriting() else { return nil }
        writer.startSession(atSourceTime: .zero)
        guard reader.startReading() else {
            writer.cancelWriting()
            return nil
        }

        while writer.status == .writing {
            guard let sample = readerOutput.copyNextSampleBuffer() else { break }
            while writer.status == .writing && !audioInput.isReadyForMoreMediaData {
                try? await Task.sleep(nanoseconds: 5_000_000)
            }
            if writer.status == .writing {
                audioInput.append(sample)
            }
        }
        audioInput.markAsFinished()
        reader.cancelReading()

        guard writer.status == .writing else { return nil }
        let frameCount = max(1, Int((totalSeconds * Double(fps)).rounded(.up)))
        var frame = 0
        while frame < frameCount && writer.status == .writing {
            if !videoInput.isReadyForMoreMediaData {
                try? await Task.sleep(nanoseconds: 5_000_000)
                continue
            }
            guard let buffer = makePixelBuffer(from: image, width: width, height: height, pool: adaptor.pixelBufferPool) else {
                break
            }
            let time = CMTime(value: CMTimeValue(frame), timescale: fps)
            adaptor.append(buffer, withPresentationTime: time)
            frame += 1
        }
        videoInput.markAsFinished()

        if writer.status == .writing {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                writer.finishWriting { continuation.resume() }
            }
        }
        guard writer.status == .completed else { return nil }
        return output
    }

    private static func makePixelBuffer(
        from image: UIImage,
        width: Int,
        height: Int,
        pool: CVPixelBufferPool?
    ) -> CVPixelBuffer? {
        guard let cgImage = image.cgImage else { return nil }
        var buffer: CVPixelBuffer?
        if let pool {
            CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &buffer)
        }
        if buffer == nil {
            let attributes: [String: Any] = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: width,
                kCVPixelBufferHeightKey as String: height,
            ]
            CVPixelBufferCreate(
                kCFAllocatorDefault,
                width,
                height,
                kCVPixelFormatType_32BGRA,
                attributes as CFDictionary,
                &buffer
            )
        }
        guard let pixelBuffer = buffer else { return nil }
        CVPixelBufferLockBaseAddress(pixelBuffer, [])
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, []) }
        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(pixelBuffer),
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(pixelBuffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        return pixelBuffer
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
