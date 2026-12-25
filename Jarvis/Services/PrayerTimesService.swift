//
//  PrayerTimesService.swift
//  Jarvis
//
//  Loads the prayer times for the chosen city from aladhan.com, reminds
//  about each prayer, and sends hadiths from Sahih al-Bukhari during the day.
//

import Foundation
import Observation
import UserNotifications

struct PrayerTime: Identifiable {
    let key: String
    let name: String
    let date: Date
    var id: String { "\(key)-\(Int(date.timeIntervalSince1970))" }
}

/// Время, в которое приходит уведомление с хадисом.
struct HadithTimeSlot: Identifiable, Codable, Hashable {
    var id = UUID()
    var hour: Int
    var minute: Int

    var text: String {
        String(format: "%02d:%02d", hour, minute)
    }
}

struct PrayerCity: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let latitude: Double
    let longitude: Double
    let timeZoneIdentifier: String

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? TimeZone(identifier: "Europe/Moscow") ?? .current
    }
}

extension PrayerCity {

    static let nazran = PrayerCity(
        id: "nazran", name: "Назрань",
        latitude: 43.1687, longitude: 44.8133, timeZoneIdentifier: "Europe/Moscow"
    )

    /// Назрань по умолчанию, дальше — крупные города России.
    static let all: [PrayerCity] = [
        nazran,
        PrayerCity(id: "magas", name: "Магас", latitude: 43.16667, longitude: 44.81667, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "karabulak", name: "Карабулак", latitude: 43.306285, longitude: 44.909763, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "sunzha", name: "Сунжа", latitude: 43.313475, longitude: 45.051581, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "malgobek", name: "Малгобек", latitude: 43.508882, longitude: 44.585563, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "grozny", name: "Грозный", latitude: 43.3169, longitude: 45.6981, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "nalchik", name: "Нальчик", latitude: 43.4981, longitude: 43.6189, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "vladikavkaz", name: "Владикавказ", latitude: 43.0367, longitude: 44.6678, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "makhachkala", name: "Махачкала", latitude: 42.9764, longitude: 47.5024, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "stavropol", name: "Ставрополь", latitude: 45.0428, longitude: 41.9734, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "krasnodar", name: "Краснодар", latitude: 45.0355, longitude: 38.9753, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "sochi", name: "Сочи", latitude: 43.5855, longitude: 39.7231, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "rostov", name: "Ростов-на-Дону", latitude: 47.2357, longitude: 39.7015, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "volgograd", name: "Волгоград", latitude: 48.7080, longitude: 44.5133, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "voronezh", name: "Воронеж", latitude: 51.6720, longitude: 39.1843, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "moscow", name: "Москва", latitude: 55.7558, longitude: 37.6173, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "spb", name: "Санкт-Петербург", latitude: 59.9343, longitude: 30.3351, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "nizhny", name: "Нижний Новгород", latitude: 56.3269, longitude: 44.0059, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "kazan", name: "Казань", latitude: 55.7963, longitude: 49.1088, timeZoneIdentifier: "Europe/Moscow"),
        PrayerCity(id: "samara", name: "Самара", latitude: 53.1959, longitude: 50.1002, timeZoneIdentifier: "Europe/Samara"),
        PrayerCity(id: "saratov", name: "Саратов", latitude: 51.5336, longitude: 46.0343, timeZoneIdentifier: "Europe/Saratov"),
        PrayerCity(id: "ufa", name: "Уфа", latitude: 54.7388, longitude: 55.9721, timeZoneIdentifier: "Asia/Yekaterinburg"),
        PrayerCity(id: "perm", name: "Пермь", latitude: 58.0105, longitude: 56.2502, timeZoneIdentifier: "Asia/Yekaterinburg"),
        PrayerCity(id: "ekaterinburg", name: "Екатеринбург", latitude: 56.8389, longitude: 60.6057, timeZoneIdentifier: "Asia/Yekaterinburg"),
        PrayerCity(id: "chelyabinsk", name: "Челябинск", latitude: 55.1644, longitude: 61.4368, timeZoneIdentifier: "Asia/Yekaterinburg"),
        PrayerCity(id: "tyumen", name: "Тюмень", latitude: 57.1530, longitude: 65.5346, timeZoneIdentifier: "Asia/Yekaterinburg"),
        PrayerCity(id: "omsk", name: "Омск", latitude: 54.9885, longitude: 73.3242, timeZoneIdentifier: "Asia/Omsk"),
        PrayerCity(id: "novosibirsk", name: "Новосибирск", latitude: 55.0084, longitude: 82.9357, timeZoneIdentifier: "Asia/Novosibirsk"),
        PrayerCity(id: "krasnoyarsk", name: "Красноярск", latitude: 56.0153, longitude: 92.8932, timeZoneIdentifier: "Asia/Krasnoyarsk"),
        PrayerCity(id: "irkutsk", name: "Иркутск", latitude: 52.2870, longitude: 104.3050, timeZoneIdentifier: "Asia/Irkutsk"),
        PrayerCity(id: "khabarovsk", name: "Хабаровск", latitude: 48.4827, longitude: 135.0838, timeZoneIdentifier: "Asia/Vladivostok"),
        PrayerCity(id: "vladivostok", name: "Владивосток", latitude: 43.1155, longitude: 131.8855, timeZoneIdentifier: "Asia/Vladivostok"),
        PrayerCity(id: "kaliningrad", name: "Калининград", latitude: 54.7104, longitude: 20.4522, timeZoneIdentifier: "Europe/Kaliningrad"),
    ]

