//
//  QiblaScreenView.swift
//  Jarvis
//
//  Экран «Кибла»: компас, направление на Каабу и центральная мечеть выбранного города.
//

import SwiftUI
import Combine
import CoreLocation
import UIKit

struct CentralMosqueInfo {
    let name: String
    let address: String
    var city: String = ""
}

enum QiblaInfo {

    static let mosques: [String: [CentralMosqueInfo]] = [
        "nazran": [
            CentralMosqueInfo(
                name: "Центральная соборная мечеть им. Магомед-Басира Оздоева",
                address: "Ингушская ул., 18"
            ),
            CentralMosqueInfo(
                name: "Соборная мечеть им. Дени-Шейха Арсанова",
                address: "Центральный административный округ"
            ),
            CentralMosqueInfo(name: "Соборная мечеть", address: "ул. Д. Могушкова, 37"),
            CentralMosqueInfo(name: "Мечеть им. Магомеда Хаджи Костоева", address: "ул. 1-я линия"),
            CentralMosqueInfo(name: "Мечеть", address: "ул. Магистральная, 3а"),
        ],
        "magas": [
            CentralMosqueInfo(
                name: "Соборная мечеть «Сердце Кавказа»",
                address: "ул. Мочко Базоркина, 10а (21-й микрорайон)"
            ),
            CentralMosqueInfo(name: "Мечеть", address: "ул. Кайсына Кулиева, 11"),
        ],
        "karabulak": [
            CentralMosqueInfo(name: "Центральная мечеть", address: "ул. Зязикова, 38А"),
            CentralMosqueInfo(name: "Мечеть им. Магомеда-хаджи Тимурзиева", address: "1-й микрорайон"),
            CentralMosqueInfo(name: "Мечеть", address: "ул. Х. Сампиева, 1А"),
            CentralMosqueInfo(name: "Мечеть", address: "ул. Градусова, 179А"),
            CentralMosqueInfo(name: "Мечеть", address: "ул. Саида Чахкиева, 5"),
        ],
        "sunzha": [
            CentralMosqueInfo(name: "Центральная мечеть", address: "ул. Дружбы, 1А"),
            CentralMosqueInfo(name: "Мечеть им. Кунта-Хаджи Кишиева", address: "ул. Победы"),
            CentralMosqueInfo(name: "Мечеть", address: "2-й Зелёный пер., 9"),
            CentralMosqueInfo(name: "Мечеть", address: "ул. Горбачёва, 14"),
            CentralMosqueInfo(name: "Мечеть", address: "ул. Суворова, 48"),
        ],
        "malgobek": [
            CentralMosqueInfo(
                name: "Центральная соборная мечеть им. Пророка Мухаммада",
                address: "ул. Коригова, 06"
            ),
            CentralMosqueInfo(name: "Мечеть", address: "Гвардейская ул."),
            CentralMosqueInfo(name: "Мечеть", address: "ул. Нурадилова, 78"),
            CentralMosqueInfo(name: "Мечеть", address: "ул. М.А. Оздоева, 46Г"),
        ],
        "grozny": [
            CentralMosqueInfo(
                name: "Мечеть «Сердце Чечни» им. Ахмата Кадырова",
                address: "проспект Хусейна Исаева, 90"
            ),
            CentralMosqueInfo(name: "Мечеть им. Дени-шейха Арсанова", address: "Таманская ул., пос. Черноречье"),
            CentralMosqueInfo(name: "Мечеть", address: "ул. Жуковского, 14"),
            CentralMosqueInfo(name: "Мечеть", address: "Краснофлотская ул., 1а"),
            CentralMosqueInfo(name: "Мечеть", address: "Одесская ул., 61"),
        ],
        "makhachkala": [
            CentralMosqueInfo(name: "Центральная Джума-мечеть", address: "проспект Имама Шамиля, 31А"),
        ],
        "nalchik": [
            CentralMosqueInfo(name: "Республиканская соборная мечеть", address: "проспект Шогенцукова, 41"),
        ],
        "vladikavkaz": [
            CentralMosqueInfo(name: "Суннитская мечеть (мечеть Мухтарова)", address: "ул. Коцоева, 62"),
        ],
        "moscow": [
            CentralMosqueInfo(name: "Московская соборная мечеть", address: "Выползов пер., 7"),
            CentralMosqueInfo(name: "Историческая мечеть", address: "Большая Татарская ул., 28, стр. 2"),
            CentralMosqueInfo(name: "Мемориальная мечеть на Поклонной горе", address: "Минская ул., 2Б"),
            CentralMosqueInfo(name: "Мечеть «Ярдям»", address: "ул. Хачатуряна, 8, к. 2"),
            CentralMosqueInfo(name: "Мечеть «Аль-Кяусар»", address: "ул. Ясеневая, 48"),
        ],
        "spb": [
            CentralMosqueInfo(name: "Санкт-Петербургская соборная мечеть", address: "Кронверкский проспект, 7"),
        ],
        "kazan": [
            CentralMosqueInfo(name: "Мечеть Кул-Шариф", address: "территория Кремля, 13"),
            CentralMosqueInfo(name: "Мечеть Аль-Марджани", address: "ул. Каюма Насыри, 17"),
            CentralMosqueInfo(name: "Закабанная мечеть", address: "ул. Хади Такташа, 26"),
            CentralMosqueInfo(name: "Апанаевская мечеть", address: "ул. Каюма Насыри, 27/29"),
            CentralMosqueInfo(name: "Азимовская мечеть", address: "ул. Фаткуллина, 15"),
            CentralMosqueInfo(name: "Мечеть «Ярдэм»", address: "ул. Серова, 4а"),
            CentralMosqueInfo(name: "Мечеть «Гаиля»", address: "ул. Джаудата Файзи, 2"),
        ],
        "ufa": [
            CentralMosqueInfo(name: "Мечеть-медресе «Ляля-Тюльпан»", address: "ул. Комарова, 5"),
        ],
        "ekaterinburg": [
            CentralMosqueInfo(name: "Соборная мечеть «Мавлид»", address: "Воронежский пер., 34"),
        ],
        "novosibirsk": [
            CentralMosqueInfo(name: "Соборная мечеть", address: "ул. Красина, 58/1"),
        ],
        "tyumen": [
            CentralMosqueInfo(
                name: "Тюменская соборная мечеть им. Умара ибн аль-Хаттаба",
                address: "ул. Жданова, 9"
            ),
        ],
    ]

