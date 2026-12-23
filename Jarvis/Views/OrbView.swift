//
//  OrbView.swift
//  Jarvis
//
//  The glowing core of Адам. It spins while listening, wakes up for a
//  command and pulses with your voice.
//

import SwiftUI
import Darwin

struct OrbView: View {

    enum Phase {
        case idle
        case listening
        case awake
        case thinking
        case speaking
    }

    let listener: SpeechListener
    let phase: Phase

    private var energy: Double {
        switch phase {
        case .idle: return 0.18
        case .listening: return 0.45
        case .awake: return 0.8
        case .thinking: return 0.65
        case .speaking: return 0.9
        }
    }

    private var spinSpeed: Double {
        switch phase {
        case .idle: return 0.15
        case .listening: return 0.5
        case .awake: return 0.9
        case .thinking: return 0.7
        case .speaking: return 1.1
        }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: phase == .idle ? 1.0 / 10.0 : 1.0 / 20.0)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                draw(in: &context, size: size, time: time, mic: micLevel)
            }
        }
        .accessibilityHidden(true)
    }

    private var micLevel: Double {
        (phase == .listening || phase == .awake) ? listener.level : 0
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double, mic: Double) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let base = min(size.width, size.height) * 0.26
        let breath = (sin(time * 2.0) + 1) / 2
        let beat: Double
        if phase == .speaking || phase == .thinking {
            beat = 0.06 * (0.5 + 0.5 * sin(time * 9))
        } else {
            beat = 0.02 * breath
        }
        let glowRadius = base * (1.05 + 0.28 * energy + 0.12 * mic)

        // Мягкое свечение: несколько полупрозрачных кругов вместо размытия —
        // так дешевле для телефона и не тормозит экран.
        let glowStrength = 0.16 + 0.22 * energy + 0.14 * mic
        for index in 0..<5 {
            let factor = 1.0 + Double(index) * 0.16
            context.fill(
                Self.ellipse(center: center, radius: glowRadius * factor),
                with: .color(.jarvisCyan.opacity(glowStrength / Double(index + 1) * 0.55))
            )
        }

        // Rotating arcs around the core.
        for index in 0..<3 {
            let radius = base * (1.02 + Double(index) * 0.17)
            let direction: Double = index % 2 == 0 ? 1 : -1
            let speed = spinSpeed * (0.7 + 0.25 * Double(index)) * direction
            let rotation = time * speed + Double(index) * 1.7
            let span = 0.46 - 0.07 * Double(index)

            var arc = Path()
            arc.addArc(
                center: center,
                radius: radius,
                startAngle: .radians(rotation),
                endAngle: .radians(rotation + span * 2 * .pi),
                clockwise: direction < 0
            )
            context.stroke(
                arc,
                with: .color(.jarvisCyan.opacity(0.35 + 0.5 * energy - Double(index) * 0.1)),
                style: StrokeStyle(lineWidth: 7 - CGFloat(index) * 2, lineCap: .round)
            )
        }

        // Short ticks on the opposite side keep the ring symmetrical.
        for index in 0..<3 {
            let radius = base * (1.02 + Double(index) * 0.17)
            let direction: Double = index % 2 == 0 ? 1 : -1
            let speed = spinSpeed * (0.7 + 0.25 * Double(index)) * direction
            let rotation = time * speed + Double(index) * 1.7 + .pi
            let span = 0.10 - 0.02 * Double(index)

            var tick = Path()
            tick.addArc(
                center: center,
                radius: radius,
                startAngle: .radians(rotation),
                endAngle: .radians(rotation + span * 2 * .pi),
                clockwise: direction < 0
            )
            context.stroke(
                tick,
                with: .color(.jarvisCyan.opacity(0.25 + 0.4 * energy)),
                style: StrokeStyle(lineWidth: 4 - CGFloat(index) * 0.8, lineCap: .round)
            )
        }

        // Восьмиконечная звезда-орнамент, медленно плывущая вокруг ядра.
        var star = Path()
        let starRadius = base * 1.5
        let starRotation = time * spinSpeed * 0.3
        for square in 0..<2 {
            let offset = starRotation + Double(square) * .pi / 4 + .pi / 4
            for corner in 0..<4 {
                let angle = offset + Double(corner) * .pi / 2
                let point = CGPoint(
                    x: center.x + CGFloat(Darwin.cos(angle)) * starRadius,
                    y: center.y + CGFloat(Darwin.sin(angle)) * starRadius
                )
                if corner == 0 {
                    star.move(to: point)
                } else {
                    star.addLine(to: point)
                }
            }
            star.closeSubpath()
        }
        context.stroke(
            star,
            with: .color(.jarvisCyan.opacity(0.16 + 0.3 * energy)),
            style: StrokeStyle(lineWidth: 1.4, lineJoin: .round)
        )

        // Thin dashed ring, the calm outline of the sensor.
        let dashed = Self.ellipse(center: center, radius: base * 1.72)
        context.stroke(
            dashed,
            with: .color(.jarvisCyan.opacity(0.16 + 0.2 * energy)),
            style: StrokeStyle(lineWidth: 1, dash: [2, 9])
        )

        // Inner disc.
        let innerRadius = base * (0.68 + 0.04 * energy)
        context.fill(
            Self.ellipse(center: center, radius: innerRadius),
            with: .color(.jarvisCyan.opacity(0.05 + 0.08 * energy))
        )
        context.stroke(
            Self.ellipse(center: center, radius: innerRadius),
            with: .color(.jarvisCyan.opacity(0.3 + 0.4 * energy)),
            style: StrokeStyle(lineWidth: 1.5)
        )

        // Bright core that answers your voice.
        let coreRadius = base * (0.22 + 0.13 * mic + beat)
        let coreGlow = 0.35 + 0.35 * energy + 0.2 * mic
        context.fill(
            Self.ellipse(center: center, radius: coreRadius * 1.9),
            with: .color(.jarvisCyan.opacity(coreGlow * 0.4))
        )
        context.fill(
            Self.ellipse(center: center, radius: coreRadius * 1.35),
            with: .color(.jarvisCyan.opacity(coreGlow * 0.7))
        )
        context.fill(
            Self.ellipse(center: center, radius: coreRadius),
            with: .color(Color(red: 1.0, green: 0.97, blue: 0.86))
        )
    }

    private static func ellipse(center: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        ))
    }
}

extension Color {
    /// Глубокий изумруд ночи — фон Адама.
    static let jarvisBackground = Color(red: 0.02, green: 0.082, blue: 0.059)
    /// Тёмно-изумрудные панели и карточки.
    static let jarvisPanel = Color(red: 0.051, green: 0.145, blue: 0.106)
    /// Золото — главный акцент исламского стиля.
    static let jarvisCyan = Color(red: 0.914, green: 0.765, blue: 0.459)
    /// Изумрудный для дополнительных деталей.
    static let adamEmerald = Color(red: 0.216, green: 0.639, blue: 0.463)
}

#Preview {
    ZStack {
        IslamicBackground()
        OrbView(listener: SpeechListener(), phase: .listening)
            .frame(width: 300, height: 300)
    }
}