    /// Поиск города по названию среди крупных городов.
    static func search(_ query: String) -> [PrayerCity] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
            .lowercased()
            .replacingOccurrences(of: "ё", with: "е")
        guard !trimmed.isEmpty else { return all }
        return all.filter { city in
            city.name.lowercased().replacingOccurrences(of: "ё", with: "е").contains(trimmed)
        }
    }

    /// Ищет город из списка по названию, названному в команде,
    /// с учётом падежей: «в Москве» найдёт Москву, «в Казани» — Казань.
    static func find(in text: String) -> PrayerCity? {
        let fillers: Set<String> = [
            "в", "во", "на", "и", "у", "с", "а", "к", "о", "об", "за", "по", "до", "из",
            "какая", "какой", "какое", "как", "что", "там", "сейчас", "погода", "погоду",
            "погоде", "прогноз", "неделю", "недели", "яхья",
        ]
        let tokens = text
            .split(whereSeparator: { $0 == " " || $0 == "-" })
            .map { stem(String($0)) }
            .filter { !$0.isEmpty && !fillers.contains($0) }
        guard !tokens.isEmpty else { return nil }

        var best: (city: PrayerCity, score: Int)?
        for city in all {
            let cityTokens = city.name
                .split(whereSeparator: { $0 == " " || $0 == "-" })
                .map { stem(String($0)) }
                .filter { !$0.isEmpty && !["на", "в", "и", "у"].contains($0) }
            let matched = cityTokens.filter { cityToken in
                tokens.contains { queryToken in
                    queryToken == cityToken || queryToken.hasPrefix(cityToken) || cityToken.hasPrefix(queryToken)
                }
            }.count
            guard matched > 0 else { continue }
            if best == nil || matched > best!.score {
                best = (city, matched)
            }
        }
        return best?.city
    }

    private static func stem(_ word: String) -> String {
        let lower = word.lowercased().replacingOccurrences(of: "ё", with: "е")
        let endings = [
            "ою", "ею", "ыми", "ими", "ого", "его", "ому", "ему", "ами", "ями",
            "ах", "ях", "ам", "ям", "ый", "ий", "ой", "ей", "ом", "ем", "ую", "юю",
            "а", "я", "у", "ю", "е", "ы", "и", "о",
        ]
        for ending in endings {
            if lower.hasSuffix(ending), lower.count - ending.count >= 2 {
                return String(lower.dropLast(ending.count))
            }
        }
        return lower
    }
}

@MainActor
@Observable
final class PrayerTimesService {

    static let shared = PrayerTimesService()
    static let defaultCity = PrayerCity.nazran

    // Methods of calculation for aladhan.com.
    private static let method = 1

    private static let prayerKeys: [(key: String, name: String)] = [
        ("Fajr", "Фаджр"),
        ("Dhuhr", "Зухр"),
        ("Asr", "Аср"),
        ("Maghrib", "Магриб"),
        ("Isha", "Иша"),
    ]

    private static let prayerDays = 7
    private static let hadithDays = 6
    private static let defaultHadithSlots: [HadithTimeSlot] = [
        HadithTimeSlot(hour: 10, minute: 0),
        HadithTimeSlot(hour: 14, minute: 30),
        HadithTimeSlot(hour: 19, minute: 30),
    ]
    private static let cachePrefix = "adam.prayers."
    private static let cityKey = "AdamPrayerCity"
    private static let hadithSlotsKey = "AdamHadithTimeSlots"
    private static let favoritesOnlyKey = "AdamHadithsFavoritesOnly"
    private static let prayerEnabledKey = "AdamPrayerNotificationsEnabled"
    private static let fastingRemindersKey = "AdamFastingRemindersEnabled"
    private static let advanceRemindersKey = "AdamAdvancePrayerRemindersEnabled"
    private static let fridayRemindersKey = "AdamFridayPrayerRemindersEnabled"
    private static let kahfRemindersKey = "AdamKahfRemindersEnabled"
    private static let prayerIDPrefix = "prayer-"
    private static let hadithIDPrefix = "hadith-"
    private static let fastingIDPrefix = "fasting-"
    private static let advanceIDPrefix = "advance-"
    private static let fridayIDPrefix = "friday-"
    private static let kahfIDPrefix = "kahf-"
    private static let duaIDPrefix = "dua-"

    /// Выбранный город; по умолчанию Назрань.
    private(set) var city: PrayerCity
    var cityName: String { city.name }
    var timeZone: TimeZone { city.timeZone }

    /// Присылать ли уведомления в момент намаза.
    var prayerNotificationsEnabled: Bool {
        didSet { UserDefaults.standard.set(prayerNotificationsEnabled, forKey: Self.prayerEnabledKey) }
    }

    /// Напоминать ли заранее об ифтаре и сухуре (за 30 минут).
    var fastingRemindersEnabled: Bool {
        didSet { UserDefaults.standard.set(fastingRemindersEnabled, forKey: Self.fastingRemindersKey) }
    }

    /// Напоминать ли заранее о каждом намазе (за 10 минут).
    var advanceRemindersEnabled: Bool {
        didSet { UserDefaults.standard.set(advanceRemindersEnabled, forKey: Self.advanceRemindersKey) }
    }

    /// Напоминать ли о пятничной молитве (в четверг вечером и в пятницу утром).
    var fridayRemindersEnabled: Bool {
        didSet { UserDefaults.standard.set(fridayRemindersEnabled, forKey: Self.fridayRemindersKey) }
    }

    /// Напоминать ли о суре «Аль-Кахф» по пятницам (в четверг вечером и в пятницу утром).
    var kahfRemindersEnabled: Bool {
        didSet { UserDefaults.standard.set(kahfRemindersEnabled, forKey: Self.kahfRemindersKey) }
    }

    /// Время уведомлений с хадисами; по умолчанию три слота.
    private(set) var hadithSlots: [HadithTimeSlot]