    static func mosques(for cityId: String) -> [CentralMosqueInfo] {
        mosques[cityId] ?? []
    }

    static func bearing(latitude: Double, longitude: Double) -> Double {
        let kaabaLat = 21.4225 * .pi / 180.0
        let kaabaLon = 39.8262
        let lat1 = latitude * .pi / 180.0
        let dLon = (kaabaLon - longitude) * .pi / 180.0
        let y = sin(dLon) * cos(kaabaLat)
        let x = cos(lat1) * sin(kaabaLat) - sin(lat1) * cos(kaabaLat) * cos(dLon)
        let degrees = atan2(y, x) * 180.0 / .pi
        return (degrees + 360.0).truncatingRemainder(dividingBy: 360.0)
    }

    static func mosque(for cityId: String) -> CentralMosqueInfo? {
        mosques[cityId]?.first
    }
}

@MainActor
final class HeadingManager: NSObject, ObservableObject, CLLocationManagerDelegate {

    @Published var heading: Double?
    @Published var location: CLLocation?

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.headingFilter = 1
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func start() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingHeading()
        manager.stopUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        heading = value
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        location = locations.last
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
        manager.startUpdatingLocation()
    }
}

struct QiblaScreenView: View {

    @Environment(\.dismiss) private var dismiss
    @StateObject private var headingManager = HeadingManager()
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue
    @AppStorage("qiblaCalibration") private var calibration: Double = 0
    @State private var selectedMosqueKey = ""
    @State private var showMosquePicker = false
    @State private var customMosques: [CentralMosqueInfo] = []
    @State private var sharedMosques: [CentralMosqueInfo] = []
    @State private var cachedBuiltIn: [CentralMosqueInfo] = []
    @State private var showAddMosque = false
    @State private var newMosqueCity = ""
    @State private var newMosqueName = ""
    @State private var newMosqueAddress = ""

