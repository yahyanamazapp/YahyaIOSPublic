//
//  TasbihView.swift
//  Jarvis
//
//  Экран «Тасбих»: круглый счётчик зикра с целью 33 или 99.
//

import SwiftUI

struct TasbihView: View {

    @Environment(\.dismiss) private var dismiss
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue
    @AppStorage("AdamTasbihGoal") private var goal = 33
    @AppStorage("AdamTasbihCount") private var count = 0

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    private static let phrases = ["Субхана-Ллах", "Альхамдулиллях", "Аллаху Акбар"]

    private var progress: Double {
        guard goal > 0 else { return 0 }
        return min(1, Double(count) / Double(goal))
    }

    /// Надпись меняется каждые 33 нажатия.
    private var phrase: String {
        Self.phrases[(count / 33) % Self.phrases.count]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                VStack(spacing: 26) {
                    Spacer(minLength: 0)

                    counter

                    goalButtons

                    Spacer(minLength: 0)

                    Button {
                        count = 0
                    } label: {
                        Text(t("Сбросить", "Нөлдөтүү", "Nolga tushirish"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.jarvisCyan)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.jarvisPanel, in: Capsule())
                            .overlay(Capsule().stroke(Color.jarvisCyan.opacity(0.25), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle(t("Тасбих", "Тасбих", "Tasbih"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Готово", "Дайын", "Tayyor")) { dismiss() }
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            WidgetBridge.updateTasbih(count: count, goal: goal)
        }
        .onChange(of: count) { _, newValue in
            WidgetBridge.updateTasbih(count: newValue, goal: goal)
        }
        .onChange(of: goal) { _, newValue in
            WidgetBridge.updateTasbih(count: count, goal: newValue)
        }
    }

    // MARK: - Counter

    private var counter: some View {
        Button {
            count += 1
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            ZStack {
                Circle()
                    .stroke(Color.jarvisCyan.opacity(0.16), lineWidth: 2)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.jarvisCyan, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.2), value: progress)

                VStack(spacing: 4) {
                    Text("\(count)")
                        .font(.system(size: 64, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)

                    Text(phrase)
                        .font(.footnote)
                        .foregroundStyle(Color.jarvisCyan.opacity(0.85))
                }
                .padding(.horizontal, 30)
            }
            .frame(width: 250, height: 250)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(t("Счётчик зикра", "Зикр санагычы", "Zikr hisoblagichi"))
    }

    // MARK: - Goal

    private var goalButtons: some View {
        HStack(spacing: 12) {
            goalButton(33)
            goalButton(99)
        }
        .padding(.horizontal, 32)
    }

    private func goalButton(_ value: Int) -> some View {
        let selected = goal == value
        return Button {
            goal = value
        } label: {
            Text("\(value)")
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.jarvisBackground : Color.white.opacity(0.85))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(selected ? Color.jarvisCyan : Color.jarvisPanel, in: Capsule())
                .overlay(Capsule().stroke(Color.jarvisCyan.opacity(selected ? 0 : 0.25), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    TasbihView()
}