    /// Присылать в уведомлениях только избранные хадисы.
    var favoritesOnlyHadiths: Bool {
        didSet { UserDefaults.standard.set(favoritesOnlyHadiths, forKey: Self.favoritesOnlyKey) }
    }

    /// Today's prayer times, shown in the settings screen and on the prayer screen.
    var todayTimes: [PrayerTime] = []
    /// All loaded prayer times: today and the days ahead.
    private(set) var schedule: [PrayerTime] = []
    var status = "Загружаю время намаза…"
    var hadithCount = 0

    private var isRefreshing = false
    private var needsRefresh = false

    private init() {
        if let saved = UserDefaults.standard.string(forKey: Self.cityKey),
           let found = PrayerCity.all.first(where: { $0.id == saved }) {
            city = found
        } else {
            city = Self.defaultCity
        }

        if UserDefaults.standard.object(forKey: Self.prayerEnabledKey) == nil {
            prayerNotificationsEnabled = true
        } else {
            prayerNotificationsEnabled = UserDefaults.standard.bool(forKey: Self.prayerEnabledKey)
        }

        if UserDefaults.standard.object(forKey: Self.fastingRemindersKey) == nil {
            fastingRemindersEnabled = true
        } else {
            fastingRemindersEnabled = UserDefaults.standard.bool(forKey: Self.fastingRemindersKey)
        }

        if UserDefaults.standard.object(forKey: Self.advanceRemindersKey) == nil {
            advanceRemindersEnabled = true
        } else {
            advanceRemindersEnabled = UserDefaults.standard.bool(forKey: Self.advanceRemindersKey)
        }

        if UserDefaults.standard.object(forKey: Self.fridayRemindersKey) == nil {
            fridayRemindersEnabled = true
        } else {
            fridayRemindersEnabled = UserDefaults.standard.bool(forKey: Self.fridayRemindersKey)
        }

        if UserDefaults.standard.object(forKey: Self.kahfRemindersKey) == nil {
            kahfRemindersEnabled = true
        } else {
            kahfRemindersEnabled = UserDefaults.standard.bool(forKey: Self.kahfRemindersKey)
        }

        if let data = UserDefaults.standard.data(forKey: Self.hadithSlotsKey),
           let saved = try? JSONDecoder().decode([HadithTimeSlot].self, from: data) {
            hadithSlots = saved
        } else {
            hadithSlots = Self.defaultHadithSlots
        }

        favoritesOnlyHadiths = UserDefaults.standard.bool(forKey: Self.favoritesOnlyKey)
    }

    // MARK: - Hadith slots

    func addHadithSlot() {
        let used = Set(hadithSlots.map { $0.hour * 60 + $0.minute })
        let free = (0..<24).map { $0 * 60 }.first { !used.contains($0) } ?? 12 * 60
        hadithSlots.append(HadithTimeSlot(hour: free / 60, minute: free % 60))
        saveHadithSlots()
    }

    func removeHadithSlot(_ slot: HadithTimeSlot) {
        hadithSlots.removeAll { $0.id == slot.id }
        saveHadithSlots()
    }

    func updateHadithSlot(_ slot: HadithTimeSlot, hour: Int, minute: Int) {
        guard let index = hadithSlots.firstIndex(where: { $0.id == slot.id }) else { return }
        hadithSlots[index].hour = hour
        hadithSlots[index].minute = minute
        saveHadithSlots()
    }

    private func saveHadithSlots() {
        if let data = try? JSONEncoder().encode(hadithSlots) {
            UserDefaults.standard.set(data, forKey: Self.hadithSlotsKey)
            SettingsSync.shared.push(.hadithSlots)
        }
    }

    // MARK: - City

    /// Запоминает город и перестраивает время намаза и уведомления под него.
    func select(_ newCity: PrayerCity) async {
        guard newCity.id != city.id else { return }
        city = newCity
        UserDefaults.standard.set(newCity.id, forKey: Self.cityKey)
        SettingsSync.shared.push(.prayerCity)
        schedule = []
        todayTimes = []
        status = "Загружаю время намаза…"
        await refresh()
    }

    /// Подхватывает город и время хадисов, пришедшие через iCloud с другого устройства.
    func adoptSyncedSettings() async {
        var changed = false

        if let saved = UserDefaults.standard.string(forKey: Self.cityKey),
           let found = PrayerCity.all.first(where: { $0.id == saved }),
           found.id != city.id {
            city = found
            schedule = []
            todayTimes = []
            status = "Загружаю время намаза…"
            changed = true
        }

        if let data = UserDefaults.standard.data(forKey: Self.hadithSlotsKey),
           let saved = try? JSONDecoder().decode([HadithTimeSlot].self, from: data),
           saved != hadithSlots {
            hadithSlots = saved
            changed = true
        }

        if changed {
            await refresh()
        }
    }