    let city: PrayerCity

    private var builtInList: [CentralMosqueInfo] {
        cachedBuiltIn.isEmpty ? QiblaInfo.mosques(for: city.id) : cachedBuiltIn
    }

    private var mosques: [CentralMosqueInfo] {
        MosqueStore.sorted(builtInList + sharedMosques + customMosques, cityName: city.name)
    }

    private var selectionKey: String {
        "qiblaMosqueName_\(city.id)"
    }

    private func mosqueKey(_ mosque: CentralMosqueInfo) -> String {
        mosque.name + "|" + mosque.address
    }

    private var safeMosqueIndex: Int {
        guard !mosques.isEmpty else { return 0 }
        if let match = mosques.firstIndex(where: { mosqueKey($0) == selectedMosqueKey }) {
            return match
        }
        if selectedMosqueKey.isEmpty {
            let legacy = UserDefaults.standard.integer(forKey: "qiblaMosque_\(city.id)")
            return min(max(legacy, 0), mosques.count - 1)
        }
        return 0
    }

    private var selectedMosque: CentralMosqueInfo? {
        guard !mosques.isEmpty else { return nil }
        return mosques[safeMosqueIndex]
    }

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    private var qibla: Double {
        if let coord = headingManager.location?.coordinate {
            return QiblaInfo.bearing(latitude: coord.latitude, longitude: coord.longitude)
        }
        return QiblaInfo.bearing(latitude: city.latitude, longitude: city.longitude)
    }

    private var rawHeading: Double {
        headingManager.heading ?? 0
    }

    private var calibratedHeading: Double {
        normalize(rawHeading - calibration)
    }

    private func normalize(_ value: Double) -> Double {
        var result = value.truncatingRemainder(dividingBy: 360)
        if result > 180 { result -= 360 }
        if result < -180 { result += 360 }
        return result
    }

    private struct MapOption {
        let title: String
        let url: URL
    }

