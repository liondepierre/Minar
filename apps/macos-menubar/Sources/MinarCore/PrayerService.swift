import Foundation

public final class PrayerService: @unchecked Sendable {
    public static let shared = PrayerService()
    private let cacheKey = "cached_prayer_schedule_json"
    private let countriesLock = NSLock()
    private var cachedCountryNames: [String: String]?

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

    private let countryAliases: [String: String] = [
        "turkiye": "turkey",
        "danmark": "denmark",
        "danimarka": "denmark",
        "deutschland": "germany",
        "almanya": "germany",
        "usa": "united states",
        "us": "united states",
        "abd": "united states",
        "amerika": "united states",
        "united states of america": "united states",
        "uk": "united kingdom",
        "gb": "united kingdom",
        "great britain": "united kingdom",
        "england": "united kingdom",
        "scotland": "united kingdom",
        "wales": "united kingdom",
        "ingiltere": "united kingdom",
        "birlesik krallik": "united kingdom",
        "kanada": "canada",
        "fransa": "france",
        "sverige": "sweden",
        "isvec": "sweden",
        "norge": "norway",
        "norvec": "norway",
        "finlandiya": "finland",
        "nederland": "netherlands",
        "hollanda": "netherlands",
        "belcika": "belgium",
        "avusturya": "austria",
        "isvicre": "switzerland",
        "italya": "italy",
        "ispanya": "spain",
        "portekiz": "portugal",
        "yunanistan": "greece",
        "bulgaristan": "bulgaria",
        "romanya": "romania",
        "macaristan": "hungary",
        "polonya": "poland",
        "cek cumhuriyeti": "czechia",
        "czech republic": "czechia",
        "slovakya": "slovakia",
        "slovenya": "slovenia",
        "hirvatistan": "croatia",
        "bosna hersek": "bosnia and herzegovina",
        "sirbistan": "serbia",
        "karadag": "montenegro",
        "arnavutluk": "albania",
        "makedonya": "north macedonia",
        "kosova": "kosovo",
        "irlanda": "ireland",
        "izlanda": "iceland",
        "luksemburg": "luxembourg",
        "ukrayna": "ukraine",
        "rusya": "russia",
        "azerbaycan": "azerbaijan",
        "kuzey kibris": "cyprus",
        "kibris": "cyprus",
        "avustralya": "australia",
        "yeni zelanda": "new zealand",
        "japonya": "japan",
        "guney kore": "south korea",
        "cin": "china",
        "hindistan": "india",
        "endonezya": "indonesia",
        "malezya": "malaysia",
        "singapur": "singapore",
        "banglades": "bangladesh",
        "s. arabistan": "saudi arabia",
        "suudi arabistan": "saudi arabia",
        "birlesik arap emirligi": "united arab emirates",
        "uae": "united arab emirates",
        "katar": "qatar",
        "kuveyt": "kuwait",
        "bahreyn": "bahrain",
        "umman": "oman",
        "urdun": "jordan",
        "lubnan": "lebanon",
        "irak": "iraq",
        "suriye": "syria",
        "filistin": "palestine",
        "kudus": "palestine",
        "misir": "egypt",
        "fas": "morocco",
        "cezayir": "algeria",
        "tunus": "tunisia",
        "guney afrika": "south africa",
        "brezilya": "brazil",
        "arjantin": "argentina",
        "meksika": "mexico"
    ]

    static func normalizePlace(_ input: String) -> String {
        let collapsed = input
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        var result = ""
        result.reserveCapacity(collapsed.count)
        for ch in collapsed {
            switch ch {
            case "ı", "İ": result.append("i")
            case "ş", "Ş": result.append("s")
            case "ğ", "Ğ": result.append("g")
            case "ü", "Ü": result.append("u")
            case "ö", "Ö": result.append("o")
            case "ç", "Ç": result.append("c")
            case "ä", "Ä", "å", "Å": result.append("a")
            case "ø", "Ø": result.append("o")
            case "æ", "Æ": result.append("ae")
            case "é", "è", "ê", "ë": result.append("e")
            case "á", "à", "â": result.append("a")
            case "í", "î": result.append("i")
            case "ó", "ô": result.append("o")
            case "ú", "û": result.append("u")
            case "ß": result.append("ss")
            default: result.append(contentsOf: ch.lowercased())
            }
        }
        return result
    }

    func countriesMatch(_ candidate: String, _ query: String) -> Bool {
        let c = Self.normalizePlace(candidate)
        let q = Self.normalizePlace(query)
        if q.isEmpty { return true }
        if c == q { return true }
        return (countryAliases[c] ?? c) == (countryAliases[q] ?? q)
    }

    func pickMatchingDistrict(
        from items: [DistrictItem],
        city: String,
        country: String,
        countryNameById: [String: String]
    ) -> DistrictItem? {
        let normCity = Self.normalizePlace(city)
        guard !normCity.isEmpty else { return nil }
        var targetNames: Set<String> = [normCity]
        if let alias = cityAliases[city.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()] {
            targetNames.insert(Self.normalizePlace(alias))
        }
        if let alias = cityAliases[normCity] {
            targetNames.insert(Self.normalizePlace(alias))
        }
        let strictCountry = !country.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        let exactMatches = items.filter { item in
            let names = [item.name, item.name_en].compactMap { $0 }.filter { !$0.isEmpty }
            let nameMatched = names.contains { raw in
                let stripped = raw.split(separator: "(", maxSplits: 1).first.map(String.init) ?? raw
                return targetNames.contains(Self.normalizePlace(stripped))
                    || targetNames.contains(Self.normalizePlace(raw))
            }
            guard nameMatched else { return false }

            if strictCountry {
                let resolved = item.country_name_en?.nonEmpty
                    ?? item.country_name?.nonEmpty
                    ?? item.country_id.flatMap { countryNameById[$0] }
                guard let resolved, countriesMatch(resolved, country) else { return false }
            }
            return true
        }

        return exactMatches.count == 1 ? exactMatches[0] : nil
    }

    private func loadDiyanetCountries() async throws -> [String: String] {
        if let cached = countriesLock.withLock({ cachedCountryNames }) {
            return cached
        }

        guard let url = URL(string: "https://ezanvakti.imsakiyem.com/api/locations/countries") else {
            return [:]
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        try validateHTTPResponse(response)
        let decoded = try JSONDecoder().decode(CountryListResponse.self, from: data)
        var map: [String: String] = [:]
        for item in decoded.data {
            if let name = item.name_en?.nonEmpty ?? item.name.nonEmpty {
                map[item._id] = name
            }
        }
        if !map.isEmpty {
            countriesLock.withLock {
                cachedCountryNames = map
            }
        }
        return map
    }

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
        guard !search.data.isEmpty else { return nil }

        let countries: [String: String]
        if country.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            countries = [:]
        } else {
            countries = (try? await loadDiyanetCountries()) ?? [:]
        }

        guard let district = pickMatchingDistrict(
            from: search.data,
            city: city,
            country: country,
            countryNameById: countries
        ) else {
            return nil
        }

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
private extension String {
    var nonEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

private struct CountryListResponse: Codable {
    let success: Bool
    let data: [CountryItem]
}

private struct CountryItem: Codable {
    let _id: String
    let name: String
    let name_en: String?
}

private struct DistrictSearchResponse: Codable {
    let success: Bool
    let data: [DistrictItem]
}

struct DistrictItem: Codable {
    let _id: String
    let name: String
    let name_en: String?
    let country_id: String?
    let state_id: String?
    let country_name: String?
    let country_name_en: String?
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