    /// Применяет настройки, восстановленные из файла: город, время хадисов
    /// и переключатели уведомлений. Заново строит расписание уведомлений.
    func applyImportedSettings() async {
        if let saved = UserDefaults.standard.string(forKey: Self.cityKey),
           let found = PrayerCity.all.first(where: { $0.id == saved }),
           found.id != city.id {
            city = found
            schedule = []
            todayTimes = []
            status = "Загружаю время намаза…"
        }

        if let data = UserDefaults.standard.data(forKey: Self.hadithSlotsKey),
           let saved = try? JSONDecoder().decode([HadithTimeSlot].self, from: data) {
            hadithSlots = saved
        }

        let defaults = UserDefaults.standard
        prayerNotificationsEnabled = defaults.object(forKey: Self.prayerEnabledKey) == nil
            ? true : defaults.bool(forKey: Self.prayerEnabledKey)
        fastingRemindersEnabled = defaults.object(forKey: Self.fastingRemindersKey) == nil
            ? true : defaults.bool(forKey: Self.fastingRemindersKey)
        advanceRemindersEnabled = defaults.object(forKey: Self.advanceRemindersKey) == nil
            ? true : defaults.bool(forKey: Self.advanceRemindersKey)
        fridayRemindersEnabled = defaults.object(forKey: Self.fridayRemindersKey) == nil
            ? true : defaults.bool(forKey: Self.fridayRemindersKey)
        kahfRemindersEnabled = defaults.object(forKey: Self.kahfRemindersKey) == nil
            ? true : defaults.bool(forKey: Self.kahfRemindersKey)
        favoritesOnlyHadiths = defaults.bool(forKey: Self.favoritesOnlyKey)

        await refresh()
    }

    // MARK: - Refresh

    func refresh() async {
        if isRefreshing {
            needsRefresh = true
            return
        }
        isRefreshing = true
        repeat {
            needsRefresh = false
            await performRefresh()
        } while needsRefresh
        isRefreshing = false
    }

    private func performRefresh() async {
        NotificationBanner.register()
        UNUserNotificationCenter.current().delegate = NotificationBanner.shared

        let now = Date()
        let activeCity = city
        var days: [CachedDay] = []
        var missing = false

        for month in Self.monthsToLoad(from: now, timeZone: activeCity.timeZone) {
            if let cached = Self.cachedMonth(month, city: activeCity) {
                days.append(contentsOf: cached)
            } else if let fetched = await Self.fetchMonth(month, city: activeCity) {
                Self.saveMonth(fetched, month: month, city: activeCity)
                days.append(contentsOf: fetched)
            } else {
                missing = true
            }
        }

        // Пока грузили, город могли поменять — новый проход подхватит его.
        guard activeCity.id == city.id else { return }

        let all = Self.prayers(from: days, timeZone: activeCity.timeZone)
        schedule = all
        todayTimes = all.filter { Self.isSameDay($0.date, now, timeZone: activeCity.timeZone) }
        let allHadiths = HadithStore.load()
        hadithCount = allHadiths.count

        // Для уведомлений: только избранные, если включён переключатель
        // и избранное не пустое; иначе — все хадисы.
        var notifHadiths = allHadiths
        if favoritesOnlyHadiths {
            let favorites = FavoritesStore.shared.favorites
            let chosen = allHadiths.filter { favorites.contains($0) }
            if !chosen.isEmpty {
                notifHadiths = chosen
            }
        }

        // Виджет на домашнем экране: расписание намаза и хадис дня.
        WidgetBridge.update(
            prayers: Array(all.filter { $0.date > now }),
            hadith: HadithStore.hadithOfTheDay(),
            city: activeCity.name
        )

        await scheduleNotifications(prayers: all.filter { $0.date > now }, hadiths: notifHadiths, now: now, city: activeCity)

        if todayTimes.isEmpty {
            status = missing ? "Не удалось загрузить время намаза. Проверьте интернет." : "Время намаза пока не загружено."
        } else {
            status = "Время намаза на сегодня загружено."
        }
    }

    /// The first prayer after the given moment: today or in the days ahead.
    func nextPrayer(after date: Date = Date()) -> PrayerTime? {
        schedule.first { $0.date > date }
    }

    /// Следующий намаз с данным ключом (например, Fajr или Maghrib) после момента.
    func nextPrayer(key: String, after date: Date = Date()) -> PrayerTime? {
        schedule.first { $0.key == key && $0.date > date }
    }

    /// Намаз с данным ключом на сегодня для выбранного города.
    func todayPrayer(key: String) -> PrayerTime? {
        todayTimes.first { $0.key == key }
    }

    /// Времена намаза для другого города: сегодня, завтра и ближайший намаз.
    /// Выбранный в настройках город при этом не меняется.
    func namedTimes(for other: PrayerCity) async -> (today: [PrayerTime], tomorrow: [PrayerTime], next: PrayerTime?) {
        let now = Date()
        var days: [CachedDay] = []
        for month in Self.monthsToLoad(from: now, timeZone: other.timeZone) {
            if let cached = Self.cachedMonth(month, city: other) {
                days.append(contentsOf: cached)
            } else if let fetched = await Self.fetchMonth(month, city: other) {
                Self.saveMonth(fetched, month: month, city: other)
                days.append(contentsOf: fetched)
            }
        }

        let all = Self.prayers(from: days, timeZone: other.timeZone)
        let today = all.filter { Self.isSameDay($0.date, now, timeZone: other.timeZone) }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = other.timeZone
        let tomorrowDate = calendar.date(byAdding: .day, value: 1, to: now) ?? now
        let tomorrow = all.filter { Self.isSameDay($0.date, tomorrowDate, timeZone: other.timeZone) }

        let next = all.first { $0.date > now }
        return (today, tomorrow, next)
    }

