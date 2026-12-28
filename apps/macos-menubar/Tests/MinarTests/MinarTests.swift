import XCTest
@testable import MinarCore

final class MinarTests: XCTestCase {
    private static let utc = TimeZone(secondsFromGMT: 0)!

    private func makeDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int,
        second: Int = 0
    ) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.utc
        let comp = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
        return calendar.date(from: comp)!
    }

    private func makeSchedule(
        day: Int = 25,
        tomorrowItems: [PrayerItem]? = nil,
        tomorrowFajr: PrayerItem? = nil,
        tomorrowGregorianDate: String? = nil,
        tomorrowHijriDate: String? = nil
    ) -> PrayerSchedule {
        let items = [
            PrayerItem(prayer: .fajr, time: "05:00", date: makeDate(year: 2026, month: 10, day: day, hour: 5, minute: 0)),
            PrayerItem(prayer: .sunrise, time: "06:30", date: makeDate(year: 2026, month: 10, day: day, hour: 6, minute: 30)),
            PrayerItem(prayer: .dhuhr, time: "12:15", date: makeDate(year: 2026, month: 10, day: day, hour: 12, minute: 15)),
            PrayerItem(prayer: .asr, time: "15:30", date: makeDate(year: 2026, month: 10, day: day, hour: 15, minute: 30)),
            PrayerItem(prayer: .maghrib, time: "18:00", date: makeDate(year: 2026, month: 10, day: day, hour: 18, minute: 0)),
            PrayerItem(prayer: .isha, time: "19:30", date: makeDate(year: 2026, month: 10, day: day, hour: 19, minute: 30)),
        ]
        return PrayerSchedule(
            city: "Tokyo",
            country: "Japan",
            method: .diyanet,
            hijriDate: "14 Jumada al-Ula 1448 AH",
            gregorianDate: "Oct 25, 2026",
            items: items,
            tomorrowFajr: tomorrowFajr,
            tomorrowItems: tomorrowItems,
            tomorrowGregorianDate: tomorrowGregorianDate,
            tomorrowHijriDate: tomorrowHijriDate
        )
    }

    func testDiyanetDefaultMethod() {
        XCTAssertEqual(CalculationMethod.diyanet.id, 13)
        XCTAssertTrue(CalculationMethod.diyanet.title.contains("Diyanet"))
    }

    func testIsPastIsha() {
        let empty = PrayerSchedule(
            city: "Tokyo",
            country: "Japan",
            method: .diyanet,
            hijriDate: "14-05-1448",
            gregorianDate: "Oct 25, 2026",
            items: []
        )
        XCTAssertFalse(empty.isPastIsha(at: makeDate(year: 2026, month: 10, day: 25, hour: 23, minute: 0)))

        let schedule = makeSchedule()
        XCTAssertFalse(schedule.isPastIsha(at: makeDate(year: 2026, month: 10, day: 25, hour: 19, minute: 29, second: 59)))
        XCTAssertTrue(schedule.isPastIsha(at: makeDate(year: 2026, month: 10, day: 25, hour: 19, minute: 30, second: 0)))
        XCTAssertTrue(schedule.isPastIsha(at: makeDate(year: 2026, month: 10, day: 25, hour: 22, minute: 0)))
    }

    func testNextPrayerAndStaleTomorrowGuard() {
        let tomorrowFajr = PrayerItem(
            prayer: .fajr,
            time: "05:02",
            date: makeDate(year: 2026, month: 10, day: 26, hour: 5, minute: 2)
        )
        let scheduleWithTomorrow = makeSchedule(tomorrowItems: [tomorrowFajr])

        let midDay = makeDate(year: 2026, month: 10, day: 25, hour: 12, minute: 15)
        let afterDhuhr = scheduleWithTomorrow.nextPrayer(at: midDay)
        XCTAssertEqual(afterDhuhr?.item.prayer, .asr)
        XCTAssertEqual(afterDhuhr?.remainingMinutes, 195)

        let lateEvening = makeDate(year: 2026, month: 10, day: 25, hour: 21, minute: 0)
        let nextTomorrow = scheduleWithTomorrow.nextPrayer(at: lateEvening)
        XCTAssertEqual(nextTomorrow?.item.prayer, .fajr)
        XCTAssertEqual(nextTomorrow?.item.time, "05:02")
        XCTAssertEqual(nextTomorrow?.remainingMinutes, 482)

        // Fresh schedule without tomorrowItems falls back to +1 day Fajr.
        let scheduleNoTomorrow = makeSchedule()
        let fallbackNext = scheduleNoTomorrow.nextPrayer(at: lateEvening)
        XCTAssertEqual(fallbackNext?.item.prayer, .fajr)
        XCTAssertEqual(fallbackNext?.item.time, "05:00")
        XCTAssertEqual(fallbackNext?.remainingMinutes, 480)

        // Stale (>24h past tomorrow Fajr) must return nil.
        let staleNow = makeDate(year: 2026, month: 10, day: 27, hour: 6, minute: 0)
        XCTAssertNil(scheduleWithTomorrow.nextPrayer(at: staleNow))
        XCTAssertNil(scheduleNoTomorrow.nextPrayer(at: staleNow))
    }

    func testRemainingMinutesCeilingRounding() {
        let schedule = makeSchedule()

        let oneSecondBeforeFajr = makeDate(year: 2026, month: 10, day: 25, hour: 4, minute: 59, second: 59)
        XCTAssertEqual(schedule.nextPrayer(at: oneSecondBeforeFajr)?.remainingMinutes, 1)

        let exactMinuteBeforeFajr = makeDate(year: 2026, month: 10, day: 25, hour: 4, minute: 59, second: 0)
        XCTAssertEqual(schedule.nextPrayer(at: exactMinuteBeforeFajr)?.remainingMinutes, 1)

        let sixtyOneSecondsBeforeFajr = makeDate(year: 2026, month: 10, day: 25, hour: 4, minute: 58, second: 59)
        XCTAssertEqual(schedule.nextPrayer(at: sixtyOneSecondsBeforeFajr)?.remainingMinutes, 2)

        let nearlyOneHourBeforeFajr = makeDate(year: 2026, month: 10, day: 25, hour: 4, minute: 0, second: 1)
        XCTAssertEqual(schedule.nextPrayer(at: nearlyOneHourBeforeFajr)?.remainingMinutes, 60)
    }

    func testCodableRoundTrip() throws {
        let tomorrowItems = [
            PrayerItem(prayer: .fajr, time: "05:01", date: makeDate(year: 2026, month: 10, day: 26, hour: 5, minute: 1)),
            PrayerItem(prayer: .isha, time: "19:29", date: makeDate(year: 2026, month: 10, day: 26, hour: 19, minute: 29)),
        ]
        let original = makeSchedule(
            tomorrowItems: tomorrowItems,
            tomorrowGregorianDate: "Oct 26, 2026",
            tomorrowHijriDate: "15 Jumada al-Ula 1448 AH"
        )

        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(PrayerSchedule.self, from: data)

        XCTAssertEqual(decoded.city, original.city)
        XCTAssertEqual(decoded.country, original.country)
        XCTAssertEqual(decoded.method, original.method)
        XCTAssertEqual(decoded.hijriDate, original.hijriDate)
        XCTAssertEqual(decoded.gregorianDate, original.gregorianDate)
        XCTAssertEqual(decoded.items.count, original.items.count)
        XCTAssertEqual(decoded.items.first?.prayer, .fajr)
        XCTAssertEqual(decoded.items.first?.time, "05:00")
        XCTAssertEqual(decoded.items.first?.date, original.items.first?.date)
        XCTAssertEqual(decoded.tomorrowFajr?.time, "05:01")
        XCTAssertEqual(decoded.tomorrowItems?.count, 2)
        XCTAssertEqual(decoded.tomorrowGregorianDate, "Oct 26, 2026")
        XCTAssertEqual(decoded.tomorrowHijriDate, "15 Jumada al-Ula 1448 AH")
    }

    func testGregorianPosixDateMatchingUnderNonGregorianLocale() throws {
        let now = makeDate(year: 2026, month: 10, day: 25, hour: 10, minute: 0)

        // Confirm gregorianDateKey stays ASCII Gregorian regardless of system calendar/locale.
        XCTAssertEqual(PrayerService.gregorianDateKey(for: now, timeZone: Self.utc), "2026-10-25")

        let fixture = """
        {
          "success": true,
          "data": [
            {
              "date": "2026-10-25T00:00:00.000Z",
              "times": {
                "imsak": "05:45",
                "gunes": "07:10",
                "ogle": "12:50",
                "ikindi": "15:40",
                "aksam": "18:10",
                "yatsi": "19:35"
              },
              "hijri_date": { "full_date": "14 Cemaziyelevvel 1448" }
            },
            {
              "date": "2026-10-26T00:00:00.000Z",
              "times": {
                "imsak": "05:46",
                "gunes": "07:11",
                "ogle": "12:50",
                "ikindi": "15:39",
                "aksam": "18:09",
                "yatsi": "19:34"
              },
              "hijri_date": { "full_date": "15 Cemaziyelevvel 1448" }
            }
          ]
        }
        """.data(using: .utf8)!

        let nonGregorianLocale = Locale(identifier: "ar_SA@calendar=islamic-umalqura")
        let schedule = try PrayerService.shared.parseDiyanetSchedule(
            data: fixture,
            city: "Istanbul",
            country: "Turkey",
            now: now,
            timeZone: Self.utc,
            displayLocale: nonGregorianLocale
        )

        XCTAssertNotNil(schedule)
        XCTAssertEqual(schedule?.items.count, 6)
        XCTAssertEqual(schedule?.items.first(where: { $0.prayer == .fajr })?.time, "05:45")
        XCTAssertEqual(schedule?.items.first(where: { $0.prayer == .isha })?.time, "19:35")
        XCTAssertEqual(schedule?.tomorrowFajr?.time, "05:46")
        XCTAssertEqual(schedule?.tomorrowHijriDate, "15 Cemaziyelevvel 1448 AH")
        XCTAssertEqual(schedule?.hijriDate, "14 Cemaziyelevvel 1448 AH")
    }

    func testParseTimeStripsTimezoneSuffix() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.utc
        let today = makeDate(year: 2026, month: 10, day: 25, hour: 0, minute: 0)

        let parsedPlain = PrayerService.shared.parseTime("04:57", today: today, calendar: calendar)
        XCTAssertEqual(parsedPlain, makeDate(year: 2026, month: 10, day: 25, hour: 4, minute: 57))

        let parsedOffset = PrayerService.shared.parseTime("05:12 (+03)", today: today, calendar: calendar)
        XCTAssertEqual(parsedOffset, makeDate(year: 2026, month: 10, day: 25, hour: 5, minute: 12))

        let parsedNamed = PrayerService.shared.parseTime("18:45 (EET)", today: today, calendar: calendar)
        XCTAssertEqual(parsedNamed, makeDate(year: 2026, month: 10, day: 25, hour: 18, minute: 45))

        let parsedHalfHour = PrayerService.shared.parseTime("20:03 (+03:30)", today: today, calendar: calendar)
        XCTAssertEqual(parsedHalfHour, makeDate(year: 2026, month: 10, day: 25, hour: 20, minute: 3))

        let parsedInvalid = PrayerService.shared.parseTime("--:--", today: today, calendar: calendar)
        XCTAssertEqual(parsedInvalid, today)
    }

    func testParseAlAdhanStripsSuffixAndUsesRemoteTimeZone() throws {
        let now = makeDate(year: 2026, month: 10, day: 25, hour: 1, minute: 0)
        let fixture = """
        {
          "data": {
            "timings": {
              "Fajr": "04:30 (JST)",
              "Sunrise": "05:56 (JST)",
              "Dhuhr": "11:25 (JST)",
              "Asr": "14:27 (JST)",
              "Maghrib": "16:53 (JST)",
              "Isha": "18:15 (JST)"
            },
            "date": {
              "readable": "25 Oct 2026",
              "hijri": {
                "day": "14",
                "year": "1448",
                "month": { "en": "Jumada al-Ula" }
              }
            },
            "meta": {
              "timezone": "Asia/Tokyo"
            }
          }
        }
        """.data(using: .utf8)!

        let schedule = try PrayerService.shared.parseAlAdhanSchedule(
            data: fixture,
            city: "Tokyo",
            country: "Japan",
            method: .mwl,
            now: now,
            fallbackTimeZone: Self.utc
        )

        XCTAssertEqual(schedule.items.first(where: { $0.prayer == .fajr })?.time, "04:30")
        XCTAssertEqual(schedule.items.first(where: { $0.prayer == .isha })?.time, "18:15")
        XCTAssertEqual(schedule.hijriDate, "14 Jumada al-Ula 1448 AH")

        // 04:30 JST == 19:30 UTC on the previous day (2026-10-24).
        let expectedFajrUTC = makeDate(year: 2026, month: 10, day: 24, hour: 19, minute: 30)
        XCTAssertEqual(schedule.items.first(where: { $0.prayer == .fajr })?.date, expectedFajrUTC)
    }

    func testURLComponentsQueryBuilding() {
        let diyanetURL = PrayerService.shared.buildDiyanetSearchURL(city: " Copenhagen ")
        XCTAssertNotNil(diyanetURL)
        let diyanetComponents = URLComponents(url: diyanetURL!, resolvingAgainstBaseURL: false)
        XCTAssertEqual(diyanetComponents?.scheme, "https")
        XCTAssertEqual(diyanetComponents?.host, "ezanvakti.imsakiyem.com")
        XCTAssertEqual(diyanetComponents?.path, "/api/locations/search/districts")
        XCTAssertEqual(diyanetComponents?.queryItems, [URLQueryItem(name: "q", value: "kopenhag")])

        let specialURL = PrayerService.shared.buildDiyanetSearchURL(city: "São Paulo&x=1")
        XCTAssertNotNil(specialURL)
        let specialComponents = URLComponents(url: specialURL!, resolvingAgainstBaseURL: false)
        XCTAssertEqual(specialComponents?.queryItems?.first?.value, "são paulo&x=1")

        let timesURL = PrayerService.shared.buildDiyanetTimesURL(districtId: "12345")
        XCTAssertEqual(timesURL?.absoluteString, "https://ezanvakti.imsakiyem.com/api/prayer-times/12345")
        XCTAssertNil(PrayerService.shared.buildDiyanetTimesURL(districtId: "   "))

        let alAdhanURL = PrayerService.shared.buildAlAdhanURL(city: "New York", country: "United States & Co", method: .isna)
        XCTAssertNotNil(alAdhanURL)
        let alAdhanComponents = URLComponents(url: alAdhanURL!, resolvingAgainstBaseURL: false)
        XCTAssertEqual(alAdhanComponents?.scheme, "https")
        XCTAssertEqual(alAdhanComponents?.host, "api.aladhan.com")
        XCTAssertEqual(alAdhanComponents?.path, "/v1/timingsByCity")
        XCTAssertEqual(alAdhanComponents?.queryItems, [
            URLQueryItem(name: "city", value: "New York"),
            URLQueryItem(name: "country", value: "United States & Co"),
            URLQueryItem(name: "method", value: "2"),
        ])
    }

    func testDiyanetDistrictMatchingByCountryIdAndAliases() {
        let countries: [String: String] = [
            "2": "TÜRKİYE",
            "13": "ALMANYA",
            "15": "INGILTERE",
            "26": "DANIMARKA",
            "33": "ABD",
            "52": "KANADA",
        ]
        let londonResults = [
            DistrictItem(_id: "9103", name: "LONDON", name_en: "LONDON", country_id: "52", state_id: "640", country_name: nil, country_name_en: nil),
            DistrictItem(_id: "8928", name: "LONDON ", name_en: "LONDON ", country_id: "33", state_id: "617", country_name: nil, country_name_en: nil),
            DistrictItem(_id: "14096", name: "LONDRA", name_en: "LONDON", country_id: "15", state_id: "725", country_name: nil, country_name_en: nil),
        ]

        XCTAssertEqual(
            PrayerService.shared.pickMatchingDistrict(from: londonResults, city: "London", country: "United Kingdom", countryNameById: countries)?._id,
            "14096"
        )
        XCTAssertEqual(
            PrayerService.shared.pickMatchingDistrict(from: londonResults, city: "London", country: "Canada", countryNameById: countries)?._id,
            "9103"
        )
        XCTAssertEqual(
            PrayerService.shared.pickMatchingDistrict(from: londonResults, city: "London", country: "United States", countryNameById: countries)?._id,
            "8928"
        )
        XCTAssertNil(
            PrayerService.shared.pickMatchingDistrict(from: londonResults, city: "London", country: "Germany", countryNameById: countries)
        )

        let copenhagenResults = [
            DistrictItem(_id: "12618", name: "KOPENHAG", name_en: "KOPENHAGEN", country_id: "26", state_id: "685", country_name: nil, country_name_en: nil),
        ]
        XCTAssertEqual(
            PrayerService.shared.pickMatchingDistrict(from: copenhagenResults, city: "Copenhagen", country: "Denmark", countryNameById: countries)?._id,
            "12618"
        )

        let istanbulResults = [
            DistrictItem(_id: "9541", name: "İSTANBUL", name_en: "ISTANBUL", country_id: "2", state_id: "539", country_name: nil, country_name_en: nil),
        ]
        XCTAssertEqual(
            PrayerService.shared.pickMatchingDistrict(from: istanbulResults, city: "Istanbul", country: "Turkey", countryNameById: countries)?._id,
            "9541"
        )

        let ambiguous = [
            DistrictItem(_id: "1", name: "SPRINGFIELD", name_en: "SPRINGFIELD", country_id: "33", state_id: "10", country_name: nil, country_name_en: nil),
            DistrictItem(_id: "2", name: "SPRINGFIELD", name_en: "SPRINGFIELD", country_id: "33", state_id: "20", country_name: nil, country_name_en: nil),
        ]
        XCTAssertNil(
            PrayerService.shared.pickMatchingDistrict(from: ambiguous, city: "Springfield", country: "United States", countryNameById: countries)
        )
    }
}
