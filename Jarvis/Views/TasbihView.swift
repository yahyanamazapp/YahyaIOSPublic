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

    private var isChain: Bool {
        TasbihRules.isChain(goal: goal)
    }

    private var progress: Double {
        TasbihRules.progress(count: count, goal: goal)
    }

    /// Надпись меняется каждые 33 нажатия, а в режиме «После намаза» — по фазам 33 / 33 / 34.
    private var phrase: String {
        TasbihRules.phrase(count: count, goal: goal)
    }

    private var shownCount: Int {
        TasbihRules.shownCount(count: count, goal: goal)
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
            if let synced = WidgetBridge.pullTasbihFromWidget() {
                if count != synced.count { count = synced.count }
                if goal != synced.goal { goal = synced.goal }
            } else {
                WidgetBridge.updateTasbih(count: count, goal: goal)
            }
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
            count = TasbihRules.next(count: count, goal: goal)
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
                    Text("\(shownCount)")
                        .font(.system(size: 64, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)

                    Text(phrase)
                        .font(.footnote)
                        .foregroundStyle(Color.jarvisCyan.opacity(0.85))

                    if isChain {
                        HStack(spacing: 8) {
                            ForEach(Array(TasbihRules.chainTargets.enumerated()), id: \.offset) { index, target in
                                Text("×\(target)")
                                    .font(.caption2.weight(index == phaseIndex ? .semibold : .regular))
                                    .foregroundStyle(
                                        index == phaseIndex ? Color.jarvisCyan : Color.white.opacity(0.4)
                                    )
                            }
                        }
                        .padding(.top, 2)
                    }
                }
                .padding(.horizontal, 30)
            }
            .frame(width: 250, height: 250)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(t("Счётчик зикра", "Зикр санагычы", "Zikr hisoblagichi"))
    }

    private var phaseIndex: Int {
        TasbihRules.phaseIndex(count: count)
    }

    // MARK: - Goal

    private var goalButtons: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                goalButton(33)
                goalButton(99)
            }
            chainButton
        }
        .padding(.horizontal, 32)
    }

    private var chainButton: some View {
        Button {
            goal = TasbihRules.chainGoal
            count = 0
        } label: {
            Text(t(
                "После намаза · 33 / 33 / 34",
                "Намаздан кейін · 33 / 33 / 34",
                "Namozdan keyin · 33 / 33 / 34"
            ))
                .font(.subheadline.weight(isChain ? .semibold : .regular))
                .foregroundStyle(isChain ? Color.jarvisBackground : Color.white.opacity(0.85))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(isChain ? Color.jarvisCyan : Color.jarvisPanel, in: Capsule())
                .overlay(Capsule().stroke(Color.jarvisCyan.opacity(isChain ? 0 : 0.25), lineWidth: 1))
        }
        .buttonStyle(.plain)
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
