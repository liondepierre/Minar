import Foundation

public final class PrayerService: Sendable {
    public static let shared = PrayerService()
    private let cacheKey = "cached_prayer_schedule_json"

    // Parses 24h "HH:mm" (optionally with trailing timezone suffix like "05:12 (+03)") against today's calendar.
    func parseTime(_ timeStr: String, today: Date, calendar: Calendar = .current) -> Date {
        let cleanTime = timeStr.split(separator: " ", maxSplits: 1).first.map(String.init) ?? timeStr
        let parts = cleanTime.split(separator: ":")
        guard parts.count >= 2, let h = Int(parts[0]), let m = Int(parts[1]) else { return today }
        var comp = calendar.dateComponents([.year, .month, .day], from: today)
        comp.hour = h
        comp.minute = m
        comp.second = 0
        return calendar.date(from: comp) ?? today
    }

    static func gregorianDateKey(for date: Date, timeZone: TimeZone = .current) -> String {
        let calendar = Calendar(identifier: .gregorian)
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.calendar = calendar
        df.timeZone = timeZone
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: date)
    }

    public func fetchTimings(city: String, country: String, method: CalculationMethod) async throws -> PrayerSchedule {
        // Diyanet: fetch official published calendar directly (e.g. Istanbul Yatsı: 18:51)
        if method == .diyanet {
            do {
                if let official = try await fetchOfficialDiyanet(city: city, country: country) {
                    cache(official)
                    return official
                }
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                // Fall back to AlAdhan when Diyanet lookup fails.
            }
        }

        // Fallback or other methods: AlAdhan astronomical API
        let schedule = try await fetchAlAdhan(city: city, country: country, method: method)
        cache(schedule)
        return schedule
    }

    private let cityAliases: [String: String] = [
        "copenhagen": "kopenhag",
        "københavn": "kopenhag",
        "vienna": "viyana",
        "rome": "roma",
        "cologne": "koln",
        "munich": "munih",
        "athens": "atina",
        "damascus": "sam",
        "jerusalem": "kudus",
        "geneva": "cenevre",
        "zurich": "zurih",
        "warsaw": "varsova",
        "prague": "prag",
        "moscow": "moskova",
        "brussels": "bruksel",
        "baghdad": "bagdat",
        "beirut": "beyrut",
        "cairo": "kahire",
        "mecca": "mekke",
        "makkah": "mekke",
        "medina": "medine"
    ]

    func buildDiyanetSearchURL(city: String) -> URL? {
        let cleanCity = city.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let resolvedCity = cityAliases[cleanCity] ?? cleanCity
        var components = URLComponents()
        components.scheme = "https"
        components.host = "ezanvakti.imsakiyem.com"
        components.path = "/api/locations/search/districts"
        components.queryItems = [URLQueryItem(name: "q", value: resolvedCity)]
        return components.url
    }

    func buildDiyanetTimesURL(districtId: String) -> URL? {
        let trimmed = districtId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "ezanvakti.imsakiyem.com"
        components.path = "/api/prayer-times/\(trimmed)"
        return components.url
    }

    func buildAlAdhanURL(city: String, country: String, method: CalculationMethod) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.aladhan.com"
        components.path = "/v1/timingsByCity"
        components.queryItems = [
            URLQueryItem(name: "city", value: city),
            URLQueryItem(name: "country", value: country),
            URLQueryItem(name: "method", value: String(method.rawValue))
        ]
        return components.url
    }

    private func validateHTTPResponse(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }

    func parseDiyanetSchedule(
        data: Data,
        city: String,
        country: String,
        now: Date = Date(),
        timeZone: TimeZone = .current,
        displayLocale: Locale = .current
    ) throws -> PrayerSchedule? {
        let res = try JSONDecoder().decode(DiyanetTimesResponse.self, from: data)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let todayStr = Self.gregorianDateKey(for: now, timeZone: timeZone)

        guard let day = res.data.first(where: { $0.date.hasPrefix(todayStr) }) else { return nil }
        let t = day.times
        let mapping: [(Prayer, String)] = [
            (.fajr, t.imsak),
            (.sunrise, t.gunes),
            (.dhuhr, t.ogle),
            (.asr, t.ikindi),
            (.maghrib, t.aksam),
            (.isha, t.yatsi)
        ]

        let items = mapping.map { prayer, timeStr in
            PrayerItem(prayer: prayer, time: timeStr, date: parseTime(timeStr, today: now, calendar: calendar))
        }

        // Extract tomorrow's full schedule from the same monthly response (zero extra network calls)
        var tomorrowItems: [PrayerItem]? = nil
        var tomorrowGregorian: String? = nil
        var tomorrowHijri: String? = nil
        var tomorrowFajrItem: PrayerItem? = nil

        let displayFormatter = DateFormatter()
        displayFormatter.calendar = calendar
        displayFormatter.timeZone = timeZone
        displayFormatter.locale = displayLocale
        displayFormatter.dateStyle = .medium

        if let tomorrowDate = calendar.date(byAdding: .day, value: 1, to: now) {
            let tomorrowStr = Self.gregorianDateKey(for: tomorrowDate, timeZone: timeZone)
            if let tomorrowDay = res.data.first(where: { $0.date.hasPrefix(tomorrowStr) }) {
                let tt = tomorrowDay.times
                let tomorrowMapping: [(Prayer, String)] = [
                    (.fajr, tt.imsak),
                    (.sunrise, tt.gunes),
                    (.dhuhr, tt.ogle),
                    (.asr, tt.ikindi),
                    (.maghrib, tt.aksam),
                    (.isha, tt.yatsi)
                ]
                tomorrowItems = tomorrowMapping.map { prayer, timeStr in
                    PrayerItem(prayer: prayer, time: timeStr, date: parseTime(timeStr, today: tomorrowDate, calendar: calendar))
                }
                tomorrowFajrItem = tomorrowItems?.first(where: { $0.prayer == .fajr })
                tomorrowGregorian = displayFormatter.string(from: tomorrowDate)
                tomorrowHijri = "\(tomorrowDay.hijri_date.full_date) AH"
            }
        }

        let gregorian = displayFormatter.string(from: now)

        return PrayerSchedule(
            city: city,
            country: country,
            method: .diyanet,
            hijriDate: "\(day.hijri_date.full_date) AH",
            gregorianDate: gregorian,
            items: items,
            tomorrowFajr: tomorrowFajrItem,
            tomorrowItems: tomorrowItems,
            tomorrowGregorianDate: tomorrowGregorian,
            tomorrowHijriDate: tomorrowHijri
        )
    }

    private func fetchOfficialDiyanet(city: String, country: String) async throws -> PrayerSchedule? {
        guard let searchUrl = buildDiyanetSearchURL(city: city) else {
            return nil
        }

        let (searchData, searchResponse) = try await URLSession.shared.data(from: searchUrl)
        try validateHTTPResponse(searchResponse)
        let search = try JSONDecoder().decode(DistrictSearchResponse.self, from: searchData)
        guard let district = search.data.first else { return nil }

        guard let timesUrl = buildDiyanetTimesURL(districtId: district._id) else {
            return nil
        }

        let (timesData, timesResponse) = try await URLSession.shared.data(from: timesUrl)
        try validateHTTPResponse(timesResponse)

        return try parseDiyanetSchedule(
            data: timesData,
            city: district.name.capitalized,
            country: country
        )
    }

    func parseAlAdhanSchedule(
        data: Data,
        city: String,
        country: String,
        method: CalculationMethod,
        now: Date = Date(),
        fallbackTimeZone: TimeZone = .current
    ) throws -> PrayerSchedule {
        let root = try JSONDecoder().decode(AlAdhanResponse.self, from: data)
        let timings = root.data.timings
        var calendar = Calendar(identifier: .gregorian)
        if let tzId = root.data.meta?.timezone, let tz = TimeZone(identifier: tzId) {
            calendar.timeZone = tz
        } else {
            calendar.timeZone = fallbackTimeZone
        }

        var items: [PrayerItem] = []
        for prayer in Prayer.allCases {
            if let timeString = timings[prayer.rawValue] {
                let cleanTime = timeString.split(separator: " ", maxSplits: 1).first.map(String.init) ?? timeString
                let prayerDate = parseTime(cleanTime, today: now, calendar: calendar)
                items.append(PrayerItem(prayer: prayer, time: cleanTime, date: prayerDate))
            }
        }

        var tomorrowItems: [PrayerItem]? = nil
        var tomorrowGregorian: String? = nil
        if let tomorrowDate = calendar.date(byAdding: .day, value: 1, to: now) {
            let df = DateFormatter()
            df.calendar = calendar
            df.timeZone = calendar.timeZone
            df.dateStyle = .medium
            tomorrowGregorian = df.string(from: tomorrowDate)
            tomorrowItems = items.compactMap { item in
                guard let tDate = calendar.date(byAdding: .day, value: 1, to: item.date) else { return nil }
                return PrayerItem(prayer: item.prayer, time: item.time, date: tDate)
            }
        }

        let hijri = "\(root.data.date.hijri.day) \(root.data.date.hijri.month.en) \(root.data.date.hijri.year) AH"
        return PrayerSchedule(
            city: city,
            country: country,
            method: method,
            hijriDate: hijri,
            gregorianDate: root.data.date.readable,
            items: items,
            tomorrowFajr: tomorrowItems?.first(where: { $0.prayer == .fajr }),
            tomorrowItems: tomorrowItems,
            tomorrowGregorianDate: tomorrowGregorian,
            tomorrowHijriDate: nil
        )
    }

    private func fetchAlAdhan(city: String, country: String, method: CalculationMethod) async throws -> PrayerSchedule {
        guard let url = buildAlAdhanURL(city: city, country: country, method: method) else {
            throw URLError(.badURL)
        }

        let (data, response) = try await URLSession.shared.data(from: url)
        try validateHTTPResponse(response)

        return try parseAlAdhanSchedule(data: data, city: city, country: country, method: method)
    }

    private func cache(_ schedule: PrayerSchedule) {
        if let encoded = try? JSONEncoder().encode(schedule) {
            UserDefaults.standard.set(encoded, forKey: cacheKey)
        }
    }

    public func cachedSchedule() -> PrayerSchedule? {
        guard let data = UserDefaults.standard.data(forKey: cacheKey) else { return nil }
        return try? JSONDecoder().decode(PrayerSchedule.self, from: data)
    }
}