    private func routeQuery(city: PrayerCity, mosque: CentralMosqueInfo) -> String {
        let cityName = mosque.city.isEmpty ? city.name : mosque.city
        return [mosque.name, mosque.address, cityName]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

    private func mapOptions(city: PrayerCity, mosque: CentralMosqueInfo) -> [MapOption] {
        let query = routeQuery(city: city, mosque: mosque)
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=?#")
        let encoded = query.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
        var options: [MapOption] = []
        if let url = URL(string: "https://maps.apple.com/?daddr=\(encoded)&dirflg=d") {
            options.append(MapOption(title: "Карты Apple", url: url))
        }
        let hasYandex = UIApplication.shared.canOpenURL(URL(string: "yandexnavi://")!)
            || UIApplication.shared.canOpenURL(URL(string: "yandexmaps://")!)
        if hasYandex, let url = URL(string: "https://yandex.ru/maps/?rtext=~\(encoded)&rtt=auto") {
            options.append(MapOption(title: "Яндекс Навигатор", url: url))
        }
        if UIApplication.shared.canOpenURL(URL(string: "comgooglemaps://")!),
           let url = URL(string: "comgooglemaps://?daddr=\(encoded)&directionsmode=driving") {
            options.append(MapOption(title: "Google Карты", url: url))
        }
        return options
    }

    private func openRoute(city: PrayerCity, mosque: CentralMosqueInfo) {
        let options = mapOptions(city: city, mosque: mosque)
        guard let first = options.first else { return }
        if options.count == 1 {
            UIApplication.shared.open(first.url)
            return
        }
        let alert = UIAlertController(
            title: t("Открыть маршрут в…", "Бағытты ашу…", "Yoʻnalishni ochish…"),
            message: nil,
            preferredStyle: .actionSheet
        )
        for option in options {
            alert.addAction(UIAlertAction(title: option.title, style: .default) { _ in
                UIApplication.shared.open(option.url)
            })
        }
        alert.addAction(UIAlertAction(title: t("Отмена", "Бас тарту", "Bekor qilish"), style: .cancel))
        guard let controller = topViewController() else { return }
        if let popover = alert.popoverPresentationController {
            popover.sourceView = controller.view
            popover.sourceRect = CGRect(
                x: controller.view.bounds.midX,
                y: controller.view.bounds.midY,
                width: 1,
                height: 1
            )
            popover.permittedArrowDirections = []
        }
        controller.present(alert, animated: true)
    }

    private func topViewController() -> UIViewController? {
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

    var body: some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        Text(t("Город: ", "Қала: ", "Shahar: ") + city.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.jarvisCyan)

                        compass

                        headingReadout

                        Text(t(
                            "Кибла: \(Int(qibla.rounded()) % 360)° · \(cardinalName(qibla))",
                            "Қибла: \(Int(qibla.rounded()) % 360)° · \(cardinalName(qibla))",
                            "Qibla: \(Int(qibla.rounded()) % 360)° · \(cardinalName(qibla))"
                        ) + (alignedWithQibla
                            ? t(" — вы смотрите на киблу", " — қиблаға қарап тұрсыз", " — qiblaga qaragansiz")
                            : ""))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.jarvisCyan)
                            .multilineTextAlignment(.center)

                        geoBlock

                        if headingManager.heading == nil {
                            Text(t(
                                "Компас на этом iPhone недоступен. Кибла — по часовой стрелке от севера на указанный угол.",
                                "Бұл iPhone-да компас қолжетімсіз. Қибла — солтүстіктен сағат тілімен көрсетілген бұрышта.",
                                "Bu iPhone’da kompas mavjud emas. Qibla — shimoldan soat yoʻnalishida koʻrsatilgan burchakda."
                            ))
                                .font(.footnote)
                                .foregroundStyle(.white.opacity(0.7))
                                .multilineTextAlignment(.center)
                        } else {
                            Text(t(
                                "Держите телефон ровно и поворачивайтесь, пока стрелка не совпадёт с меткой сверху.",
                                "Телефонды біркелкі ұстап, көрсеткі жоғарғы белгімен сәйкес келгенше бұрылыңыз.",
                                "Telefonni tekis ushlab, strelka yuqoridagi belgi bilan mos kelguncha buriling."
                            ))
                                .font(.footnote)
                                .foregroundStyle(.white.opacity(0.7))
                                .multilineTextAlignment(.center)
                        }

                        if let mosque = selectedMosque {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(t("МЕЧЕТЬ ДЛЯ МАРШРУТА", "БАҒЫТ ҮШІН МЕШІТ", "YOʻNALISH UCHUN MASJID"))
                                    .font(.system(size: 11, weight: .semibold))
                                    .tracking(1.5)
                                    .foregroundStyle(Color.jarvisCyan.opacity(0.8))
                                Text(mosque.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Text("\(mosque.city.isEmpty ? city.name : mosque.city), \(mosque.address)")
                                    .font(.footnote)
                                    .foregroundStyle(.white.opacity(0.75))
                                HStack(spacing: 10) {
                                    Button {
                                        openRoute(city: city, mosque: mosque)
                                    } label: {
                                        Text(t("Маршрут", "Бағыт", "Yoʻnalish"))
                                            .font(.footnote.weight(.semibold))
                                            .foregroundStyle(Color.jarvisBackground)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(Color.jarvisCyan, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    if !mosques.isEmpty {
                                        Button {
                                            showMosquePicker = true
                                        } label: {
                                            Text(t("Выбрать мечеть", "Мешітті таңдау", "Masjidni tanlash"))
                                                .font(.footnote.weight(.semibold))
                                                .foregroundStyle(Color.jarvisCyan)
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 8)
                                                .background(Color.jarvisBackground.opacity(0.6), in: Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(Color.jarvisCyan.opacity(0.14), lineWidth: 1)
                            )
                        }

                        calibrationCard

                        Text(t(
                            "Точность компаса зависит от телефона. Если стрелка ведёт себя странно, несколько раз опишите телефоном «восьмёрку».",
                            "Компас дәлдігі телефонға байланысты. Көрсеткі оғаш болса, телефонмен бірнеше рет «сегіздік» сызыңыз.",
                            "Kompas aniqligi telefonga bogʻliq. Strelka gʻalati boʻlsa, telefon bilan bir necha marta «sakkizlik» chizing."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(20)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(t("Кибла", "Қибла", "Qibla"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Готово", "Дайын", "Tayyor")) { dismiss() }
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
            .onAppear {
                headingManager.start()
                cachedBuiltIn = MosqueStore.builtIn(for: city.id)
                sharedMosques = MosqueStore.shared()
                customMosques = MosqueStore.custom(for: city.id)
                let savedKey = UserDefaults.standard.string(forKey: selectionKey) ?? ""
                selectedMosqueKey = savedKey
            }
            .onDisappear { headingManager.stop() }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showMosquePicker) {
            mosquePicker
        }
        .task {
            await MosqueStore.refreshRemote()
            cachedBuiltIn = MosqueStore.builtIn(for: city.id)
            sharedMosques = MosqueStore.shared()
            customMosques = MosqueStore.custom(for: city.id)
        }
    }

    private var mosquePicker: some View {
        NavigationStack {
            List {
                let customList = MosqueStore.custom(for: city.id)
                ForEach(Array(mosques.enumerated()), id: \.offset) { index, item in
                    Button {
                        selectedMosqueKey = mosqueKey(item)
                        UserDefaults.standard.set(selectedMosqueKey, forKey: selectionKey)
                        showMosquePicker = false
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(index == safeMosqueIndex ? Color.jarvisCyan : .white)
                                if !item.address.isEmpty {
                                    Text("\(item.city.isEmpty ? city.name : item.city), \(item.address)")
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.6))
                                }
                            }
                            Spacer()
                            if index == safeMosqueIndex {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.jarvisCyan)
                            }
                            if customList.contains(where: { $0.name == item.name && $0.address == item.address && $0.city == item.city }) {
                                Button {
                                    MosqueStore.remove(cityId: city.id, mosque: item)
                                    customMosques = MosqueStore.custom(for: city.id)
                                    if selectedMosqueKey == mosqueKey(item) {
                                        selectedMosqueKey = ""
                                        UserDefaults.standard.removeObject(forKey: selectionKey)
                                    }
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.white.opacity(0.45))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .listRowBackground(Color.jarvisPanel)
                }
                Button {
                    showAddMosque = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                        Text(t("Добавить свою мечеть", "Өз мешітіңізді қосу", "Oʻz masjidingizni qoʻshish"))
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(Color.jarvisCyan)
                }
                .listRowBackground(Color.jarvisPanel)
            }
            .scrollContentBackground(.hidden)
            .background(Color.jarvisBackground.ignoresSafeArea())
            .navigationTitle(t("Выберите мечеть", "Мешітті таңдаңыз", "Masjidni tanlang"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Готово", "Дайын", "Tayyor")) { showMosquePicker = false }
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
        .alert(t("Своя мечеть", "Өз мешітіңіз", "Oʻz masjidingiz"), isPresented: $showAddMosque) {
            TextField(t("Город или село", "Қала немесе ауыл", "Shahar yoki qishloq"), text: $newMosqueCity)
            TextField(t("Название мечети", "Мешіт атауы", "Masjid nomi"), text: $newMosqueName)
            TextField(t("Адрес (улица, дом)", "Мекенжайы", "Manzil"), text: $newMosqueAddress)
            Button(t("Сохранить", "Сақтау", "Saqlash")) {
                let enteredCity = newMosqueCity.trimmingCharacters(in: .whitespacesAndNewlines)
                let cityText = enteredCity.isEmpty ? city.name : enteredCity
                let name = newMosqueName.trimmingCharacters(in: .whitespacesAndNewlines)
                let address = newMosqueAddress.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { return }
                MosqueStore.add(cityId: city.id, city: cityText, name: name, address: address)
                Task { await MosqueStore.submit(city: cityText, name: name, address: address) }
                customMosques = MosqueStore.custom(for: city.id)
                selectedMosqueKey = name + "|" + address
                UserDefaults.standard.set(selectedMosqueKey, forKey: selectionKey)
                newMosqueCity = ""
                newMosqueName = ""
                newMosqueAddress = ""
                showMosquePicker = false
            }
            Button(t("Отмена", "Бас тарту", "Bekor qilish"), role: .cancel) {}
        }
    }

    private var calibrationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t("НАСТРОЙКА КОМПАСА", "КОМПАСТЫ РЕТТЕУ", "KOMPASNI SOZLASH"))
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.5)
                .foregroundStyle(Color.jarvisCyan.opacity(0.8))
            Text(t(
                "Если стрелка показывает неверно: встаньте лицом к кибле, держите телефон ровно и нажмите «Запомнить направление». Или поправьте стрелку кнопками.",
                "Көрсеткі дұрыс көрсетпесе: қиблаға қарап тұрып, телефонды біркелкі ұстап, «Бағытты есте сақтау» түймесін басыңыз. Немесе көрсеткіні түймелермен түзетіңіз.",
                "Strelka notoʻgʻri koʻrsatsa: qiblaga qarab turing, telefonni tekis ushlab, «Yoʻnalishni eslab qolish» tugmasini bosing. Yoki strelkani tugmalar bilan toʻgʻrilang."
            ))
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.75))
            if headingManager.heading != nil {
                Button {
                    calibration = normalize(rawHeading - qibla)
                } label: {
                    Text(t("Запомнить направление", "Бағытты есте сақтау", "Yoʻnalishni eslab qolish"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.jarvisBackground)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.jarvisCyan, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 6) {
                calibrationButton("−5°", delta: -5)
                calibrationButton("−1°", delta: -1)
                Spacer(minLength: 4)
                Text(String(format: t("Поправка: %+.0f°", "Түзету: %+.0f°", "Tuzatish: %+.0f°"), calibration))
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.8))
                Spacer(minLength: 4)
                calibrationButton("+1°", delta: 1)
                calibrationButton("+5°", delta: 5)
            }
            if calibration != 0 {
                Button {
                    calibration = 0
                } label: {
                    Text(t("Сбросить поправку", "Түзетуді тастау", "Tuzatishni tiklash"))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.jarvisCyan)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.jarvisCyan.opacity(0.14), lineWidth: 1)
        )
    }

    private func calibrationButton(_ title: String, delta: Double) -> some View {
        Button {
            calibration = normalize(calibration + delta)
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.jarvisCyan)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(Color.jarvisCyan.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var displayHeading: Double {
        headingManager.heading ?? qibla
    }

    private func cardinalName(_ angle: Double) -> String {
        let names = ["С", "СВ", "В", "ЮВ", "Ю", "ЮЗ", "З", "СЗ"]
        let value = ((angle.truncatingRemainder(dividingBy: 360)) + 360)
            .truncatingRemainder(dividingBy: 360)
        let index = Int((value / 45).rounded()) % 8
        return names[index]
    }

    private var alignedWithQibla: Bool {
        guard let heading = headingManager.heading else { return false }
        let delta = ((heading - qibla + 540).truncatingRemainder(dividingBy: 360)) - 180
        return abs(delta) <= 5
    }

    private func dms(_ value: Double, positive: String, negative: String) -> String {
        let abs = Swift.abs(value)
        var degrees = Int(abs)
        let minutesFull = (abs - Double(degrees)) * 60
        var minutes = Int(minutesFull)
        var seconds = Int(((minutesFull - Double(minutes)) * 60).rounded())
        if seconds == 60 {
            seconds = 0
            minutes += 1
        }
        if minutes == 60 {
            minutes = 0
            degrees += 1
        }
        return "\(degrees)°\(minutes)′\(seconds)″ \(value >= 0 ? positive : negative)"
    }

    private var headingReadout: some View {
        VStack(spacing: 4) {
            Text(headingManager.heading == nil
                ? t("КИБЛА", "ҚИБЛА", "QIBLA")
                : t("КУРС КОМПАСА", "КОМПАС КУРСЫ", "KOMPAS KURSI"))
                .font(.system(size: 11, weight: .bold))
                .tracking(1.6)
                .foregroundStyle(.white.opacity(0.55))
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(String(format: "%.0f°", displayHeading))
                    .font(.system(size: 50, weight: .semibold))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                Text(cardinalName(displayHeading))
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Color.jarvisCyan)
            }
        }
    }

    private var geoBlock: some View {
        let lat = headingManager.location?.coordinate.latitude ?? city.latitude
        let lon = headingManager.location?.coordinate.longitude ?? city.longitude
        return VStack(spacing: 3) {
            Text("\(dms(lat, positive: "с. ш.", negative: "ю. ш.")) \(dms(lon, positive: "в. д.", negative: "з. д."))")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white.opacity(0.85))
                .monospacedDigit()
            if let location = headingManager.location {
                Text(t(
                    "Высота над уровнем моря \(Int(location.altitude.rounded())) м",
                    "Теңіз деңгейінен биіктік \(Int(location.altitude.rounded())) м",
                    "Dengiz sathidan balandlik \(Int(location.altitude.rounded())) m"
                ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
    }

    private var compass: some View {
        ZStack {
            dial
                .rotationEffect(.degrees(-calibratedHeading))

            Circle()
                .fill(Color.white.opacity(0.04))
                .frame(width: 56, height: 56)
            Rectangle()
                .fill(Color.white.opacity(0.16))
                .frame(width: 1, height: 108)
            Rectangle()
                .fill(Color.white.opacity(0.16))
                .frame(width: 108, height: 1)

            Image(systemName: "location.north.fill")
                .font(.system(size: 58, weight: .semibold))
                .foregroundStyle(Color.jarvisCyan)
                .rotationEffect(.degrees(qibla - calibratedHeading))

            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.jarvisCyan)
                .offset(y: -162)
        }
        .frame(width: 320, height: 320)
    }

    private var dial: some View {
        ZStack {
            Canvas { context, size in
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let outer: CGFloat = 134
                for deg in stride(from: 0, to: 360, by: 2) {
                    let big = deg % 30 == 0
                    let major = deg % 10 == 0
                    let len: CGFloat = big ? 15 : (major ? 9 : 5)
                    let angle = Double(deg - 90) * .pi / 180
                    let dx = CGFloat(cos(angle))
                    let dy = CGFloat(sin(angle))
                    var line = Path()
                    line.move(to: CGPoint(x: c.x + dx * outer, y: c.y + dy * outer))
                    line.addLine(to: CGPoint(x: c.x + dx * (outer - len), y: c.y + dy * (outer - len)))
                    let color: Color = big
                        ? Color.jarvisCyan
                        : Color.white.opacity(major ? 0.6 : 0.32)
                    context.stroke(line, with: .color(color), lineWidth: big ? 1.8 : (major ? 1.4 : 1))
                }
                var north = Path()
                north.move(to: CGPoint(x: c.x, y: c.y - outer + 40))
                north.addLine(to: CGPoint(x: c.x - 6, y: c.y - outer + 28))
                north.addLine(to: CGPoint(x: c.x + 6, y: c.y - outer + 28))
                north.closeSubpath()
                context.fill(north, with: .color(Color.adamEmerald))
            }
            .frame(width: 320, height: 320)

            ForEach(0..<12, id: \.self) { index in
                let deg = index * 30
                let rad = Double(deg) * .pi / 180
                Text("\(deg)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.72))
                    .offset(
                        x: CGFloat(sin(rad)) * 142,
                        y: -CGFloat(cos(rad)) * 142
                    )
            }

            ForEach(0..<4, id: \.self) { index in
                let letters = ["С", "В", "Ю", "З"]
                let rad = Double(index * 90) * .pi / 180
                Text(letters[index])
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Color.jarvisCyan)
                    .offset(
                        x: CGFloat(sin(rad)) * 70,
                        y: -CGFloat(cos(rad)) * 70
                    )
            }
        }
        .frame(width: 320, height: 320)
    }
}

#Preview {
    QiblaScreenView(city: .nazran)
}
