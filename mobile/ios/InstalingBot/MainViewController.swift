import UIKit
import WebKit
import UserNotifications

final class MainViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate, UIAdaptivePresentationControllerDelegate {

    private static let startURL = URL(string: "https://instaling.pl/")!
    private static let releasesURL = URL(string: "https://github.com/bmonekkk/instaling-bot/releases/latest")!
    private static let kofiURL = URL(string: "https://ko-fi.com/bmonekkk")!
    private static let apiURL = URL(string: "https://api.github.com/repos/bmonekkk/instaling-bot/releases/latest")!
    // iOS keeps at most 64 pending local notifications, so a repeating reminder
    // is emulated with a bounded batch of one-shot triggers that the app
    // rebuilds every time it opens, when the settings change and when a
    // session finishes for the day.
    private static let reminderIdentifierPrefix = "instalingbot.daily"
    private static let maxReminderRequests = 60
    private static let reminderIdentifiers: [String] =
        (0..<maxReminderRequests).map { "\(reminderIdentifierPrefix).\($0)" }
    private static let defaultReminderHour = 17
    private static let defaultReminderMinute = 0

    private var webView: WKWebView!
    private var statusLabel: UILabel!
    private var countsLabel: UILabel!
    private var statsLabel: UILabel!
    private var startButton: ClassicButton!
    private var stopButton: ClassicButton!
    private var languageButton: ClassicButton!
    private var reminderButton: ClassicButton!
    private var statsButton: ClassicButton!
    private var settingsButton: ClassicButton!
    private var kofiButton: ClassicButton!
    private var updateButton: ClassicButton!

    private var language = "pl"
    /// A secret shared with the injected engine so only it can drive the bridge.
    private let bridgeToken = UUID().uuidString
    private var pageReady = false
    private var pendingStart = false
    private var lastStatus = "idle"
    private var lastRunning = false
    private var loginSheetVisible = false
    private var loginSheetDismissed = false

    private let labels: [String: [String]] = [
        "pl": ["Start", "Stop", "Gotowy", "Uruchamianie...", "Pracuję...", "Zatrzymywanie...",
               "Sesja zakończona", "Błąd", "Zatrzymano", "Aktualizacja",
               "Ustawienia sesji", "Poprawność odpowiedzi (%)", "Powtarzaj przypomnienie",
               "Godzina przypomnienia", "Zapisz", "Anuluj", "Zapisano ustawienia",
               "Humanizacja pisania", "Pauza po kliknięciu min (ms)", "Pauza po kliknięciu max (ms)",
               "Opóźnienie liter min (ms)", "Opóźnienie liter max (ms)",
               "Szansa na literówkę (%)", "Szansa na pauzę (%)",
               "Szybkość klikania przycisków min (ms)", "Szybkość klikania przycisków max (ms)",
               "Przywróć domyślne", "Przywrócono ustawienia domyślne", "Statystyki",
               "Tydzień", "Miesiąc", "Rok", "Wszystko", "Okres", "Sesje", "Odpowiedzi", "Dobrze",
               "Błędnie", "Skuteczność", "Nowe słówka", "Czas łącznie", "Aktywne dni",
               "Brak danych dla wybranego okresu.", "Zamknij",
               "Raz dziennie", "Co 15 minut", "Co 30 minut", "Co godzinę", "Co 2 godziny", "Co 3 godziny",
               "Pauza przed pisaniem min (ms)", "Pauza przed pisaniem max (ms)",
               "Pauza po błędzie min (ms)", "Pauza po błędzie max (ms)",
               "Pauza po poprawnej min (ms)", "Pauza po poprawnej max (ms)",
               "Wesprzyj na Ko-fi", "Tygodniowy cel sesji", "Logowanie", "Zaloguj",
               "Email / login", "Hasło", "Nie wygaszaj ekranu podczas sesji"],
        "en": ["Start", "Stop", "Ready", "Starting...", "Working...", "Stopping...",
               "Session finished", "Error", "Stopped", "Update",
               "Session settings", "Answer accuracy (%)", "Repeat reminder",
               "Reminder time", "Save", "Cancel", "Settings saved",
               "Typing humanization", "Min delay after a click (ms)", "Max delay after a click (ms)",
               "Min letter delay (ms)", "Max letter delay (ms)",
               "Typo chance (%)", "Pause chance (%)",
               "Min button click speed (ms)", "Max button click speed (ms)",
               "Restore defaults", "Defaults restored", "Statistics",
               "Week", "Month", "Year", "All time", "Period", "Sessions", "Answers", "Correct",
               "Wrong", "Accuracy", "New words", "Total time", "Active days",
               "No data for the selected period.", "Close",
               "Once a day", "Every 15 minutes", "Every 30 minutes", "Every hour", "Every 2 hours",
               "Every 3 hours",
               "Min pause before typing (ms)", "Max pause before typing (ms)",
               "Min pause after a mistake (ms)", "Max pause after a mistake (ms)",
               "Min pause after a correct answer (ms)", "Max pause after a correct answer (ms)",
               "Support on Ko-fi", "Weekly session goal", "Log in", "Log in",
               "Email / login", "Password", "Keep screen on during session"]
    ]

    private func label(_ index: Int) -> String {
        (labels[language] ?? labels["pl"]!)[index]
    }

    private func statusText(_ status: String) -> String {
        switch status {
        case "starting": return label(3)
        case "running": return label(4)
        case "stopping": return label(5)
        case "finished": return label(6)
        case "error": return label(7)
        case "stopped": return label(8)
        default: return label(2)
        }
    }

    /// Keeps the display awake only while a session runs and the option is on.
    private func applyKeepScreenOn() {
        UIApplication.shared.isIdleTimerDisabled =
            lastRunning && UserDefaults.standard.bool(forKey: "keep_screen_on")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        language = UserDefaults.standard.string(forKey: "language") == "en" ? "en" : "pl"
        buildUI()
        configureWebView()
        refreshLanguage()
        refreshReminderButton()
        if UserDefaults.standard.bool(forKey: "reminder") {
            scheduleReminder()
        }
        checkForUpdate()
    }

    // The status bar sits on the navy gradient, so use light status bar icons.
    override var preferredStatusBarStyle: UIStatusBarStyle {
        .lightContent
    }

    // MARK: - UI

