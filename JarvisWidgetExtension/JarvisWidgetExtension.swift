import AppIntents
import WidgetKit
import SwiftUI

private let appGroup = "group.com.organizationName.Jarvis.shared"
private let prayersKey = "widget.prayers"
private let hadithKey = "widget.hadith"
private let cityKey = "widget.city"
private let kindKey = "widget.kind"
private let tasbihCountKey = "widget.tasbihCount"
private let tasbihGoalKey = "widget.tasbihGoal"

private let widgetBackground = Color(red: 0.02, green: 0.082, blue: 0.059)
private let widgetCyan = Color(red: 0.914, green: 0.765, blue: 0.459)

struct WidgetPrayer: Codable, Hashable {
    let name: String
    let date: TimeInterval
}

/// Вид виджета «Адам» на главном экране. Выбирается в приложении:
/// Настройки → «Виджет на главном экране».
enum HomeWidgetKind: String {
    case prayer = "prayer"
    case iftar = "iftar"
    case time = "time"

    static func load(defaults: UserDefaults?) -> HomeWidgetKind {
        guard let raw = defaults?.string(forKey: kindKey),
              let kind = HomeWidgetKind(rawValue: raw) else {
            return .prayer
        }
        return kind
    }

    /// Нажатие на виджет открывает свою часть Адама.
    var url: URL? {
        switch self {
        case .prayer: return URL(string: "adam://prayer")
        case .iftar: return URL(string: "adam://iftar")
        case .time: return URL(string: "adam://times")
        }
    }
}

struct AdamWidgetEntry: TimelineEntry {
    let date: Date
    let kind: HomeWidgetKind
    let prayerName: String?
    let prayerDate: Date?
    let hadith: String
    let isIftar: Bool
    let iftarTarget: Date?
    let iftarName: String
    let iftarTimeText: String
    let nearestName: String?
    let nearestTimeText: String
    let city: String
}

struct AdamWidgetProvider: TimelineProvider {

    /// Если задано, виджет всегда показывает этот вид (так работают
    /// виджеты на экране блокировки).
    var forcedKind: HomeWidgetKind?

    init() {}

    init(kind: HomeWidgetKind) {
        forcedKind = kind
    }