    /// Времена намаза на завтра для выбранного города.
    var tomorrowTimes: [PrayerTime] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = city.timeZone
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date()) else { return [] }
        return schedule.filter { calendar.isDate($0.date, inSameDayAs: tomorrow) }
    }

    // MARK: - Notifications

    private func scheduleNotifications(prayers: [PrayerTime], hadiths: [String], now: Date, city: PrayerCity) async {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false

        let pending = await center.pendingNotificationRequests()
        let stale = pending.map(\.identifier).filter {
            $0.hasPrefix(Self.prayerIDPrefix) || $0.hasPrefix(Self.hadithIDPrefix) || $0.hasPrefix(Self.fastingIDPrefix) || $0.hasPrefix(Self.advanceIDPrefix) || $0.hasPrefix(Self.fridayIDPrefix) || $0.hasPrefix(Self.kahfIDPrefix) || $0.hasPrefix(Self.duaIDPrefix)
        }
        center.removePendingNotificationRequests(withIdentifiers: stale)

        guard granted else { return }

        let timeZone = city.timeZone
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        // Звук азана для уведомлений о намазе.
        let adhanEnabled = AdhanPlayer.shared.isEnabled
        let duaAfterAdhan = adhanEnabled && AdhanPlayer.shared.isDuaEnabled
        if adhanEnabled {
            AdhanPlayer.shared.prepareSound()
        }
        if duaAfterAdhan {
            AdhanPlayer.shared.prepareDuaSound()
        }

        // Adhan reminders for the next week.
        let horizon = calendar.date(byAdding: .day, value: Self.prayerDays, to: now) ?? now
        var prayerNotifications = 0
        var duaNotifications = 0
        if prayerNotificationsEnabled {
            for prayer in prayers where prayer.date <= horizon {
                let content = UNMutableNotificationContent()
                content.title = Talk.say("Настало время намаза", "It's time for prayer")
                content.body = Talk.say(
                    "Время намаза «\(prayer.name)» — \(city.name).",
                    "Time for «\(prayer.name)» prayer — \(city.name)."
                )
                content.sound = adhanEnabled
                    ? UNNotificationSound(named: UNNotificationSoundName(AdhanPlayer.soundFileName))
                    : .default

                var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: prayer.date)
                components.timeZone = timeZone
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                let request = UNNotificationRequest(
                    identifier: "\(Self.prayerIDPrefix)\(prayer.key)-\(Int(prayer.date.timeIntervalSince1970))",
                    content: content,
                    trigger: trigger
                )
                try? await center.add(request)
                prayerNotifications += 1

                // Дуа после азана: через полторы секунды после конца звука азана.
                if duaAfterAdhan {
                    let duaDelay = AdhanPlayer.adhanDurationSeconds + 1.5
                    let duaDate = prayer.date.addingTimeInterval(duaDelay)
                    guard duaDate > now else { continue }

                    let duaContent = UNMutableNotificationContent()
                    duaContent.title = Talk.say("Дуа после азана", "Dua after adhan")
                    duaContent.body = Talk.say(
                        "Дуа после намаза «\(prayer.name)» — \(city.name).",
                        "Dua after the «\(prayer.name)» prayer — \(city.name)."
                    )
                    duaContent.sound = UNNotificationSound(named: UNNotificationSoundName(AdhanPlayer.duaSoundFileName))

                    var duaComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: duaDate)
                    duaComponents.timeZone = timeZone
                    let duaTrigger = UNCalendarNotificationTrigger(dateMatching: duaComponents, repeats: false)
                    let duaRequest = UNNotificationRequest(
                        identifier: "\(Self.duaIDPrefix)\(prayer.key)-\(Int(prayer.date.timeIntervalSince1970))",
                        content: duaContent,
                        trigger: duaTrigger
                    )
                    try? await center.add(duaRequest)
                    duaNotifications += 1
                }
            }
        }

        // Напоминания об ифтаре и сухуре за 30 минут до Магриба и Фаджра.
        var fastingReminders = 0
        if fastingRemindersEnabled {
            let leadTime: TimeInterval = 30 * 60
            for prayer in prayers where prayer.key == "Maghrib" || prayer.key == "Fajr" {
                let reminderDate = prayer.date.addingTimeInterval(-leadTime)
                guard reminderDate > now else { continue }

                let isIftar = prayer.key == "Maghrib"
                let time = Self.clockText(prayer.date, timeZone: timeZone)

                let content = UNMutableNotificationContent()
                content.title = Talk.say(
                    isIftar ? "Через 30 минут ифтар" : "Через 30 минут сухур",
                    isIftar ? "Iftar in 30 minutes" : "Suhur in 30 minutes"
                )
                content.body = Talk.say(
                    "\(prayer.name) в \(time) — \(city.name).",
                    "\(prayer.name) at \(time) — \(city.name)."
                )
                content.sound = .default

                var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminderDate)
                components.timeZone = timeZone
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                let request = UNNotificationRequest(
                    identifier: "\(Self.fastingIDPrefix)\(prayer.key)-\(Int(prayer.date.timeIntervalSince1970))",
                    content: content,
                    trigger: trigger
                )
                try? await center.add(request)
                fastingReminders += 1
            }
        }

        // Напоминания о каждом намазе за 10 минут до его начала.
        var advanceReminders = 0
        if advanceRemindersEnabled {
            let leadTime: TimeInterval = 10 * 60
            for prayer in prayers where prayer.date <= horizon {
                let reminderDate = prayer.date.addingTimeInterval(-leadTime)
                guard reminderDate > now else { continue }

                let time = Self.clockText(prayer.date, timeZone: timeZone)

                let content = UNMutableNotificationContent()
                content.title = Talk.say(
                    "Через 10 минут намаз «\(prayer.name)»",
                    "\(prayer.name) prayer in 10 minutes"
                )
                content.body = Talk.say(
                    "В \(time) — \(city.name).",
                    "At \(time) — \(city.name)."
                )
                content.sound = .default

                var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminderDate)
                components.timeZone = timeZone
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                let request = UNNotificationRequest(
                    identifier: "\(Self.advanceIDPrefix)\(prayer.key)-\(Int(prayer.date.timeIntervalSince1970))",
                    content: content,
                    trigger: trigger
                )
                try? await center.add(request)
                advanceReminders += 1
            }
        }

        // Напоминания о пятничной молитве: в четверг вечером и в пятницу утром.
        var fridayReminders = 0
        if fridayRemindersEnabled {
            let fridayHorizon = calendar.date(byAdding: .day, value: 8, to: now) ?? horizon
            for prayer in prayers where prayer.key == "Dhuhr" && prayer.date <= fridayHorizon {
                let weekday = calendar.component(.weekday, from: prayer.date)
                guard weekday == 6 else { continue } // пятница

                let time = Self.clockText(prayer.date, timeZone: timeZone)

                // Четверг вечером — накануне.
                if let thursday = calendar.date(byAdding: .day, value: -1, to: prayer.date) {
                    var components = calendar.dateComponents([.year, .month, .day], from: thursday)
                    components.hour = 19
                    components.minute = 0
                    components.second = 0
                    components.timeZone = timeZone
                    if let date = calendar.date(from: components), date > now {
                        let content = UNMutableNotificationContent()
                        content.title = Talk.say(
                            "Завтра пятничная молитва",
                            "Jumu'ah tomorrow"
                        )
                        content.body = Talk.say(
                            "Джума в \(time) — \(city.name).",
                            "Jumu'ah at \(time) — \(city.name)."
                        )
                        content.sound = .default
                        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                        let request = UNNotificationRequest(
                            identifier: "\(Self.fridayIDPrefix)thu-\(Int(prayer.date.timeIntervalSince1970))",
                            content: content,
                            trigger: trigger
                        )
                        try? await center.add(request)
                        fridayReminders += 1
                    }
                }

                // Пятница утром.
                var components = calendar.dateComponents([.year, .month, .day], from: prayer.date)
                components.hour = 8
                components.minute = 0
                components.second = 0
                components.timeZone = timeZone
                if let date = calendar.date(from: components), date > now {
                    let content = UNMutableNotificationContent()
                    content.title = Talk.say(
                        "Сегодня пятничная молитва",
                        "Jumu'ah today"
                    )
                    content.body = Talk.say(
                        "Джума в \(time) — \(city.name).",
                        "Jumu'ah at \(time) — \(city.name)."
                    )
                    content.sound = .default
                    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                    let request = UNNotificationRequest(
                        identifier: "\(Self.fridayIDPrefix)fri-\(Int(prayer.date.timeIntervalSince1970))",
                        content: content,
                        trigger: trigger
                    )
                    try? await center.add(request)
                    fridayReminders += 1
                }

                // Пятница утром — хадис о салавате и салаваты.
                var salawatComponents = calendar.dateComponents([.year, .month, .day], from: prayer.date)
                salawatComponents.hour = 9
                salawatComponents.minute = 0
                salawatComponents.second = 0
                salawatComponents.timeZone = timeZone
                if let date = calendar.date(from: salawatComponents), date > now {
                    let content = UNMutableNotificationContent()
                    content.title = Talk.say(
                        "Пятница — салават Пророку",
                        "Friday — salawat upon the Prophet"
                    )
                    content.body = Talk.say(
                        "«Поистине, один из лучших ваших дней — это пятница… так увеличьте же салаваты на меня в этот день, ибо ваши салаваты доходят до меня» (Абу Дауд, 1047; Ибн Маджа, 1085).\n\nСалават: «Аллахумма салли 'аля Мухаммад ва 'аля али Мухаммад» — «О Аллах! Благослови Мухаммада и род Мухаммада».",
                        "«Indeed, one of the best of your days is Friday… so increase salawat upon me on this day, for your salawat reach me» (Abu Dawud 1047; Ibn Majah 1085).\n\nSalawat: «Allahumma salli 'ala Muhammad wa 'ala ali Muhammad»."
                    )
                    content.sound = .default
                    let trigger = UNCalendarNotificationTrigger(dateMatching: salawatComponents, repeats: false)
                    let request = UNNotificationRequest(
                        identifier: "\(Self.fridayIDPrefix)salawat-\(Int(prayer.date.timeIntervalSince1970))",
                        content: content,
                        trigger: trigger
                    )
                    try? await center.add(request)
                    fridayReminders += 1
                }

                // Пятница в 13:00 — «Пусть Аллах примет ваш намаз!»
                var acceptComponents = calendar.dateComponents([.year, .month, .day], from: prayer.date)
                acceptComponents.hour = 13
                acceptComponents.minute = 0
                acceptComponents.second = 0
                acceptComponents.timeZone = timeZone
                if let date = calendar.date(from: acceptComponents), date > now {
                    let content = UNMutableNotificationContent()
                    content.title = "🤲 Пусть Аллах примет ваш намаз!"
                    content.body = Talk.say(
                        "Пятничная молитва — Джума в \(time) — \(city.name). Сегодня лучший день для суры «Аль-Кахф» и салаватов.",
                        "Jumu'ah at \(time) — \(city.name). May Allah accept your prayer!"
                    )
                    content.sound = .default
                    let trigger = UNCalendarNotificationTrigger(dateMatching: acceptComponents, repeats: false)
                    let request = UNNotificationRequest(
                        identifier: "\(Self.fridayIDPrefix)accept-\(Int(prayer.date.timeIntervalSince1970))",
                        content: content,
                        trigger: trigger
                    )
                    try? await center.add(request)
                    fridayReminders += 1
                }
            }
        }

        // Напоминание о суре «Аль-Кахф» по пятницам: в четверг вечером
        // и в пятницу утром приходит приглашение прочитать суру.
        var kahfReminders = 0
        if kahfRemindersEnabled {
            let fridayHorizon = calendar.date(byAdding: .day, value: 8, to: now) ?? horizon
            for prayer in prayers where prayer.key == "Dhuhr" && prayer.date <= fridayHorizon {
                let weekday = calendar.component(.weekday, from: prayer.date)
                guard weekday == 6 else { continue } // пятница

                // Четверг вечером — накануне.
                if let thursday = calendar.date(byAdding: .day, value: -1, to: prayer.date) {
                    var components = calendar.dateComponents([.year, .month, .day], from: thursday)
                    components.hour = 19
                    components.minute = 0
                    components.second = 0
                    components.timeZone = timeZone
                    if let date = calendar.date(from: components), date > now {
                        let content = UNMutableNotificationContent()
                        content.title = Talk.say(
                            "Завтра пятница — сура «Аль-Кахф»",
                            "Tomorrow is Friday — Surah Al-Kahf"
                        )
                        content.body = Talk.say(
                            "С вечера четверга до вечера пятницы лучше всего прочитать суру «Аль-Кахф» (Пещера, 18-я сура Корана).",
                            "From Thursday evening to Friday evening is the best time to read Surah Al-Kahf (the 18th surah of the Quran)."
                        )
                        content.sound = .default
                        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                        let request = UNNotificationRequest(
                            identifier: "\(Self.kahfIDPrefix)thu-\(Int(prayer.date.timeIntervalSince1970))",
                            content: content,
                            trigger: trigger
                        )
                        try? await center.add(request)
                        kahfReminders += 1
                    }
                }

                // Пятница утром.
                var components = calendar.dateComponents([.year, .month, .day], from: prayer.date)
                components.hour = 9
                components.minute = 0
                components.second = 0
                components.timeZone = timeZone
                if let date = calendar.date(from: components), date > now {
                    let content = UNMutableNotificationContent()
                    content.title = Talk.say(
                        "Сегодня пятница — сура «Аль-Кахф»",
                        "Today is Friday — Surah Al-Kahf"
                    )
                    content.body = Talk.say(
                        "Сегодня лучше всего прочитать суру «Аль-Кахф» (Пещера, 18-я сура Корана).\n\n«Кто прочитает суру «Аль-Кахф» в пятницу, для того будет свет между двумя пятницами».",
                        "Today is the best day to read Surah Al-Kahf (the 18th surah of the Quran).\n\n«Whoever reads Surah Al-Kahf on Friday will have light between the two Fridays»."
                    )
                    content.sound = .default
                    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                    let request = UNNotificationRequest(
                        identifier: "\(Self.kahfIDPrefix)fri-\(Int(prayer.date.timeIntervalSince1970))",
                        content: content,
                        trigger: trigger
                    )
                    try? await center.add(request)
                    kahfReminders += 1
                }
            }
        }

        // Hadiths a few times a day, different ones on each run.
        guard !hadiths.isEmpty, !hadithSlots.isEmpty else { return }

        // iOS хранит не больше 64 уведомлений приложения — оставляем место
        // для хадисов и подстраиваем число дней под количество слотов.
        let budget = max(0, 58 - prayerNotifications - duaNotifications - fastingReminders - advanceReminders - fridayReminders - kahfReminders)
        let hadithDays = min(Self.hadithDays, max(0, budget / hadithSlots.count))
        guard hadithDays > 0 else { return }

        let dayNumber = calendar.ordinality(of: .day, in: .year, for: now) ?? 0
        var index = (dayNumber * hadithSlots.count) % hadiths.count

        for offset in 0..<hadithDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
            for slot in hadithSlots {
                var components = calendar.dateComponents([.year, .month, .day], from: day)
                components.hour = slot.hour
                components.minute = slot.minute
                components.second = 0
                components.timeZone = timeZone
                guard let date = calendar.date(from: components), date > now else { continue }

                let content = UNMutableNotificationContent()
                content.title = Talk.say("Хадис из «Сахих аль-Бухари»", "Hadith from Sahih al-Bukhari")
                content.body = hadiths[index % hadiths.count]
                content.sound = .default
                content.categoryIdentifier = NotificationBanner.hadithCategoryID
                index += 1

                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                let request = UNNotificationRequest(
                    identifier: "\(Self.hadithIDPrefix)\(Int(date.timeIntervalSince1970))",
                    content: content,
                    trigger: trigger
                )
                try? await center.add(request)
            }
        }
    }

    private static func clockText(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.timeZone = timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    // MARK: - Months and cache

    private struct MonthKey: Hashable {
        let year: Int
        let month: Int
    }

    private struct CachedDay: Codable {
        let date: String
        let times: [String: String]
    }

    private static func monthsToLoad(from now: Date, timeZone: TimeZone) -> [MonthKey] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let future = calendar.date(byAdding: .day, value: prayerDays + 2, to: now) ?? now

        var keys: [MonthKey] = []
        for date in [now, future] {
            let components = calendar.dateComponents([.year, .month], from: date)
            let key = MonthKey(year: components.year ?? 2025, month: components.month ?? 1)
            if !keys.contains(key) {
                keys.append(key)
            }
        }
        return keys
    }

    private static func cacheKey(_ month: MonthKey, city: PrayerCity) -> String {
        "\(cachePrefix)\(city.id).\(month.year)-\(month.month)"
    }

    private static func cachedMonth(_ month: MonthKey, city: PrayerCity) -> [CachedDay]? {
        guard let data = UserDefaults.standard.data(forKey: cacheKey(month, city: city)) else { return nil }
        return try? JSONDecoder().decode([CachedDay].self, from: data)
    }

    private static func saveMonth(_ days: [CachedDay], month: MonthKey, city: PrayerCity) {
        guard let data = try? JSONEncoder().encode(days) else { return }
        UserDefaults.standard.set(data, forKey: cacheKey(month, city: city))
    }

    // MARK: - aladhan.com

    private static func fetchMonth(_ month: MonthKey, city: PrayerCity) async -> [CachedDay]? {
        var components = URLComponents(string: "https://api.aladhan.com/v1/calendar")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(city.latitude)),
            URLQueryItem(name: "longitude", value: String(city.longitude)),
            URLQueryItem(name: "method", value: String(method)),
            URLQueryItem(name: "month", value: String(month.month)),
            URLQueryItem(name: "year", value: String(month.year)),
        ]
        guard let url = components?.url else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let decoded = try? JSONDecoder().decode(CalendarResponse.self, from: data) else {
            return nil
        }

        var days: [CachedDay] = []
        for day in decoded.data {
            let rawTimes: [String: String?] = [
                "Fajr": day.timings.Fajr,
                "Dhuhr": day.timings.Dhuhr,
                "Asr": day.timings.Asr,
                "Maghrib": day.timings.Maghrib,
                "Isha": day.timings.Isha,
            ]
            var times: [String: String] = [:]
            for (key, raw) in rawTimes {
                if let raw, let clean = cleanTiming(raw) {
                    times[key] = clean
                }
            }
            if !times.isEmpty {
                days.append(CachedDay(date: day.date.gregorian.date, times: times))
            }
        }
        return days.isEmpty ? nil : days
    }

    private struct CalendarResponse: Decodable {
        struct Day: Decodable {
            let timings: Timings
            let date: DateInfo
        }
        struct Timings: Decodable {
            let Fajr: String?
            let Dhuhr: String?
            let Asr: String?
            let Maghrib: String?
            let Isha: String?
        }
        struct DateInfo: Decodable {
            let gregorian: Gregorian
        }
        struct Gregorian: Decodable {
            let date: String
        }
        let data: [Day]
    }

    private static func cleanTiming(_ raw: String) -> String? {
        guard let first = raw.split(whereSeparator: { $0 == " " || $0 == "(" }).first else { return nil }
        let text = String(first)
        let parts = text.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]),
              (0...23).contains(hour),
              (0...59).contains(minute) else {
            return nil
        }
        return text
    }

    // MARK: - Times

    private static func prayers(from days: [CachedDay], timeZone: TimeZone) -> [PrayerTime] {
        var result: [PrayerTime] = []
        for day in days {
            for prayer in prayerKeys {
                guard let raw = day.times[prayer.key],
                      let date = date(from: day.date, time: raw, timeZone: timeZone) else { continue }
                result.append(PrayerTime(key: prayer.key, name: prayer.name, date: date))
            }
        }
        return result.sorted { $0.date < $1.date }
    }

    private static func date(from day: String, time: String, timeZone: TimeZone) -> Date? {
        let dayParts = day.split(separator: "-").compactMap { Int($0) }
        let timeParts = time.split(separator: ":").compactMap { Int($0) }
        guard dayParts.count == 3, timeParts.count == 2 else { return nil }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        var components = DateComponents()
        components.year = dayParts[2]
        components.month = dayParts[1]
        components.day = dayParts[0]
        components.hour = timeParts[0]
        components.minute = timeParts[1]
        components.second = 0
        components.timeZone = timeZone
        return calendar.date(from: components)
    }

    private static func isSameDay(_ first: Date, _ second: Date, timeZone: TimeZone) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.isDate(first, inSameDayAs: second)
    }
}