// Diyanet Official DTOs
private struct DistrictSearchResponse: Codable {
    let success: Bool
    let data: [DistrictItem]
}

private struct DistrictItem: Codable {
    let _id: String
    let name: String
    let name_en: String?
}

private struct DiyanetTimesResponse: Codable {
    let success: Bool
    let data: [DiyanetDayData]
}

private struct DiyanetDayData: Codable {
    let date: String
    let times: DiyanetTimes
    let hijri_date: DiyanetHijri
}

private struct DiyanetTimes: Codable {
    let imsak: String
    let gunes: String
    let ogle: String
    let ikindi: String
    let aksam: String
    let yatsi: String
}

private struct DiyanetHijri: Codable {
    let full_date: String
}

// AlAdhan Raw DTOs
private struct AlAdhanResponse: Codable {
    let data: AlAdhanData
}

private struct AlAdhanData: Codable {
    let timings: [String: String]
    let date: AlAdhanDate
    let meta: AlAdhanMeta?
}

private struct AlAdhanMeta: Codable {
    let timezone: String?
}

private struct AlAdhanDate: Codable {
    let readable: String
    let hijri: AlAdhanHijri
}

private struct AlAdhanHijri: Codable {
    let day: String
    let year: String
    let month: AlAdhanHijriMonth
}

private struct AlAdhanHijriMonth: Codable {
    let en: String
}