    private func buildUI() {
        view.backgroundColor = ClassicPalette.window

        // Navy title bar with the wordmark and small beveled controls, matching
        // the desktop window chrome.
        let titleBar = GradientBar(frame: .zero)
        titleBar.translatesAutoresizingMaskIntoConstraints = false

        let title = UILabel()
        title.text = "instaling-bot"
        title.textColor = .white
        title.font = .boldSystemFont(ofSize: 13)
        title.setContentHuggingPriority(.defaultLow, for: .horizontal)
        title.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        languageButton = makeButton("PL", background: ClassicPalette.window, foreground: .black)
        languageButton.addTarget(self, action: #selector(toggleLanguage), for: .touchUpInside)

        reminderButton = makeButton("⏰", background: ClassicPalette.window, foreground: .black)
        reminderButton.addTarget(self, action: #selector(toggleReminder), for: .touchUpInside)

        statsButton = makeButton("📊", background: ClassicPalette.window, foreground: .black)
        statsButton.accessibilityLabel = label(28)
        statsButton.addTarget(self, action: #selector(openStatistics), for: .touchUpInside)

        settingsButton = makeButton("⚙", background: ClassicPalette.window, foreground: .black)
        settingsButton.accessibilityLabel = label(10)
        settingsButton.addTarget(self, action: #selector(openSettings), for: .touchUpInside)

        kofiButton = makeButton("☕", background: ClassicPalette.window, foreground: .black)
        kofiButton.accessibilityLabel = label(56)
        kofiButton.addTarget(self, action: #selector(openKofi), for: .touchUpInside)

        let titleRow = UIStackView(arrangedSubviews: [title, languageButton, reminderButton, statsButton, settingsButton, kofiButton])
        titleRow.axis = .horizontal
        titleRow.alignment = .center
        titleRow.spacing = 4
        titleRow.translatesAutoresizingMaskIntoConstraints = false
        titleBar.addSubview(titleRow)

        NSLayoutConstraint.activate([
            titleRow.leadingAnchor.constraint(equalTo: titleBar.leadingAnchor, constant: 8),
            titleRow.trailingAnchor.constraint(equalTo: titleBar.trailingAnchor, constant: -6),
            titleRow.topAnchor.constraint(equalTo: titleBar.topAnchor, constant: 4),
            titleRow.bottomAnchor.constraint(equalTo: titleBar.bottomAnchor, constant: -4)
        ])

        // Primary actions on the gray body, like the desktop panel.
        startButton = makeButton(label(0), background: ClassicPalette.title1, foreground: .white)
        startButton.addTarget(self, action: #selector(startTapped), for: .touchUpInside)

        stopButton = makeButton(label(1), background: ClassicPalette.red, foreground: .white)
        stopButton.isEnabled = false
        stopButton.addTarget(self, action: #selector(stopTapped), for: .touchUpInside)

        let actionRow = UIStackView(arrangedSubviews: [startButton, stopButton])
        actionRow.axis = .horizontal
        actionRow.spacing = 6
        actionRow.distribution = .fillEqually
        actionRow.isLayoutMarginsRelativeArrangement = true
        actionRow.layoutMargins = UIEdgeInsets(top: 6, left: 8, bottom: 4, right: 8)
        actionRow.backgroundColor = ClassicPalette.window

        let statusBar = UIStackView()
        statusBar.axis = .vertical
        statusBar.spacing = 2
        statusBar.isLayoutMarginsRelativeArrangement = true
        statusBar.layoutMargins = UIEdgeInsets(top: 2, left: 10, bottom: 6, right: 10)
        statusBar.backgroundColor = ClassicPalette.window

        statusLabel = UILabel()
        statusLabel.text = statusText("idle")
        statusLabel.textColor = ClassicPalette.ink
        statusLabel.font = .boldSystemFont(ofSize: 14)

        countsLabel = UILabel()
        countsLabel.text = "0 / 0"
        countsLabel.textColor = ClassicPalette.muted
        countsLabel.font = .systemFont(ofSize: 12)

        statsLabel = UILabel()
        statsLabel.textColor = ClassicPalette.muted
        statsLabel.font = .systemFont(ofSize: 11)
        statsLabel.numberOfLines = 0
        statsLabel.isHidden = true

        updateButton = makeButton(label(9), background: ClassicPalette.title1, foreground: .white)
        updateButton.isHidden = true
        updateButton.addTarget(self, action: #selector(openReleases), for: .touchUpInside)

        statusBar.addArrangedSubview(statusLabel)
        statusBar.addArrangedSubview(countsLabel)
        statusBar.addArrangedSubview(statsLabel)
        statusBar.addArrangedSubview(updateButton)

        webView = WKWebView(frame: .zero, configuration: makeConfiguration())
        webView.navigationDelegate = self
        // Opaque, matching background: no transparent flash or dark navy bleed
        // through the page while it loads.
        webView.isOpaque = true
        webView.backgroundColor = ClassicPalette.window
        webView.scrollView.backgroundColor = ClassicPalette.window
        webView.translatesAutoresizingMaskIntoConstraints = false

        let root = UIStackView(arrangedSubviews: [titleBar, actionRow, statusBar, webView])
        root.axis = .vertical
        root.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(root)

        // The status-bar area continues the navy title gradient (the header
        // look). The bottom is left transparent: the web page runs under the
        // home indicator instead of showing a separate bar.
        let topFill = GradientBar(frame: .zero)
        topFill.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(topFill, at: 0)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            root.topAnchor.constraint(equalTo: guide.topAnchor),
            root.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            root.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            topFill.topAnchor.constraint(equalTo: view.topAnchor),
            topFill.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topFill.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topFill.bottomAnchor.constraint(equalTo: guide.topAnchor)
        ])
    }

    private func makeButton(
        _ text: String,
        background: UIColor,
        foreground: UIColor = .white
    ) -> ClassicButton {
        let button = ClassicButton(title: text, fill: background, foreground: foreground)
        button.setContentHuggingPriority(.required, for: .horizontal)
        return button
    }

    private func makeConfiguration() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        // Page scripts must not open windows or drive the app on their own.
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false

        let controller = WKUserContentController()
        controller.add(self, name: "instalingBot")
        controller.addUserScript(makeEngineScript())
        configuration.userContentController = controller

        let dataStore = WKWebsiteDataStore.default()
        configuration.websiteDataStore = dataStore
        return configuration
    }

    private func makeEngineScript() -> WKUserScript {
        let core = loadCoreScript()
        let escapedLanguage = language.replacingOccurrences(of: "'", with: "")
        let boot = """
        (function () {
            if (!window.InstalingBot || window.__instalingBotEngine) { return; }
            var host = location.hostname.toLowerCase();
            if (host !== 'instaling.pl' && host.slice(-13) !== '.instaling.pl') { return; }
            window.__instalingBotEngine = window.InstalingBot.create({
                language: '\(escapedLanguage)',
                config: {
                    valid_chance: \(validChance),
                    delays: {
                        click_min: \(clickMin),
                        click_max: \(clickMax),
                        nav_min: \(navMin),
                        nav_max: \(navMax),
                        think_min: \(thinkMin),
                        think_max: \(thinkMax),
                        review_min: \(reviewMin),
                        review_max: \(reviewMax),
                        review_correct_min: \(reviewCorrectMin),
                        review_correct_max: \(reviewCorrectMax),
                        type_min: \(typeMin),
                        type_max: \(typeMax),
                        type_pause_chance: \(pauseChance),
                        typo_chance: \(typoChance)
                    }
                },
                onEvent: function (event) {
                    try {
                        window.webkit.messageHandlers.instalingBot.postMessage({
                            token: '\(bridgeToken)',
                            event: JSON.stringify(event)
                        });
                    } catch (error) {}
                }
            });
            window.__instalingBotEngine.resume();
        })();
        """
        return WKUserScript(
            source: core + "\n" + boot,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
    }

    private func installEngineScript() {
        let controller = webView.configuration.userContentController
        controller.removeAllUserScripts()
        controller.addUserScript(makeEngineScript())
    }

    private func loadCoreScript() -> String {
        guard let url = Bundle.main.url(forResource: "core", withExtension: "js"),
              let source = try? String(contentsOf: url, encoding: .utf8) else {
            return ""
        }
        return source
    }

    private func configureWebView() {
        webView.load(URLRequest(url: Self.startURL))
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard message.name == "instalingBot",
              let pageURL = webView.url, Self.isBotURL(pageURL),
              let payload = message.body as? [String: Any],
              let token = payload["token"] as? String, token == bridgeToken,
              let body = payload["event"] as? String,
              let data = body.data(using: .utf8),
              let event = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return }

        DispatchQueue.main.async { [weak self] in
            self?.handle(event: event)
        }
    }

    private func handle(event: [String: Any]) {
        if let state = event["state"] as? [String: Any] {
            let answers = state["answers"] as? Int ?? 0
            let correct = state["correct"] as? Int ?? 0
            let running = state["running"] as? Bool ?? false
            lastRunning = running
            applyKeepScreenOn()
            countsLabel.text = "\(answers) / \(correct)"
            startButton.isEnabled = !running
            stopButton.isEnabled = running
        }

        switch event["type"] as? String ?? "" {
        case "status":
            lastStatus = event["status"] as? String ?? "idle"
            statusLabel.text = statusText(lastStatus)
        case "log":
            if let message = event["message"] as? String, !message.isEmpty {
                countsLabel.text = message
            }
        case "error":
            if let message = event["message"] as? String {
                statusLabel.text = "\(label(7)): \(message)"
            }
        case "finished":
            startButton.isEnabled = true
            stopButton.isEnabled = false
            let answers = (event["state"] as? [String: Any])?["answers"] as? Int ?? 0
            let reason = event["reason"] as? String ?? ""
            if answers > 0, reason != "error" {
                // Today's session is done: drop any reminder still queued for
                // today and queue the next days instead. Sync the weekly count
                // first so the weekly goal is taken into account.
                UserDefaults.standard.set(Self.dateKey(), forKey: "last_session_date")
                UNUserNotificationCenter.current()
                    .removePendingNotificationRequests(withIdentifiers: Self.reminderIdentifiers)
                if UserDefaults.standard.bool(forKey: "reminder") {
                    syncWeekProgress { [weak self] in
                        self?.scheduleReminder(fromTomorrow: true)
                    }
                }
            }
        default:
            break
        }

        let type = event["type"] as? String ?? ""
        if ["answered", "progress", "saved", "finished"].contains(type) {
            refreshStats()
        }
    }

    // MARK: - WKNavigationDelegate

    /// Keeps instaling.pl inside the app and opens everything else in Safari, so a
    /// random page (or an ad) can never talk to the `instalingBot` message handler.
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel)
            return
        }
        if Self.isBotURL(url) {
            decisionHandler(.allow)
            return
        }
        if navigationAction.navigationType == .other && navigationAction.targetFrame?.isMainFrame == false {
            // Sub-resources (images, scripts, ads) stay inside the page.
            decisionHandler(.allow)
            return
        }
        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "http" || scheme == "https" {
            UIApplication.shared.open(url)
        }
        decisionHandler(.cancel)
    }

    private static func isBotURL(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https" else { return false }
        let host = url.host?.lowercased() ?? ""
        return host == "instaling.pl" || host.hasSuffix(".instaling.pl")
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        pageReady = false
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let url = webView.url, Self.isBotURL(url) else {
            pageReady = false
            return
        }
        pageReady = true
        if pendingStart {
            pendingStart = false
            webView.evaluateJavaScript("window.__instalingBotEngine && window.__instalingBotEngine.start()")
        }
        detectLoginPage()
        refreshStats()
    }

    // MARK: - Actions

    func requestStart() {
        if pageReady {
            webView.evaluateJavaScript("window.__instalingBotEngine && window.__instalingBotEngine.start()")
        } else {
            pendingStart = true
        }
    }

    func requestStop() {
        pendingStart = false
        webView.evaluateJavaScript("window.__instalingBotEngine && window.__instalingBotEngine.stop()")
    }

    @objc private func startTapped() {
        requestStart()
    }

    @objc private func stopTapped() {
        requestStop()
    }

    @objc private func toggleLanguage() {
        language = language == "pl" ? "en" : "pl"
        UserDefaults.standard.set(language, forKey: "language")
        refreshLanguage()
        if UserDefaults.standard.bool(forKey: "reminder") {
            scheduleReminder()
        }
        webView.evaluateJavaScript("window.__instalingBotEngine && window.__instalingBotEngine.setLanguage('\(language)')")
        installEngineScript()
        refreshStats()
    }

    private func refreshLanguage() {
        languageButton.setTitle(language.uppercased(), for: .normal)
        startButton.setTitle(label(0), for: .normal)
        stopButton.setTitle(label(1), for: .normal)
        updateButton.setTitle(label(9), for: .normal)
        kofiButton.accessibilityLabel = label(56)
        statusLabel.text = statusText(lastStatus)
    }

    @objc private func openReleases() {
        UIApplication.shared.open(Self.releasesURL)
    }

    @objc private func openKofi() {
        UIApplication.shared.open(Self.kofiURL)
    }

    // MARK: - Settings & statistics

    private var validChance: Double {
        let stored = UserDefaults.standard.object(forKey: "valid_chance") as? Double
        return min(1, max(0, stored ?? 0.8))
    }

    private func intSetting(_ key: String, _ fallback: Int) -> Int {
        UserDefaults.standard.object(forKey: key) == nil
            ? fallback
            : UserDefaults.standard.integer(forKey: key)
    }

    private func doubleSetting(_ key: String, _ fallback: Double) -> Double {
        UserDefaults.standard.object(forKey: key) == nil
            ? fallback
            : UserDefaults.standard.double(forKey: key)
    }

    private var clickMin: Int { max(0, intSetting("click_min", 2000)) }
    private var clickMax: Int { max(0, intSetting("click_max", 4500)) }
    private var navMin: Int { max(0, intSetting("nav_min", 2000)) }
    private var navMax: Int { max(0, intSetting("nav_max", 4500)) }
    private var thinkMin: Int { max(0, intSetting("think_min", 1500)) }
    private var thinkMax: Int { max(0, intSetting("think_max", 4000)) }
    private var reviewMin: Int { max(0, intSetting("review_min", 2500)) }
    private var reviewMax: Int { max(0, intSetting("review_max", 5500)) }
    private var reviewCorrectMin: Int { max(0, intSetting("review_correct_min", 500)) }
    private var reviewCorrectMax: Int { max(0, intSetting("review_correct_max", 1200)) }
    private var typeMin: Int { max(0, intSetting("type_min", 90)) }
    private var typeMax: Int { max(0, intSetting("type_max", 230)) }
    private var typoChance: Double { min(1, max(0, doubleSetting("typo_chance", 0.15))) }
    private var pauseChance: Double { min(1, max(0, doubleSetting("type_pause_chance", 0.12))) }

    private var reminderRepeat: Int {
        max(0, intSetting("reminder_repeat", 0))
    }

    private var reminderWeeklyGoal: Int {
        min(99, max(0, intSetting("reminder_weekly_goal", 0)))
    }

    private var reminderHour: Int {
        UserDefaults.standard.object(forKey: "reminder_hour") == nil
            ? Self.defaultReminderHour
            : UserDefaults.standard.integer(forKey: "reminder_hour")
    }

    private var reminderMinute: Int {
        UserDefaults.standard.object(forKey: "reminder_minute") == nil
            ? Self.defaultReminderMinute
            : UserDefaults.standard.integer(forKey: "reminder_minute")
    }

    /// Settings sheet: answer accuracy, the humanization delays shared with the
    /// desktop Advanced section, the reminder time and its repeat interval.
    @objc private func openSettings() {
        let controller = UIViewController()
        controller.view.backgroundColor = ClassicPalette.window
        controller.title = label(10)

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        controller.view.addSubview(scroll)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        let heading = UILabel()
        heading.text = label(10)
        heading.textColor = ClassicPalette.ink
        heading.font = .boldSystemFont(ofSize: 18)
        stack.addArrangedSubview(heading)

        let validityField = makeNumberField(String(Int((validChance * 100).rounded())))
        stack.addArrangedSubview(makeFieldLabel(label(11)))
        stack.addArrangedSubview(validityField)

        stack.addArrangedSubview(makeSectionLabel(label(17)))
        let thinkMinField = makeNumberField(String(thinkMin))
        stack.addArrangedSubview(makeFieldLabel(label(50)))
        stack.addArrangedSubview(thinkMinField)
        let thinkMaxField = makeNumberField(String(thinkMax))
        stack.addArrangedSubview(makeFieldLabel(label(51)))
        stack.addArrangedSubview(thinkMaxField)
        let reviewMinField = makeNumberField(String(reviewMin))
        stack.addArrangedSubview(makeFieldLabel(label(52)))
        stack.addArrangedSubview(reviewMinField)
        let reviewMaxField = makeNumberField(String(reviewMax))
        stack.addArrangedSubview(makeFieldLabel(label(53)))
        stack.addArrangedSubview(reviewMaxField)
        let reviewCorrectMinField = makeNumberField(String(reviewCorrectMin))
        stack.addArrangedSubview(makeFieldLabel(label(54)))
        stack.addArrangedSubview(reviewCorrectMinField)
        let reviewCorrectMaxField = makeNumberField(String(reviewCorrectMax))
        stack.addArrangedSubview(makeFieldLabel(label(55)))
        stack.addArrangedSubview(reviewCorrectMaxField)
        let typeMinField = makeNumberField(String(typeMin))
        stack.addArrangedSubview(makeFieldLabel(label(20)))
        stack.addArrangedSubview(typeMinField)
        let typeMaxField = makeNumberField(String(typeMax))
        stack.addArrangedSubview(makeFieldLabel(label(21)))
        stack.addArrangedSubview(typeMaxField)
        let typoField = makeNumberField(String(Int((typoChance * 100).rounded())))
        stack.addArrangedSubview(makeFieldLabel(label(22)))
        stack.addArrangedSubview(typoField)
        let pauseField = makeNumberField(String(Int((pauseChance * 100).rounded())))
        stack.addArrangedSubview(makeFieldLabel(label(23)))
        stack.addArrangedSubview(pauseField)

        let timePicker = UIDatePicker()
        timePicker.datePickerMode = .time
        timePicker.preferredDatePickerStyle = .compact
        timePicker.tintColor = ClassicPalette.title1
        var components = DateComponents()
        components.hour = reminderHour
        components.minute = reminderMinute
        if let date = Calendar.current.date(from: components) {
            timePicker.date = date
        }
        stack.addArrangedSubview(makeFieldLabel(label(13)))
        // Keep the time field on the left instead of letting it float to the edge.
        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        timePicker.setContentHuggingPriority(.required, for: .horizontal)
        timePicker.setContentCompressionResistancePriority(.required, for: .horizontal)
        let timeRow = UIStackView(arrangedSubviews: [timePicker, spacer])
        timeRow.axis = .horizontal
        timeRow.alignment = .center
        timeRow.spacing = 0
        stack.addArrangedSubview(timeRow)

        // Same reminder-frequency choices as the desktop select, instead of a
        // free-text number of minutes.
        let repeatSelection = DropdownSelection(reminderRepeat)
        let repeatButton = makeDropdown(
            title: repeatTitle(reminderRepeat),
            options: reminderRepeatOptions(),
            selection: repeatSelection
        )
        stack.addArrangedSubview(makeFieldLabel(label(12)))
        stack.addArrangedSubview(repeatButton)

        let weeklyGoalField = makeNumberField(String(reminderWeeklyGoal))
        stack.addArrangedSubview(makeFieldLabel(label(57)))
        stack.addArrangedSubview(weeklyGoalField)

        let keepScreenSwitch = UISwitch()
        keepScreenSwitch.isOn = UserDefaults.standard.bool(forKey: "keep_screen_on")
        keepScreenSwitch.onTintColor = ClassicPalette.title1
        let keepScreenRow = UIStackView(arrangedSubviews: [
            makeFieldLabel(label(62)), UIView(), keepScreenSwitch
        ])
        keepScreenRow.axis = .horizontal
        keepScreenRow.alignment = .center
        stack.addArrangedSubview(keepScreenRow)

        let buttons = UIStackView()
        buttons.axis = .horizontal
        buttons.spacing = 10
        buttons.distribution = .fillEqually

        let reset = ClassicButton(title: label(26), fill: ClassicPalette.window, foreground: .black)
        reset.heightAnchor.constraint(equalToConstant: 44).isActive = true
        reset.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.resetToDefaults()
            self.applyConfigToEngine()
            self.applyKeepScreenOn()
            if UserDefaults.standard.bool(forKey: "reminder") {
                self.scheduleReminder()
            }
            self.refreshStats()
            controller.dismiss(animated: true)
        }, for: .touchUpInside)

        let cancel = ClassicButton(title: label(15), fill: ClassicPalette.window, foreground: .black)
        cancel.heightAnchor.constraint(equalToConstant: 44).isActive = true
        cancel.addAction(UIAction { _ in controller.dismiss(animated: true) }, for: .touchUpInside)

        let save = ClassicButton(title: label(14), fill: ClassicPalette.title1, foreground: .white)
        save.heightAnchor.constraint(equalToConstant: 44).isActive = true
        save.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let percent = min(100, max(0, Int(validityField.text ?? "") ?? 80))
            let thinkMinValue = min(120000, max(0, Int(thinkMinField.text ?? "") ?? 1500))
            let thinkMaxValue = max(thinkMinValue, min(120000, max(0, Int(thinkMaxField.text ?? "") ?? 4000)))
            let reviewMinValue = min(120000, max(0, Int(reviewMinField.text ?? "") ?? 2500))
            let reviewMaxValue = max(reviewMinValue, min(120000, max(0, Int(reviewMaxField.text ?? "") ?? 5500)))
            let reviewCorrectMinValue = min(120000, max(0, Int(reviewCorrectMinField.text ?? "") ?? 500))
            let reviewCorrectMaxValue = max(reviewCorrectMinValue, min(120000, max(0, Int(reviewCorrectMaxField.text ?? "") ?? 1200)))
            let typeMinValue = min(5000, max(0, Int(typeMinField.text ?? "") ?? 90))
            let typeMaxValue = max(typeMinValue, min(5000, max(0, Int(typeMaxField.text ?? "") ?? 230)))
            let typoValue = min(100, max(0, Int(typoField.text ?? "") ?? 15))
            let pauseValue = min(100, max(0, Int(pauseField.text ?? "") ?? 12))
            let time = Calendar.current.dateComponents([.hour, .minute], from: timePicker.date)
            UserDefaults.standard.set(Double(percent) / 100, forKey: "valid_chance")
            UserDefaults.standard.set(thinkMinValue, forKey: "think_min")
            UserDefaults.standard.set(thinkMaxValue, forKey: "think_max")
            UserDefaults.standard.set(reviewMinValue, forKey: "review_min")
            UserDefaults.standard.set(reviewMaxValue, forKey: "review_max")
            UserDefaults.standard.set(reviewCorrectMinValue, forKey: "review_correct_min")
            UserDefaults.standard.set(reviewCorrectMaxValue, forKey: "review_correct_max")
            UserDefaults.standard.set(typeMinValue, forKey: "type_min")
            UserDefaults.standard.set(typeMaxValue, forKey: "type_max")
            UserDefaults.standard.set(Double(typoValue) / 100, forKey: "typo_chance")
            UserDefaults.standard.set(Double(pauseValue) / 100, forKey: "type_pause_chance")
            UserDefaults.standard.set(time.hour ?? Self.defaultReminderHour, forKey: "reminder_hour")
            UserDefaults.standard.set(time.minute ?? Self.defaultReminderMinute, forKey: "reminder_minute")
            UserDefaults.standard.set(repeatSelection.value, forKey: "reminder_repeat")
            let weeklyGoalValue = min(99, max(0, Int(weeklyGoalField.text ?? "") ?? 0))
            UserDefaults.standard.set(weeklyGoalValue, forKey: "reminder_weekly_goal")
            UserDefaults.standard.set(keepScreenSwitch.isOn, forKey: "keep_screen_on")
            self.applyConfigToEngine()
            self.applyKeepScreenOn()
            if UserDefaults.standard.bool(forKey: "reminder") {
                self.scheduleReminder()
            }
            controller.dismiss(animated: true)
            self.refreshStats()
        }, for: .touchUpInside)

        buttons.addArrangedSubview(reset)
        buttons.addArrangedSubview(cancel)
        buttons.addArrangedSubview(save)
        stack.addArrangedSubview(buttons)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -40)
        ])

        present(controller, animated: true)
    }

    private func makeNumberField(_ value: String) -> UITextField {
        let field = UITextField()
        field.text = value
        field.keyboardType = .numberPad
        // The app is dark-themed around a classic light UI, so force the light
        // number pad instead of inheriting the system dark keyboard.
        field.keyboardAppearance = .light
        field.textColor = ClassicPalette.ink
        field.font = .systemFont(ofSize: 15)
        field.backgroundColor = .white
        field.layer.cornerRadius = 0
        field.layer.borderWidth = 2
        field.layer.borderColor = ClassicPalette.windowDarker.cgColor
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 1))
        field.leftViewMode = .always
        field.heightAnchor.constraint(equalToConstant: 44).isActive = true
        // The number pad has no return key, so float a classic Done button just
        // above it (see makeDoneAccessory).
        field.inputAccessoryView = makeDoneAccessory()
        return field
    }

    /// Transparent accessory bar with only the beveled Done button, used by the
    /// settings fields and the native login sheet.
    private func makeDoneAccessory() -> UIView {
        let bar = UIView(frame: CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 50))
        bar.backgroundColor = .clear
        bar.autoresizingMask = [.flexibleWidth]
        bar.overrideUserInterfaceStyle = .light

        let done = ClassicButton(
            title: language == "en" ? "Done" : "Gotowe",
            fill: ClassicPalette.window,
            foreground: ClassicPalette.title1
        )
        done.addTarget(self, action: #selector(hideKeyboard), for: .touchUpInside)
        done.translatesAutoresizingMaskIntoConstraints = false
        bar.addSubview(done)
        NSLayoutConstraint.activate([
            done.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -12),
            done.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            done.widthAnchor.constraint(equalToConstant: 104),
            done.heightAnchor.constraint(equalToConstant: 36)
        ])
        return bar
    }

    /// Hides the keyboard from the numeric accessory bar, whatever field (or
    /// presented sheet) currently owns the first responder.
    @objc private func hideKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }

    // MARK: - Native login sheet

    /// The login form is the website's own inputs, so iOS shows its system form
    /// bar there. Detect that page and offer the same classic fields (with the
    /// clean Done accessory) as a native sheet; submitting fills the web form
    /// and clicks its button.
    private func detectLoginPage() {
        guard let webView else { return }
        let script = "!!document.querySelector('#log_email, input[name=\"log_email\"]')"
        webView.evaluateJavaScript(script) { [weak self] result, _ in
            guard let self else { return }
            let onLoginPage = (result as? Bool) ?? false
            guard onLoginPage else {
                self.loginSheetDismissed = false
                return
            }
            guard !self.loginSheetVisible, !self.loginSheetDismissed else { return }
            self.presentLoginSheet()
        }
    }

    private func makeLoginField(placeholder: String, secure: Bool) -> UITextField {
        let field = UITextField()
        field.placeholder = placeholder
        field.textColor = ClassicPalette.ink
        field.font = .systemFont(ofSize: 15)
        field.backgroundColor = .white
        field.layer.cornerRadius = 0
        field.layer.borderWidth = 2
        field.layer.borderColor = ClassicPalette.windowDarker.cgColor
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 1))
        field.leftViewMode = .always
        field.heightAnchor.constraint(equalToConstant: 44).isActive = true
        field.keyboardAppearance = .light
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.isSecureTextEntry = secure
        field.keyboardType = secure ? .default : .emailAddress
        field.textContentType = secure ? .password : .username
        field.returnKeyType = secure ? .go : .next
        field.inputAccessoryView = makeDoneAccessory()
        return field
    }

    private func presentLoginSheet() {
        guard !loginSheetVisible, presentedViewController == nil else { return }
        loginSheetVisible = true
        webView?.endEditing(true)

        let controller = UIViewController()
        controller.view.backgroundColor = ClassicPalette.window

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        controller.view.addSubview(stack)

        let heading = UILabel()
        heading.text = label(58)
        heading.textColor = ClassicPalette.ink
        heading.font = .boldSystemFont(ofSize: 18)
        stack.addArrangedSubview(heading)

        let email = makeLoginField(placeholder: label(60), secure: false)
        stack.addArrangedSubview(email)
        let password = makeLoginField(placeholder: label(61), secure: true)
        stack.addArrangedSubview(password)

        let buttons = UIStackView()
        buttons.axis = .horizontal
        buttons.spacing = 10
        buttons.distribution = .fillEqually

        let cancel = ClassicButton(title: label(15), fill: ClassicPalette.window, foreground: .black)
        cancel.heightAnchor.constraint(equalToConstant: 44).isActive = true
        cancel.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.loginSheetVisible = false
            self.loginSheetDismissed = true
            controller.dismiss(animated: true)
        }, for: .touchUpInside)

        let submit = ClassicButton(title: label(59), fill: ClassicPalette.title1, foreground: .white)
        submit.heightAnchor.constraint(equalToConstant: 44).isActive = true
        submit.addAction(UIAction { [weak self] _ in
            self?.submitLogin(email: email.text ?? "", password: password.text ?? "")
        }, for: .touchUpInside)

        buttons.addArrangedSubview(cancel)
        buttons.addArrangedSubview(submit)
        stack.addArrangedSubview(buttons)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.trailingAnchor, constant: -20)
        ])

        present(controller, animated: true) { [weak controller] in
            controller?.presentationController?.delegate = self
        }
    }

    private func submitLogin(email: String, password: String) {
        guard let webView else { return }
        let emailJSON = Self.jsonString(email)
        let passwordJSON = Self.jsonString(password)
        let script = """
        (function(){
            function setValue(el, value){
                if(!el) return false;
                var proto = el.tagName === 'TEXTAREA' ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
                var setter = Object.getOwnPropertyDescriptor(proto, 'value').set;
                setter.call(el, value);
                el.dispatchEvent(new Event('input', {bubbles:true}));
                el.dispatchEvent(new Event('change', {bubbles:true}));
                return true;
            }
            var email = document.querySelector('#log_email, input[name="log_email"]');
            var pass = document.querySelector('#log_password, input[name="log_password"]');
            if(!email || !pass) return false;
            setValue(email, \(emailJSON));
            setValue(pass, \(passwordJSON));
            var button = document.querySelector('#main-container form button[type="submit"], form button[type="submit"], button[type="submit"]');
            if(button){ button.click(); return true; }
            var form = email.form || pass.form;
            if(form){ form.submit(); return true; }
            return false;
        })()
        """
        webView.evaluateJavaScript(script) { [weak self] result, _ in
            guard let self else { return }
            guard (result as? Bool) ?? false else { return }
            self.loginSheetVisible = false
            self.loginSheetDismissed = true
            self.presentedViewController?.dismiss(animated: true)
        }
    }

    private static func jsonString(_ value: String) -> String {
        if let data = try? JSONEncoder().encode(value),
           let text = String(data: data, encoding: .utf8) {
            return text
        }
        return "\"\""
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        loginSheetVisible = false
        loginSheetDismissed = true
    }

    private func makeFieldLabel(_ text: String) -> UILabel {
        let view = UILabel()
        view.text = text
        view.textColor = ClassicPalette.ink
        view.font = .boldSystemFont(ofSize: 13)
        return view
    }

    private func makeSectionLabel(_ text: String) -> UILabel {
        let view = UILabel()
        view.text = text
        view.textColor = ClassicPalette.title1
        view.font = .boldSystemFont(ofSize: 15)
        return view
    }

    /// Values offered for the reminder frequency, matching the desktop select.
    private let reminderRepeatValues = [0, 15, 30, 60, 120, 180]

    private func reminderRepeatOptions() -> [(String, Int)] {
        reminderRepeatValues.enumerated().map { (label(44 + $0.offset), $0.element) }
    }

    private func repeatTitle(_ minutes: Int) -> String {
        let index = reminderRepeatValues.firstIndex(of: minutes) ?? 0
        return label(44 + index)
    }

    /// A classic beveled button that opens a dropdown menu of choices.
    private func makeDropdown(
        title: String,
        options: [(String, Int)],
        selection: DropdownSelection
    ) -> ClassicButton {
        let button = ClassicButton(title: title, fill: ClassicPalette.window, foreground: .black)
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true
        button.showsMenuAsPrimaryAction = true
        button.menu = UIMenu(children: options.map { option in
            UIAction(
                title: option.0,
                state: option.1 == selection.value ? .on : .off
            ) { [weak button] _ in
                selection.value = option.1
                button?.setTitle(option.0, for: .normal)
            }
        })
        return button
    }

    /// Restores every setting to its default, keeping the language and login.
    private func resetToDefaults() {
        let defaults = UserDefaults.standard
        defaults.set(0.8, forKey: "valid_chance")
        defaults.set(2000, forKey: "click_min")
        defaults.set(4500, forKey: "click_max")
        defaults.set(2000, forKey: "nav_min")
        defaults.set(4500, forKey: "nav_max")
        defaults.set(1500, forKey: "think_min")
        defaults.set(4000, forKey: "think_max")
        defaults.set(2500, forKey: "review_min")
        defaults.set(5500, forKey: "review_max")
        defaults.set(500, forKey: "review_correct_min")
        defaults.set(1200, forKey: "review_correct_max")
        defaults.set(90, forKey: "type_min")
        defaults.set(230, forKey: "type_max")
        defaults.set(0.15, forKey: "typo_chance")
        defaults.set(0.12, forKey: "type_pause_chance")
        defaults.set(Self.defaultReminderHour, forKey: "reminder_hour")
        defaults.set(Self.defaultReminderMinute, forKey: "reminder_minute")
        defaults.set(0, forKey: "reminder_repeat")
        defaults.set(0, forKey: "reminder_weekly_goal")
        defaults.set(false, forKey: "keep_screen_on")
    }

    // MARK: - Statistics

    /// Statistics menu: the same week/month/year/all panel as the desktop app.
    @objc private func openStatistics() {
        let controller = UIViewController()
        controller.view.backgroundColor = ClassicPalette.window
        controller.title = label(28)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        controller.view.addSubview(stack)

        let heading = UILabel()
        heading.text = label(28)
        heading.textColor = ClassicPalette.ink
        heading.font = .boldSystemFont(ofSize: 18)
        stack.addArrangedSubview(heading)

        let selector = UISegmentedControl(items: [label(29), label(30), label(31), label(32)])
        selector.selectedSegmentIndex = 0
        selector.selectedSegmentTintColor = ClassicPalette.title1
        selector.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        selector.setTitleTextAttributes([.foregroundColor: ClassicPalette.ink], for: .normal)
        stack.addArrangedSubview(selector)

        let grid = UILabel()
        grid.numberOfLines = 0
        grid.textColor = ClassicPalette.ink
        grid.font = .systemFont(ofSize: 14)
        grid.text = label(42)
        stack.addArrangedSubview(grid)

        let close = ClassicButton(title: label(43), fill: ClassicPalette.window, foreground: .black)
        close.heightAnchor.constraint(equalToConstant: 44).isActive = true
        close.addAction(UIAction { _ in controller.dismiss(animated: true) }, for: .touchUpInside)
        stack.addArrangedSubview(close)

        let periods = ["week", "month", "year", "all"]
        selector.addAction(UIAction { [weak self] _ in
            self?.renderStatistics(grid, period: periods[selector.selectedSegmentIndex])
        }, for: .valueChanged)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.trailingAnchor, constant: -20)
        ])

        present(controller, animated: true)
        renderStatistics(grid, period: periods[0])
    }

    private func renderStatistics(_ grid: UILabel, period: String) {
        let script = "(function(){try{return window.__instalingBotEngine?"
            + "window.__instalingBotEngine.getStats().periods['\(period)']:null;}"
            + "catch(e){return null;}})()"
        webView?.evaluateJavaScript(script) { [weak self] result, _ in
            guard let self, let summary = result as? [String: Any] else { return }
            let answers = summary["answers"] as? Int ?? 0
            let percent = summary["percent"] as? Int ?? 0
            let durationMs = (summary["durationMs"] as? NSNumber)?.doubleValue ?? 0
            let minutes = Self.formatMinutes(durationMs)
            var lines: [String] = []
            lines.append("\(self.label(34)): \(summary["sessions"] as? Int ?? 0)")
            lines.append("\(self.label(35)): \(answers)")
            lines.append("\(self.label(36)): \(summary["correct"] as? Int ?? 0)")
            lines.append("\(self.label(37)): \(summary["wrong"] as? Int ?? 0)")
            lines.append("\(self.label(38)): \(answers > 0 ? "\(percent)%" : "—")")
            lines.append("\(self.label(39)): \(summary["newWords"] as? Int ?? 0)")
            lines.append("\(self.label(40)): \(minutes)")
            lines.append("\(self.label(41)): \(summary["activeDays"] as? Int ?? 0)")
            grid.text = lines.joined(separator: "\n")
        }
    }

    private static func formatMinutes(_ millis: Double) -> String {
        let total = max(0, Int((millis / 60000).rounded()))
        if total < 60 { return "\(total) min" }
        let hours = total / 60
        let minutes = total % 60
        return minutes > 0 ? "\(hours) h \(minutes) min" : "\(hours) h"
    }

    private func applyConfigToEngine() {
        let script = "window.__instalingBotEngine && window.__instalingBotEngine.setConfig({"
            + "valid_chance:\(validChance),"
            + "delays:{click_min:\(clickMin),click_max:\(clickMax),"
            + "nav_min:\(navMin),nav_max:\(navMax),"
            + "think_min:\(thinkMin),think_max:\(thinkMax),"
            + "review_min:\(reviewMin),review_max:\(reviewMax),"
            + "review_correct_min:\(reviewCorrectMin),review_correct_max:\(reviewCorrectMax),"
            + "type_min:\(typeMin),type_max:\(typeMax),"
            + "type_pause_chance:\(pauseChance),typo_chance:\(typoChance)}})"
        webView?.evaluateJavaScript(script)
    }

    /// Reads the engine statistics so the mobile shells show the same
    /// today/accuracy/streak summary as the desktop app.
    private func refreshStats() {
        webView?.evaluateJavaScript(
            "(function(){try{return window.__instalingBotEngine?"
                + "window.__instalingBotEngine.getStats():null;}catch(e){return null;}})()"
        ) { [weak self] result, _ in
            guard let self, let stats = result as? [String: Any] else { return }
            let today = stats["today"] as? [String: Any] ?? [:]
            let total = stats["total"] as? [String: Any] ?? [:]
            let thisWeek = stats["thisWeek"] as? [String: Any] ?? [:]
            let weekSessions = thisWeek["sessions"] as? Int ?? 0
            if let weekKey = thisWeek["from"] as? String {
                // Mirror the count so scheduleReminder can honour the goal
                // without reading the WebView.
                UserDefaults.standard.set(weekSessions, forKey: "week_sessions")
                UserDefaults.standard.set(weekKey, forKey: "week_key")
            }
            let answered = today["answers"] as? Int ?? 0
            let correct = today["correct"] as? Int ?? 0
            let percent = total["accuracy"] as? Int ?? 0
            let streak = stats["streak"] as? Int ?? 0
            let english = self.language == "en"
            var line = english
                ? "Today: \(answered) answers, \(correct) correct · Accuracy: \(percent)%"
                : "Dziś: \(answered) odpowiedzi, \(correct) poprawnych · Skuteczność: \(percent)%"
            if streak > 1 {
                line += english ? " · Streak: \(streak) days" : " · Seria: \(streak) dni"
            }
            let goal = self.reminderWeeklyGoal
            if goal > 0 {
                line += " · \(self.label(57)): \(weekSessions)/\(goal)"
            }
            self.statsLabel.text = line
            self.statsLabel.isHidden = false
        }
    }

    // MARK: - Reminders

    @objc private func toggleReminder() {
        let enabled = !UserDefaults.standard.bool(forKey: "reminder")
        UserDefaults.standard.set(enabled, forKey: "reminder")
        if enabled {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    if granted {
                        self.scheduleReminder()
                    } else {
                        UserDefaults.standard.set(false, forKey: "reminder")
                    }
                    self.refreshReminderButton()
                }
            }
        } else {
            UNUserNotificationCenter.current().removePendingNotificationRequests(
                withIdentifiers: Self.reminderIdentifiers
            )
        }
        refreshReminderButton()
    }

    /// Queues the reminder notifications. With `repeat_minutes` at 0 it fires
    /// once a day; otherwise it repeats every N minutes. Either way the batch
    /// stops mattering as soon as a session finishes today, because finishing a
    /// session clears the queue and reschedules from tomorrow.
    private func scheduleReminder(fromTomorrow: Bool = false) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: Self.reminderIdentifiers)
        guard UserDefaults.standard.bool(forKey: "reminder") else { return }
        let now = Date()
        let goal = reminderWeeklyGoal
        let goalMet = goal > 0 && weekSessionsThisWeek >= goal
        if !fromTomorrow, !goalMet,
           UserDefaults.standard.string(forKey: "last_session_date") == Self.dateKey(now) {
            return
        }

        let english = language == "en"
        let content = UNMutableNotificationContent()
        content.title = english ? "Time for today's InstaLing session" : "Czas na dzisiejszą sesję na InstaLing"
        content.body = english
            ? "Open instaling-bot and start a session. You can turn this reminder off in the app."
            : "Otwórz instaling-bot i rozpocznij sesję. Przypomnienie wyłączysz w aplikacji."
        content.sound = .default

        // A met weekly goal silences the rest of the week: the next reminder
        // starts on Monday. Otherwise keep the daily/repeat schedule.
        var fireDate: Date
        if goalMet {
            fireDate = Self.nextMondayDate(hour: reminderHour, minute: reminderMinute, from: now)
        } else {
            let calendar = Calendar.current
            fireDate = calendar.date(
                bySettingHour: reminderHour, minute: reminderMinute, second: 0, of: now
            ) ?? now
            if fromTomorrow || fireDate <= now {
                fireDate = calendar.date(byAdding: .day, value: 1, to: fireDate) ?? fireDate
            }
        }

        let calendar = Calendar.current
        let repeatMinutes = reminderRepeat
        let step = repeatMinutes > 0 ? repeatMinutes * 60 : 24 * 60 * 60

        for index in 0..<Self.maxReminderRequests {
            let components = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute], from: fireDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: "\(Self.reminderIdentifierPrefix).\(index)",
                content: content,
                trigger: trigger
            )
            center.add(request, withCompletionHandler: nil)
            fireDate = calendar.date(byAdding: .second, value: step, to: fireDate) ?? fireDate
        }
    }

    /// Sessions recorded since Monday, mirrored from the engine.
    private var weekSessionsThisWeek: Int {
        guard UserDefaults.standard.string(forKey: "week_key") == Self.weekKey() else { return 0 }
        return max(0, UserDefaults.standard.integer(forKey: "week_sessions"))
    }

    /// Days since Monday (ISO week): Monday = 0 … Sunday = 6.
    private static func daysSinceMonday(_ date: Date = Date()) -> Int {
        let weekday = Calendar.current.component(.weekday, from: date) // Sunday = 1 … Saturday = 7
        return (weekday + 5) % 7
    }

    /// Monday of the current week as a yyyy-MM-dd key.
    private static func weekKey(_ date: Date = Date()) -> String {
        let calendar = Calendar.current
        let monday = calendar.date(
            byAdding: .day, value: -daysSinceMonday(date), to: calendar.startOfDay(for: date)
        ) ?? date
        return dateKey(monday)
    }

    /// Next Monday at the reminder time (today counts as next week).
    private static func nextMondayDate(hour: Int, minute: Int, from now: Date = Date()) -> Date {
        let calendar = Calendar.current
        let since = daysSinceMonday(now)
        let until = since == 0 ? 7 : 7 - since
        let day = calendar.date(byAdding: .day, value: until, to: calendar.startOfDay(for: now)) ?? now
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }

    /// Mirrors the engine's Monday-start weekly count into UserDefaults so the
    /// reminder scheduler can honour the goal without reading the WebView.
    private func syncWeekProgress(completion: (() -> Void)? = nil) {
        guard let webView else {
            completion?()
            return
        }
        webView.evaluateJavaScript(
            "(function(){try{var s=window.__instalingBotEngine&&window.__instalingBotEngine.getStats();"
                + "return s?s.thisWeek:null;}catch(e){return null;}})()"
        ) { result, _ in
            if let week = result as? [String: Any],
               let sessions = week["sessions"] as? Int,
               let from = week["from"] as? String {
                UserDefaults.standard.set(sessions, forKey: "week_sessions")
                UserDefaults.standard.set(from, forKey: "week_key")
            }
            completion?()
        }
    }

    private static func dateKey(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    private func refreshReminderButton() {
        let enabled = UserDefaults.standard.bool(forKey: "reminder")
        reminderButton.fillColor = enabled ? ClassicPalette.green : ClassicPalette.window
        reminderButton.setTitleColor(enabled ? .white : .black, for: .normal)
    }

    // MARK: - Updates

    private func checkForUpdate() {
        var request = URLRequest(url: Self.apiURL)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("instaling-bot-mobile", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 8

        URLSession.shared.dataTask(with: request) { [weak self] data, response, _ in
            guard let data,
                  let http = response as? HTTPURLResponse,
                  http.statusCode == 200,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tag = json["tag_name"] as? String
            else { return }

            let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "4.2.0"
            guard Self.isNewer(tag, than: current) else { return }

            DispatchQueue.main.async {
                self?.updateButton.isHidden = false
                self?.updateButton.setTitle("\(self?.label(9) ?? "Update") \(tag)", for: .normal)
            }
        }.resume()
    }

    private static func isNewer(_ remoteTag: String, than current: String) -> Bool {
        let remote = remoteTag.replacingOccurrences(of: "^v", with: "", options: .regularExpression)
            .split(whereSeparator: { $0 == "." || $0 == "-" })
            .compactMap { Int($0) }
        let local = current.split(whereSeparator: { $0 == "." || $0 == "-" }).compactMap { Int($0) }
        for index in 0..<min(remote.count, local.count) where remote[index] != local[index] {
            return remote[index] > local[index]
        }
        return remote.count > local.count
    }
}

/// Mutable holder for a dropdown's current value, shared between the menu
/// actions and the settings screen.
private final class DropdownSelection {
    var value: Int
    init(_ value: Int) {
        self.value = value
    }
}