// MARK: - Hadiths of Sahih al-Bukhari

@MainActor
enum HadithStore {

    private static var cache: [String]?

    static func load() -> [String] {
        if let cache {
            return cache
        }

        var result: [String] = []
        if let url = Bundle.main.url(forResource: "bukhari_hadiths", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let list = try? JSONDecoder().decode([String].self, from: data) {
            result = list
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }
        if result.isEmpty {
            result = fallback
        }
        cache = result
        return result
    }

    private static let fallback: [String] = [
        "Поистине, дела оцениваются по намерениям, и каждому человеку достанется лишь то, что он намеревался обрести.",
        "Никто из вас по-настоящему не уверует, пока не полюбит для своего брата того же, что любит для себя.",
        "Кто уверовал в Аллаха и в Последний день, пусть говорит благое или молчит.",
    ]

    /// One hadith for the whole day, the same all day long.
    static func hadithOfTheDay(for date: Date = Date()) -> String? {
        let list = load()
        guard !list.isEmpty else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Moscow") ?? .current
        let day = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        return list[day % list.count]
    }
}

/// Shows the banners even when Яхья открыт на экране, и обрабатывает
/// действия уведомления с хадисом: «В избранное» и «Открыть Яхью».
final class NotificationBanner: NSObject, UNUserNotificationCenterDelegate {

    static let shared = NotificationBanner()

    static let hadithCategoryID = "ADAM_HADITH"
    static let favoriteActionID = "ADAM_HADITH_FAVORITE"
    static let openActionID = "ADAM_HADITH_OPEN"

    private override init() {
        super.init()
        Self.register()
    }

    static func register() {
        let favorite = UNNotificationAction(
            identifier: favoriteActionID,
            title: Talk.say("В избранное", "Add to favorites"),
            options: []
        )
        let open = UNNotificationAction(
            identifier: openActionID,
            title: Talk.say("Открыть Яхью", "Open Yahya"),
            options: [.foreground]
        )
        let category = UNNotificationCategory(
            identifier: hadithCategoryID,
            actions: [favorite, open],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        guard response.actionIdentifier == Self.favoriteActionID else {
            completionHandler()
            return
        }

        // «В избранное» из уведомления: хадис из текста уведомления
        // сразу отмечается в памяти телефона, приложение не открывается.
        let hadith = response.notification.request.content.body
        Task { @MainActor in
            if !hadith.isEmpty {
                FavoritesStore.shared.add(hadith)
            }
            completionHandler()
        }
    }
}
