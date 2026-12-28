import AppKit
import Foundation
import MinarCore
import ServiceManagement

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var displayTimer: Timer?
    private let appVersion = "1.0.5"

    private var city: String {
        get { UserDefaults.standard.string(forKey: "minar_city") ?? UserDefaults.standard.string(forKey: "adhan_city") ?? "Tokyo" }
        set { UserDefaults.standard.set(newValue, forKey: "minar_city") }
    }

    private var country: String {
        get { UserDefaults.standard.string(forKey: "minar_country") ?? UserDefaults.standard.string(forKey: "adhan_country") ?? "Japan" }
        set { UserDefaults.standard.set(newValue, forKey: "minar_country") }
    }

    private var method: CalculationMethod {
        get {
            let saved = UserDefaults.standard.object(forKey: "minar_method") != nil
                ? UserDefaults.standard.integer(forKey: "minar_method")
                : UserDefaults.standard.integer(forKey: "adhan_method")
            return CalculationMethod(rawValue: saved) ?? .diyanet
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: "minar_method")
        }
    }

    private var namingStyle: PrayerNamingStyle {
        get {
            let saved = UserDefaults.standard.string(forKey: "minar_naming_style") ?? "turkish"
            return PrayerNamingStyle(rawValue: saved) ?? .turkish
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: "minar_naming_style")
        }
    }

    private var launchAtLogin: Bool {
        SMAppService.mainApp.status == .enabled
    }

    private var currentSchedule: PrayerSchedule?
    private var lastFetchDate: Date?
    private var fetchTask: Task<Void, Never>?
    private var retryAttempts: Int = 0
    private var nextRetryDate: Date?
    /// Which prayer is currently shown as "next" — used to avoid rebuilding the menu when only the countdown changes.
    private var lastHighlightedPrayer: Prayer?
    private var lastStatusTitle: String?
    private var workspaceObservers: [NSObjectProtocol] = []
    private var notificationObservers: [NSObjectProtocol] = []

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory) // Menu bar only, no dock icon
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        setStatusTitle("🕌 Minar...")

        let now = Date()
        if let cached = PrayerService.shared.cachedSchedule() {
            self.currentSchedule = cached
            if cachedMatchesCurrentSelectionForToday(cached, at: now) {
                self.lastFetchDate = now
            }
            self.updateStatusBarText(at: now, forceMenuRebuild: true)
        }

        fetchIfNewDay(at: now)
        scheduleNextTick(from: now)
        registerObservers()
    }

    func applicationWillTerminate(_ notification: Notification) {
        displayTimer?.invalidate()
        displayTimer = nil
        fetchTask?.cancel()
        fetchTask = nil
        removeObservers()
    }

    private func registerObservers() {
        removeObservers()

        let wsCenter = NSWorkspace.shared.notificationCenter
        workspaceObservers.append(
            wsCenter.addObserver(
                forName: NSWorkspace.didWakeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.tick()
                }
            }
        )

        let center = NotificationCenter.default
        let systemNotifications: [Notification.Name] = [
            .NSSystemClockDidChange,
            .NSSystemTimeZoneDidChange,
            .NSCalendarDayChanged,
        ]
        for name in systemNotifications {
            notificationObservers.append(
                center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated {
                        self?.handleEnvironmentChange()
                    }
                }
            )
        }
    }

    private func removeObservers() {
        let wsCenter = NSWorkspace.shared.notificationCenter
        for observer in workspaceObservers {
            wsCenter.removeObserver(observer)
        }
        workspaceObservers.removeAll()

        let center = NotificationCenter.default
        for observer in notificationObservers {
            center.removeObserver(observer)
        }
        notificationObservers.removeAll()
    }

    private func setStatusTitle(_ title: String) {
        guard lastStatusTitle != title else { return }
        lastStatusTitle = title
        statusItem.button?.title = title
    }

    // MARK: - Smart Timer

    /// Schedule the next display update at the top of the next minute.
    /// The countdown shows whole minutes, so updating more often wastes cycles.
    private func scheduleNextTick(from now: Date = Date()) {
        displayTimer?.invalidate()
        // Align to the next whole minute boundary without sub-second drift.
        let nextFire = Calendar.current.nextDate(
            after: now,
            matching: DateComponents(second: 0),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(60)
        let delay = max(0.1, nextFire.timeIntervalSince(now))
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.tick()
            }
        }
        timer.tolerance = 2.0
        RunLoop.main.add(timer, forMode: .common)
        displayTimer = timer
    }

    private func tick(at now: Date = Date()) {
        updateStatusBarText(at: now)
        // Re-fetch once per calendar day (prayer times don't change intra-day)
        fetchIfNewDay(at: now)
        scheduleNextTick(from: now)
    }

    private func handleEnvironmentChange() {
        let now = Date()
        updateStatusBarText(at: now, forceMenuRebuild: true)
        fetchIfNewDay(at: now)
        scheduleNextTick(from: now)
    }

    private func cachedMatchesCurrentSelectionForToday(_ schedule: PrayerSchedule, at now: Date) -> Bool {
        guard schedule.city.caseInsensitiveCompare(city) == .orderedSame,
              schedule.country.caseInsensitiveCompare(country) == .orderedSame,
              schedule.method == method,
              let firstDate = schedule.items.first?.date else {
            return false
        }
        return Calendar.current.isDate(firstDate, inSameDayAs: now)
    }

    /// Fetch from the network only when the calendar day has changed since the last fetch.
    private func fetchIfNewDay(at now: Date) {
        if let last = lastFetchDate, Calendar.current.isDate(last, inSameDayAs: now) {
            return
        }
        if let nextRetry = nextRetryDate, now < nextRetry {
            return
        }
        fetchTimings()
    }

    // MARK: - Network

    private func resetFetchBackoff() {
        lastFetchDate = nil
        retryAttempts = 0
        nextRetryDate = nil
    }

    private func fetchTimings() {
        fetchTask?.cancel()
        fetchTask = Task { [weak self] in
            guard let self = self else { return }
            let targetCity = self.city
            let targetCountry = self.country
            let targetMethod = self.method
            do {
                let schedule = try await PrayerService.shared.fetchTimings(
                    city: targetCity,
                    country: targetCountry,
                    method: targetMethod
                )
                guard !Task.isCancelled else { return }
                let now = Date()
                self.currentSchedule = schedule
                self.lastFetchDate = now
                self.retryAttempts = 0
                self.nextRetryDate = nil
                self.updateStatusBarText(at: now, forceMenuRebuild: true)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                let backoffs: [TimeInterval] = [60, 300, 900, 3600]
                let delay = backoffs[min(self.retryAttempts, backoffs.count - 1)]
                self.retryAttempts += 1
                self.nextRetryDate = Date().addingTimeInterval(delay)
                if self.currentSchedule == nil {
                    self.setStatusTitle("🕌 [Offline]")
                }
            }
        }
    }

    // MARK: - UI Updates

    /// Update only the status bar title text (cheap string assignment).
    private func updateStatusBarText(at now: Date, forceMenuRebuild: Bool = false) {
        guard let schedule = currentSchedule else {
            setStatusTitle("🕌 Loading...")
            return
        }

        if let next = schedule.nextPrayer(at: now) {
            let h = next.remainingMinutes / 60
            let m = next.remainingMinutes % 60
            let timeRemaining = h > 0 ? "\(h)h \(m)m" : "\(m)m"
            setStatusTitle("🕌 \(next.item.prayer.displayName(style: namingStyle)) \(next.item.time) (\(timeRemaining))")

            // Rebuild the menu only when forced or when the highlighted prayer changes (e.g. Dhuhr → Asr)
            if forceMenuRebuild || next.item.prayer != lastHighlightedPrayer {
                lastHighlightedPrayer = next.item.prayer
                rebuildMenu(at: now)
            }
        } else {
            setStatusTitle("🕌 Minar")
            if forceMenuRebuild || lastHighlightedPrayer != nil {
                lastHighlightedPrayer = nil
                rebuildMenu(at: now)
            }
        }
    }

    private func rebuildMenu(at now: Date) {
        guard let schedule = currentSchedule else { return }
        let isPastIsha = schedule.isPastIsha(at: now)
        let nextItem = schedule.nextPrayer(at: now)?.item
        let menu = NSMenu()

        // Header: Location & Dates
        let locItem = NSMenuItem(title: "📍 \(schedule.city), \(schedule.country)", action: nil, keyEquivalent: "")
        locItem.isEnabled = false
        menu.addItem(locItem)

        let dateTitle: String
        if isPastIsha, let tGreg = schedule.tomorrowGregorianDate {
            let hijriPart = schedule.tomorrowHijriDate.map { "  •  \($0)" } ?? ""
            dateTitle = "📅 Tomorrow: \(tGreg)\(hijriPart)"
        } else {
            dateTitle = "📅 \(schedule.gregorianDate)  •  \(schedule.hijriDate)"
        }
        let dateItem = NSMenuItem(title: dateTitle, action: nil, keyEquivalent: "")
        dateItem.isEnabled = false
        menu.addItem(dateItem)

        menu.addItem(NSMenuItem.separator())

        // Prayer Times List
        let displayItems = isPastIsha ? (schedule.tomorrowItems ?? schedule.items) : schedule.items
        for item in displayItems {
            let isNext = (nextItem?.prayer == item.prayer)
            let prefix = isNext ? "👉 " : "    "
            let indicator = isNext ? " (Next)" : ""

            let primary = item.prayer.displayName(style: namingStyle)
            let secondary = (namingStyle == .turkish)
                ? item.prayer.rawValue
                : "\u{2067}\(item.prayer.arabicScript)\u{2069}"
            let title = String(format: "\u{2066}%@%-7@ (%@)  %@%@\u{2069}", prefix, primary, secondary, item.time, indicator)

            let menuItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            if isNext {
                let attrTitle = NSMutableAttributedString(string: title)
                let fullRange = NSRange(title.startIndex..<title.endIndex, in: title)
                attrTitle.addAttribute(.font, value: NSFont.boldSystemFont(ofSize: 13), range: fullRange)
                menuItem.attributedTitle = attrTitle
            }
            menu.addItem(menuItem)
        }

        menu.addItem(NSMenuItem.separator())

        // Calculation Method Submenu
        let methodMenu = NSMenu()
        for m in CalculationMethod.allCases {
            let mItem = NSMenuItem(title: m.title, action: #selector(didSelectMethod(_:)), keyEquivalent: "")
            mItem.target = self
            mItem.representedObject = m
            mItem.state = (m == self.method) ? .on : .off
            methodMenu.addItem(mItem)
        }
        let methodParent = NSMenuItem(title: "Calculation Method", action: nil, keyEquivalent: "")
        methodParent.submenu = methodMenu
        menu.addItem(methodParent)

        // Prayer Names Submenu
        let namesMenu = NSMenu()
        for style in PrayerNamingStyle.allCases {
            let nItem = NSMenuItem(title: style.title, action: #selector(didSelectNamingStyle(_:)), keyEquivalent: "")
            nItem.target = self
            nItem.representedObject = style
            nItem.state = (style == self.namingStyle) ? .on : .off
            namesMenu.addItem(nItem)
        }
        let namesParent = NSMenuItem(title: "Prayer Names", action: nil, keyEquivalent: "")
        namesParent.submenu = namesMenu
        menu.addItem(namesParent)

        // Change Location Item
        let changeLocItem = NSMenuItem(title: "Change City / Country...", action: #selector(didSelectChangeLocation), keyEquivalent: "l")
        changeLocItem.target = self
        menu.addItem(changeLocItem)

        // Refresh Now
        let refreshItem = NSMenuItem(title: "Refresh Now", action: #selector(didSelectRefresh), keyEquivalent: "r")
        refreshItem.target = self
        menu.addItem(refreshItem)

        // Launch at Login toggle
        let loginItem = NSMenuItem(title: "Launch at Login", action: #selector(didToggleLaunchAtLogin), keyEquivalent: "")
        loginItem.target = self
        loginItem.state = launchAtLogin ? .on : .off
        menu.addItem(loginItem)

        menu.addItem(NSMenuItem.separator())

        // Check for Updates
        let updateItem = NSMenuItem(title: "Check for Updates...", action: #selector(didSelectCheckForUpdates), keyEquivalent: "")
        updateItem.target = self
        menu.addItem(updateItem)

        // About Minar
        let aboutItem = NSMenuItem(title: "About Minar...", action: #selector(didSelectAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)

        // Quit
        let quitItem = NSMenuItem(title: "Quit Minar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    // MARK: - Actions

    @objc private func didSelectAbout() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Minar (مَنَارَة) — v\(appVersion)"
        alert.informativeText = "Lightweight, battery-friendly macOS menu bar app for Islamic prayer times.\n\nPure native Swift, zero tracking, authentic calculation sources.\n\nCreated by YMA."
        alert.alertStyle = .informational
        if let icon = NSImage(named: "AppIcon") {
            alert.icon = icon
        }
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    @objc private func didSelectCheckForUpdates() {
        Task { [weak self] in
            guard let self = self else { return }
            let url = URL(string: "https://api.github.com/repos/liondepierre/Minar/releases/latest")!
            var req = URLRequest(url: url)
            req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            req.setValue("Minar-macOS", forHTTPHeaderField: "User-Agent")

            do {
                let (data, response) = try await URLSession.shared.data(for: req)
                guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                    self.showUpdateAlert(title: "Unable to Check for Updates", message: "Could not reach GitHub Releases. Please check your network.", downloadURL: nil)
                    return
                }
                struct GHRelease: Codable {
                    let tag_name: String
                    let html_url: String
                }
                let release = try JSONDecoder().decode(GHRelease.self, from: data)
                let latestTag = release.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
                if latestTag.compare(self.appVersion, options: .numeric) == .orderedDescending {
                    self.showUpdateAlert(
                        title: "Update Available!",
                        message: "A new version of Minar (v\(latestTag)) is available. You are running v\(self.appVersion).",
                        downloadURL: URL(string: release.html_url)
                    )
                } else {
                    self.showUpdateAlert(
                        title: "You're Up to Date",
                        message: "Minar v\(self.appVersion) is currently the newest version available.",
                        downloadURL: nil
                    )
                }
            } catch {
                self.showUpdateAlert(title: "Unable to Check for Updates", message: "\(error.localizedDescription)", downloadURL: nil)
            }
        }
    }

    private func showUpdateAlert(title: String, message: String, downloadURL: URL?) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .informational
        if let downloadURL = downloadURL {
            alert.addButton(withTitle: "Download Update")
            alert.addButton(withTitle: "Later")
            if alert.runModal() == .alertFirstButtonReturn {
                NSWorkspace.shared.open(downloadURL)
            }
        } else {
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }

    @objc private func didSelectMethod(_ sender: NSMenuItem) {
        guard let selected = sender.representedObject as? CalculationMethod else { return }
        self.method = selected
        resetFetchBackoff()
        fetchTimings()
    }

    @objc private func didSelectNamingStyle(_ sender: NSMenuItem) {
        guard let selected = sender.representedObject as? PrayerNamingStyle else { return }
        self.namingStyle = selected
        updateStatusBarText(at: Date(), forceMenuRebuild: true)
    }

    @objc private func didToggleLaunchAtLogin() {
        let target = !launchAtLogin
        do {
            if target {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("Minar: Failed to %@ launch at login: %@", target ? "enable" : "disable", error.localizedDescription)
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "Launch at Login"
            alert.informativeText = "Could not \(target ? "enable" : "disable") Launch at Login: \(error.localizedDescription)"
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
        rebuildMenu(at: Date()) // refresh checkmark
    }

    @objc private func didSelectRefresh() {
        setStatusTitle("🕌 Updating...")
        resetFetchBackoff()
        fetchTimings()
    }

    @objc private func didSelectChangeLocation() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Set Prayer Location"
        alert.informativeText = "Enter City and Country (e.g. Tokyo, Japan or Istanbul, Turkey):"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")

        let container = NSView(frame: NSRect(x: 0, y: 0, width: 260, height: 60))
        let cityField = NSTextField(frame: NSRect(x: 0, y: 32, width: 260, height: 24))
        cityField.stringValue = self.city
        cityField.placeholderString = "City (e.g. Tokyo)"

        let countryField = NSTextField(frame: NSRect(x: 0, y: 4, width: 260, height: 24))
        countryField.stringValue = self.country
        countryField.placeholderString = "Country (e.g. Japan)"

        container.addSubview(cityField)
        container.addSubview(countryField)
        alert.accessoryView = container

        if alert.runModal() == .alertFirstButtonReturn {
            let newCity = cityField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            let newCountry = countryField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !newCity.isEmpty && !newCountry.isEmpty {
                self.city = newCity
                self.country = newCountry
                resetFetchBackoff()
                fetchTimings()
            }
        }
    }
}
