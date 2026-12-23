//
//  IslamicStyle.swift
//  Jarvis
//
//  Исламский стиль Адама: тёмный изумрудный фон с тонким орнаментом
//  из восьмиконечных звёзд и золотыми акцентами.
//

import SwiftUI
import Darwin

/// Восьмиконечная звезда — два квадрата, повёрнутых друг относительно друга на 45°.
struct IslamicStarShape: Shape {

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        var path = Path()

        for square in 0..<2 {
            let offset = Double(square) * .pi / 4 + .pi / 4
            for corner in 0..<4 {
                let angle = offset + Double(corner) * .pi / 2
                let point = CGPoint(
                    x: center.x + CGFloat(Darwin.cos(angle)) * radius,
                    y: center.y + CGFloat(Darwin.sin(angle)) * radius
                )
                if corner == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            path.closeSubpath()
        }

        return path
    }
}

/// Тонкий полупрозрачный орнамент из восьмиконечных звёзд на фоне.
struct IslamicPatternView: View {

    var color: Color = .jarvisCyan
    var spacing: CGFloat = 78
    var strength: Double = 0.07

    var body: some View {
        Canvas { context, size in
            let cell = spacing
            let columns = Int(size.width / cell) + 2
            let rows = Int(size.height / cell) + 2

            var stars = Path()
            var sparks = Path()

            for row in -1...rows {
                for column in -1...columns {
                    let center = CGPoint(
                        x: CGFloat(column) * cell + (row % 2 == 0 ? 0 : cell / 2),
                        y: CGFloat(row) * cell
                    )
                    Self.addStar(to: &stars, center: center, radius: cell * 0.3)

                    // Маленькие ромбики между звёздами.
                    let spark = CGPoint(
                        x: center.x + cell / 2,
                        y: center.y + cell / 2
                    )
                    let sparkRadius = cell * 0.045
                    sparks.move(to: CGPoint(x: spark.x, y: spark.y - sparkRadius))
                    sparks.addLine(to: CGPoint(x: spark.x + sparkRadius, y: spark.y))
                    sparks.addLine(to: CGPoint(x: spark.x, y: spark.y + sparkRadius))
                    sparks.addLine(to: CGPoint(x: spark.x - sparkRadius, y: spark.y))
                    sparks.closeSubpath()
                }
            }

            context.stroke(stars, with: .color(color.opacity(strength)), lineWidth: 1)
            context.fill(sparks, with: .color(color.opacity(strength * 1.2)))
        }
        .allowsHitTesting(false)
    }

    private static func addStar(to path: inout Path, center: CGPoint, radius: CGFloat) {
        for square in 0..<2 {
            let offset = Double(square) * .pi / 4 + .pi / 4
            for corner in 0..<4 {
                let angle = offset + Double(corner) * .pi / 2
                let point = CGPoint(
                    x: center.x + CGFloat(Darwin.cos(angle)) * radius,
                    y: center.y + CGFloat(Darwin.sin(angle)) * radius
                )
                if corner == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            path.closeSubpath()
        }
    }
}

/// Фон приложения: глубокий изумруд, мягкое золотое свечение сверху и орнамент.
struct IslamicBackground: View {

    var body: some View {
        ZStack {
            Color.jarvisBackground

            RadialGradient(
                colors: [Color.jarvisCyan.opacity(0.08), .clear],
                center: .top,
                startRadius: 10,
                endRadius: 420
            )

            IslamicPatternView()
        }
        .ignoresSafeArea()
    }
}

/// Разделитель с восьмиконечной звездой посередине.
struct OrnamentDivider: View {

    var body: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(Color.jarvisCyan.opacity(0.25))
                .frame(height: 1)

            IslamicStarShape()
                .stroke(Color.jarvisCyan.opacity(0.75), lineWidth: 1)
                .frame(width: 12, height: 12)

            Rectangle()
                .fill(Color.jarvisCyan.opacity(0.25))
                .frame(height: 1)
        }
    }
}

#Preview {
    ZStack {
        IslamicBackground()
        OrnamentDivider()
            .frame(width: 180)
    }
}