    func placeholder(in context: Context) -> AdamWidgetEntry {
        let kind = forcedKind ?? HomeWidgetKind.load(defaults: UserDefaults(suiteName: appGroup))
        let now = Date()
        return AdamWidgetEntry(
            date: now,
            kind: kind,
            prayerName: "Фаджр",
            prayerDate: now.addingTimeInterval(3600),
            hadith: "Поистине, дела оцениваются по намерениям, и каждому человеку достанется лишь то, что он намеревался обрести.",
            isIftar: true,
            iftarTarget: now.addingTimeInterval(3600),
            iftarName: "Магриб",
            iftarTimeText: "18:20",
            nearestName: "Магриб",
            nearestTimeText: "18:20",
            city: "Назрань"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (AdamWidgetEntry) -> Void) {
        let now = Date()
        let defaults = UserDefaults(suiteName: appGroup)
        let kind = forcedKind ?? HomeWidgetKind.load(defaults: defaults)
        completion(
            makeEntry(
                at: now,
                kind: kind,
                prayers: loadPrayers(defaults: defaults),
                hadith: loadHadith(defaults: defaults),
                city: loadCity(defaults: defaults)
            )
        )
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AdamWidgetEntry>) -> Void) {
        let now = Date()
        let defaults = UserDefaults(suiteName: appGroup)
        let kind = forcedKind ?? HomeWidgetKind.load(defaults: defaults)
        let hadith = loadHadith(defaults: defaults)
        let city = loadCity(defaults: defaults)
        let future = loadPrayers(defaults: defaults)
            .filter { $0.date > now.timeIntervalSince1970 }
            .sorted { $0.date < $1.date }

        var entries = [makeEntry(at: now, kind: kind, prayers: future, hadith: hadith, city: city)]

        guard !future.isEmpty else {
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(30 * 60))))
            return
        }

        // На время каждого намаза — запись, после которой виджет пересчитывает
        // ближайший намаз (ифтар/сухур или время намаза) из общей памяти.
        for prayer in future.prefix(12) {
            let switchAt = Date(timeIntervalSince1970: prayer.date).addingTimeInterval(1)
            guard switchAt > now else { continue }
            entries.append(makeEntry(at: switchAt, kind: kind, prayers: future, hadith: hadith, city: city))
        }

        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func makeEntry(
        at date: Date,
        kind: HomeWidgetKind,
        prayers: [WidgetPrayer],
        hadith: String,
        city: String
    ) -> AdamWidgetEntry {
        let future = prayers
            .filter { $0.date > date.timeIntervalSince1970 }
            .sorted { $0.date < $1.date }
        let nearest = future.first

        let nextMaghrib = future.first { $0.name == "Магриб" }
        let nextFajr = future.first { $0.name == "Фаджр" }
        let isIftar: Bool
        let iftarPrayer: WidgetPrayer?
        if let maghrib = nextMaghrib, let fajr = nextFajr {
            isIftar = maghrib.date < fajr.date
            iftarPrayer = isIftar ? maghrib : fajr
        } else if let maghrib = nextMaghrib {
            isIftar = true
            iftarPrayer = maghrib
        } else if let fajr = nextFajr {
            isIftar = false
            iftarPrayer = fajr
        } else {
            isIftar = true
            iftarPrayer = nil
        }

        return AdamWidgetEntry(
            date: date,
            kind: kind,
            prayerName: nearest?.name,
            prayerDate: nearest.map { Date(timeIntervalSince1970: $0.date) },
            hadith: hadith,
            isIftar: isIftar,
            iftarTarget: iftarPrayer.map { Date(timeIntervalSince1970: $0.date) },
            iftarName: isIftar ? "Магриб" : "Фаджр",
            iftarTimeText: iftarPrayer.map { Self.clockText(Date(timeIntervalSince1970: $0.date)) } ?? "--:--",
            nearestName: nearest?.name,
            nearestTimeText: nearest.map { Self.clockText(Date(timeIntervalSince1970: $0.date)) } ?? "--:--",
            city: city
        )
    }

    private func loadPrayers(defaults: UserDefaults?) -> [WidgetPrayer] {
        guard let data = defaults?.data(forKey: prayersKey),
              let list = try? JSONDecoder().decode([WidgetPrayer].self, from: data) else {
            return []
        }
        return list
    }

    private func loadHadith(defaults: UserDefaults?) -> String {
        let hadith = (defaults?.string(forKey: hadithKey) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return hadith.isEmpty ? "Хадис дня из «Сахих аль-Бухари»" : hadith
    }

    private func loadCity(defaults: UserDefaults?) -> String {
        (defaults?.string(forKey: cityKey) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func clockText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.timeZone = .current
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

struct AdamWidgetEntryView: View {

    @Environment(\.widgetFamily) private var family
    var entry: AdamWidgetEntry

    var body: some View {
        Group {
            switch entry.kind {
            case .prayer:
                prayerContent
            case .iftar:
                iftarContent
            case .time:
                timeContent
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(entry.kind.url)
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }

    // MARK: - Намаз и хадис

    private var prayerContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                Image(systemName: "moon.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(widgetCyan)
                    .rotationEffect(.degrees(-20))
                Text("ЯХЬЯ · НАМАЗ")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(widgetCyan.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer(minLength: 2)

            Text(entry.prayerName ?? "Время намаза")
                .font(.system(size: family == .systemSmall ? 17 : 20, weight: .semibold))
                .foregroundStyle(widgetCyan)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(entry.nearestTimeText)
                .font(.system(size: family == .systemSmall ? 30 : 38, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            if let date = entry.prayerDate {
                Text(date, style: .timer)
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else {
                Text("--:--:--")
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.75))
            }

            if family != .systemSmall {
                Spacer(minLength: 2)

                Text(entry.hadith)
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
        }
    }

    // MARK: - Ифтар и сухур

    private var iftarContent: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "hourglass")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(widgetCyan)
                Text(entry.isIftar ? "До ифтара" : "До сухура")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(widgetCyan.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            if let target = entry.iftarTarget {
                Text(target, style: .timer)
                    .font(.system(size: family == .systemSmall ? 27 : 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else {
                Text("--:--:--")
                    .font(.system(size: family == .systemSmall ? 27 : 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }

            Spacer(minLength: 0)

            Text(iftarCaption)
                .font(.system(size: 10, weight: .regular))
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
    }

    private var iftarCaption: String {
        var parts = ["\(entry.iftarName) в \(entry.iftarTimeText)"]
        if !entry.city.isEmpty {
            parts.append(entry.city)
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - Время намаза

    private var timeContent: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(widgetCyan)
                Text("Время намаза")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(widgetCyan.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer(minLength: 0)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(entry.nearestName ?? "—")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(widgetCyan.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Text(entry.nearestTimeText)
                    .font(.system(size: family == .systemSmall ? 26 : 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            Spacer(minLength: 0)

            if !entry.city.isEmpty {
                Text(entry.city)
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }
}

// MARK: - Тасбих

private let tasbihPhrases = ["Субхана-Ллах", "Альхамдулиллях", "Аллаху Акбар"]
private let tasbihChainStarts = [0, 33, 66]
private let tasbihChainTargets = [33, 33, 34]
private let tasbihChainGoal = 100

/// Правила счёта тасбиха — те же, что в приложении: счёт 33/99
/// и режим «После намаза» 33 / 33 / 34 (цель 100).
struct TasbihValues: Hashable {
    let count: Int
    let goal: Int

    var isChain: Bool { goal == tasbihChainGoal }

    private var phaseIndex: Int {
        if count < 33 { return 0 }
        if count < 66 { return 1 }
        return 2
    }

    var phrase: String {
        if isChain {
            return tasbihPhrases[min(phaseIndex, tasbihPhrases.count - 1)]
        }
        let index = max(0, count) / 33
        return tasbihPhrases[index % tasbihPhrases.count]
    }

    var shownCount: Int {
        if isChain {
            return max(0, count - tasbihChainStarts[min(phaseIndex, tasbihChainStarts.count - 1)])
        }
        return count
    }

    var progress: Double {
        let target = isChain
            ? tasbihChainTargets[min(phaseIndex, tasbihChainTargets.count - 1)]
            : max(1, goal)
        return min(1, max(0, Double(shownCount) / Double(target)))
    }
}

/// Нажатие на виджет увеличивает счёт тасбиха в общей памяти.
struct IncrementTasbihIntent: AppIntent {
    static var title: LocalizedStringResource = "Увеличить счёт тасбиха"

    func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: appGroup)
        let goal = (defaults?.object(forKey: tasbihGoalKey) as? Int) ?? 33
        let count = max(0, defaults?.integer(forKey: tasbihCountKey) ?? 0)
        let next: Int
        if goal == tasbihChainGoal {
            next = count + 1 >= tasbihChainGoal ? 0 : count + 1
        } else {
            next = count + 1
        }
        defaults?.set(next, forKey: tasbihCountKey)
        WidgetCenter.shared.reloadTimelines(ofKind: "com.organizationName.Jarvis.jarviswidgetextension.tasbih")
        return .result()
    }
}

struct TasbihWidgetEntry: TimelineEntry {
    let date: Date
    let count: Int
    let goal: Int
}

struct TasbihWidgetProvider: TimelineProvider {

    func placeholder(in context: Context) -> TasbihWidgetEntry {
        TasbihWidgetEntry(date: Date(), count: 0, goal: 33)
    }

    func getSnapshot(in context: Context, completion: @escaping (TasbihWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TasbihWidgetEntry>) -> Void) {
        let entry = loadEntry()
        let next = Date().addingTimeInterval(60 * 60)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadEntry() -> TasbihWidgetEntry {
        let defaults = UserDefaults(suiteName: appGroup)
        let rawGoal = (defaults?.object(forKey: tasbihGoalKey) as? Int) ?? 33
        let goal = max(1, rawGoal)
        let count = max(0, defaults?.integer(forKey: tasbihCountKey) ?? 0)
        return TasbihWidgetEntry(date: Date(), count: count, goal: goal)
    }
}

struct TasbihWidgetView: View {

    @Environment(\.widgetFamily) private var family
    var entry: TasbihWidgetEntry

    private var values: TasbihValues {
        TasbihValues(count: entry.count, goal: entry.goal)
    }

    var body: some View {
        Button(intent: IncrementTasbihIntent()) {
            tasbihContent
        }
        .buttonStyle(.plain)
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }

    private var tasbihContent: some View {
        VStack(spacing: 4) {
            HStack(spacing: 5) {
                Image(systemName: "circle.hexagongrid.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(widgetCyan)
                Text("ЯХЬЯ · ТАСБИХ")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(widgetCyan.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer(minLength: 2)

            ZStack {
                Circle()
                    .stroke(widgetCyan.opacity(0.18), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: values.progress)
                    .stroke(widgetCyan, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(values.shownCount)")
                    .font(.system(size: family == .systemSmall ? 28 : 38, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(6)
            }
            .frame(width: family == .systemSmall ? 78 : 96, height: family == .systemSmall ? 78 : 96)

            Text(values.phrase)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(widgetCyan.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            if values.isChain {
                HStack(spacing: 6) {
                    ForEach(Array(tasbihChainTargets.enumerated()), id: \.offset) { index, target in
                        Text("×\(target)")
                            .font(.system(size: 10, weight: index == chainPhaseIndex ? .semibold : .regular))
                            .foregroundStyle(index == chainPhaseIndex ? widgetCyan : .white.opacity(0.4))
                    }
                }
            } else {
                Text("Нажмите, чтобы считать")
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private var chainPhaseIndex: Int {
        if entry.count < 33 { return 0 }
        if entry.count < 66 { return 1 }
        return 2
    }
}

struct TasbihWidget: Widget {
    let kind: String = "com.organizationName.Jarvis.jarviswidgetextension.tasbih"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TasbihWidgetProvider()) { entry in
            TasbihWidgetView(entry: entry)
        }
        .configurationDisplayName("Яхья — тасбих")
        .description("Текущий зикр и счётчик. Нажатие на виджет увеличивает счёт.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct JarvisWidgetExtensionWidget: Widget {
    let kind: String = "com.organizationName.Jarvis.jarviswidgetextension.widget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AdamWidgetProvider()) { entry in
            AdamWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Яхья — намаз")
        .description("Ближайший намаз, его время и обратный отсчёт до него. Вид виджета выбирается в приложении: Настройки → «Виджет на главном экране».")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct IftarWidget: Widget {
    let kind: String = "com.organizationName.Jarvis.jarviswidgetextension.iftar"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AdamWidgetProvider()) { entry in
            AdamWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Ифтар и сухур")
        .description("Обратный отсчёт до Магриба или до следующего Фаджра. Вид виджета выбирается в Адаме: Настройки → «Виджет на главном экране».")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct PrayerTimeWidget: Widget {
    let kind: String = "com.organizationName.Jarvis.jarviswidgetextension.time"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AdamWidgetProvider()) { entry in
            AdamWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Время намаза")
        .description("Ближайший намаз, его время и город. Вид виджета выбирается в Адаме: Настройки → «Виджет на главном экране».")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Lock screen widgets

struct LockRectView: View {

    var entry: AdamWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: "moon.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .rotationEffect(.degrees(-20))
                Text(entry.prayerName.map { "до намаза «\($0)»" } ?? "Время намаза")
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            if let date = entry.prayerDate {
                Text(date, style: .timer)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            } else {
                Text("--:--:--")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }

            Text(caption)
                .font(.system(size: 10, weight: .regular))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetURL(URL(string: "adam://prayer"))
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }

    private var caption: String {
        var parts = [entry.nearestTimeText]
        if !entry.city.isEmpty {
            parts.append(entry.city)
        }
        return parts.joined(separator: " · ")
    }
}

struct LockCircularView: View {

    var entry: AdamWidgetEntry

    var body: some View {
        ZStack {
            Circle()
                .stroke(.secondary.opacity(0.35), lineWidth: 3)

            VStack(spacing: 1) {
                Image(systemName: "moon.fill")
                    .font(.system(size: 9, weight: .semibold))
                    .rotationEffect(.degrees(-20))

                if let date = entry.prayerDate {
                    Text(date, style: .timer)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                } else {
                    Text("--:--")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
            }
            .padding(5)
        }
        .widgetURL(URL(string: "adam://prayer"))
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }
}

struct AdamLockRectWidget: Widget {
    let kind: String = "com.organizationName.Jarvis.jarviswidgetextension.lockrect"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AdamWidgetProvider(kind: .prayer)) { entry in
            LockRectView(entry: entry)
        }
        .configurationDisplayName("Намаз на экране блокировки")
        .description("Ближайший намаз, время и город. Нажатие открывает экран намаза.")
        .supportedFamilies([.accessoryRectangular])
    }
}

struct AdamLockCircularWidget: Widget {
    let kind: String = "com.organizationName.Jarvis.jarviswidgetextension.lockcircular"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AdamWidgetProvider(kind: .prayer)) { entry in
            LockCircularView(entry: entry)
        }
        .configurationDisplayName("Намаз на экране блокировки — круг")
        .description("Обратный отсчёт до ближайшего намаза. Нажатие открывает экран намаза.")
        .supportedFamilies([.accessoryCircular])
    }
}

@main
struct JarvisWidgetExtensionBundle: WidgetBundle {
    var body: some Widget {
        JarvisWidgetExtensionWidget()
        IftarWidget()
        PrayerTimeWidget()
        TasbihWidget()
        AdamLockRectWidget()
        AdamLockCircularWidget()
    }
}
