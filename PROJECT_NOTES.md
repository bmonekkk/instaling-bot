# instaling-bot — project notes / developer handoff

Short, practical overview of what this project is, how it works, and what to do next.

## What it is

A desktop app, a Node.js CLI bot and three mobile shells that share the same answer engine to:

1. log in to `instaling.pl`,
2. start/continue a vocabulary session,
3. answer the questions,
4. remember correct translations in a local JSON file.

The desktop app wraps the engine in Electron and bundles Chrome for Testing. The CLI remains fully supported, especially for Linux and terminal users. Mobile ships as an Android WebView APK, an unsigned iOS WKWebView IPA and a userscript; all three bundle `mobile/engine/` and `src/core/`. Desktop and CLI share config and `SavedWords.json`; mobile keeps words in WebView/GM storage and never reads `Config.json`.

It is **not** an official InstaLing tool. Educational project, ISC license, use at your own risk.

## Where everything lives

| Thing | Location |
|---|---|
| Local repo | `/Users/bmonek/Projects/instaling-bot` |
| Your fork | https://github.com/bmonekkk/instaling-bot |
| Upstream | https://github.com/PanSzelescik/instaling-bot |
| Latest release | https://github.com/bmonekkk/instaling-bot/releases/latest (v4.5.0) |
| Landing page | https://bmonekkk.github.io/instaling-bot/ |
| Remote `origin` | your fork (`bmonekkk/instaling-bot`) |
| Remote `upstream` | `PanSzelescik/instaling-bot` |
| Release workflow | `.github/workflows/release.yml` |
| Windows installer (local build) | `dist/instaling-bot-4.5.0-setup-win64.exe` (gitignored) |
| Mobile assets | `mobile/android/.../app-release.apk`, `mobile/ios/build/...ipa`, `dist/instaling-bot.user.js` |
| Mobile plan | `MOBILE_PLAN.md` |

## Stack

- Node.js 22+ (tested on 26)
- Puppeteer 25 (`puppeteer` downloads Chrome for Testing for the CLI)
- Electron 45 (`desktop/`)
- electron-builder 26 (NSIS for Windows, PKG for macOS)
- CommonJS (`require`), no TypeScript; desktop/CLI need no build step
- esbuild 0.25 bundles the userscript and `core.js` for the APK/IPA
- Android: plain Java WebView (no AndroidX), AGP 8.7.3, Gradle 8.13, minSdk 24, targetSdk 35
- iOS: UIKit + WKWebView, iOS 16+, XcodeGen project (`mobile/ios/project.yml`)
- jsdom 26 for the mobile engine tests
- `chalk` (console colors) — the only runtime dependency besides Puppeteer
- Chrome for Testing is copied into `resources/browser/` for desktop installers
- No database — words are a JSON array

## Repository layout

```
src/
  core/         browser-safe shared code: random, typing, answer choice, mistakes, selectors
  main.js       desktop/CLI engine: launch browser, login, session, answer loop, events, graceful stop
  helpers.js    DOM helpers: click/type, human typing, delays, cookie consent, diagnostics
  config.js     loads Config.json (INSTALING_CONFIG aware), normalizes credentials
  urls.js       validates sites.login and resolves it to the canonical login page
  words.js      SavedWords.json lookup/save (INSTALING_ROOT aware, lazy load)
  control.js    stop-request flag shared by the runner and the engine
  mistakes.js   wrong-answer strategies: blank / wrong saved word / misspelling
  reminder.js   daily reminder state, repeat interval, schedule check and native notifications
  stats.js      daily session aggregates and week/month/year/all summaries
  update.js     GitHub release check and version comparison
  printer.js    console logging helpers
bin/
  instaling-bot.js  CLI entry: start, stats, remind, update-check, help, version
install.sh      one-command CLI installer (downloads the branch, npm install, launcher)
desktop/
  main.js       Electron main process: paths, config migration, IPC, child bot process, logs
  preload.js    contextBridge API exposed to the renderer
  runner.js     child process entry: listens for stop, runs src/main.js
  renderer/     retro UI (index.html, styles.css, renderer.js, i18n.js PL/EN dictionary)
scripts/
  prepare-browser.js   copies Chrome for Testing into resources/browser + manifest.json
  ensure-electron.js   postinstall fallback that downloads the Electron runtime
  remind.js            CLI reminder loop (shares config and state with the desktop app)
  check-updates.js     CLI update check against GitHub releases
  sync-wiki.sh         pushes wiki/ to the GitHub wiki repository
  build-mobile.js      esbuild: userscript + APK/IPA core.js assets
  generate-icons.py    iOS AppIcon + Android mipmaps without external deps
  generate-icon.ps1    Windows-only icon generator for build/icon.png
mobile/
  engine/       shared DOM adapter, tick-based session engine, PL/EN strings, mobile selectors
  userscript/   floating panel entry, GM storage, autostart
  android/      Java WebView activity, AlarmManager reminder, BootReceiver, Gradle project
  ios/          AppDelegate, MainViewController, WKWebView bridge, notification scheduling
test/
  core.test.js          shared RNG/typing/answer strategies
  mobile-engine.test.js jsdom sessions, mistakes, missing forms, resume after reload
  stats.test.js         stats aggregation, period windows and normalization
  reminder.test.js      reminder schedule, repeat interval and state helpers
  update.test.js        version comparison and the stubbed release check
wiki/           source for the GitHub wiki (Home, Installation, CLI, Configuration, ...)
.github/
  workflows/    release.yml, ci.yml, codeql.yml
  ISSUE_TEMPLATE/, DISCUSSION_TEMPLATE/, dependabot.yml, FUNDING.yml
  RELEASE_NOTES_v*.md
config/
  Config.json             real CLI config (gitignored, contains credentials)
  Config.defaults.json    template committed to git
  SavedWords.json         learned words for CLI (gitignored)
  SavedWords.defaults.json
docs/           GitHub Pages landing page (index.html, robots.txt, sitemap.xml)
pages/          HTML dumps from the last run (gitignored, diagnostics)
screenshots/    PNG dumps from the last run (gitignored, diagnostics)
resources/      generated bundled browser (gitignored)
build/          icon.png tracked; electron-builder resources
dist/           generated installers (gitignored)
electron-builder.yml
```

## Desktop data paths

`desktop/main.js` stores everything under `app.getPath('userData')`:

- Windows: `%APPDATA%\instaling-bot`
- macOS: `~/Library/Application Support/instaling-bot`

```
config/Config.json        settings + credentials (merged with new defaults on upgrade)
config/SavedWords.json    learned translations
reminder-state.json       lastSession / lastNotified used by the daily reminder
logs/last-run.log         full log of the last run
pages/                    diagnostic HTML
screenshots/              diagnostic PNG
```

On first run the app copies `config/Config.defaults.json` and `config/SavedWords.defaults.json` from the app bundle. Existing values are never overwritten; missing keys are added. Unknown keys are preserved, so hand-editing the file is safe.

## Runtime flow

### CLI

```
npm start
  └─ node src/main.js
      ├─ canLogin()                     credentials present?
      ├─ start()
      │   ├─ patch child_process.spawn  Windows: make Chrome window visible
      │   ├─ puppeteer.launch()         headful if show_browser=true
      │   ├─ block ad/consent hosts     request interception
      │   └─ stealth tweaks             remove --enable-automation, hide webdriver
      ├─ login()
      │   ├─ goto login page
      │   ├─ dismissConsent()           Google Funding Choices overlay
      │   ├─ typeExact()                fast credentials + value check
      │   ├─ click submit + wait nav
      │   ├─ retry once if the site rejects the submit
      │   └─ detect "login failed" text / login URL
      ├─ startSession()
      │   ├─ close streak popup (optional, quickClick)
      │   ├─ click start-session button (short nav timeout)
      │   ├─ continue old session OR start new one
      │   └─ wait for answer/new-word form
      ├─ loop: answerQuestion()
      │   ├─ read usage example + Polish translation
      │   ├─ getWord() from SavedWords.json
      │   ├─ if new-word screen → "don't know" → reveal answer → next
      │   ├─ else type() the saved translation (respects valid_chance)
      │   ├─ 1/3 blank answer
      │   ├─ 1/3 wrong saved translation (fallback: misspelling)
      │   ├─ 1/3 plausible misspelling
      │   ├─ click check, read correct answer (fallback to known translation)
      │   ├─ insertWord() if it was new
      │   └─ click next word
      └─ handleStop()
          ├─ return to main page (optional)
          ├─ saveWords()
          ├─ markSessionDone()          reminder state: today counts as done
          ├─ close browser
          └─ emit finished + resolve exit code
```

`src/main.js` exports the completion promise. When run directly (`require.main === module`) it exits with that code; when required by `desktop/runner.js` it lets the runner exit. The CLI also prints a one-line update notice on start by calling `src/update.js`.

### Desktop

```
npm run desktop
  └─ electron .
      └─ desktop/main.js
          ├─ initPaths()                userData/config, logs, defaults
          ├─ ensureDataFiles()          copy defaults, merge new config keys
          ├─ registerIpc()              get-state, save-settings, start, stop, folders, window, updates
          ├─ createWindow()             frameless retro BrowserWindow + preload API
          ├─ updateTray()               tray icon + context menu (template glyph on macOS)
          ├─ hideToTray()               destroy the renderer, keep the main process alive
          ├─ setDockVisible()           switch macOS Dock icon on/off
          ├─ startReminderLoop()        check every 60 s, notify once per day
          ├─ startUpdateChecks()        GitHub release check on start + every 6 h
          └─ bot:start
              ├─ saveSettings()         validate + clamp values, write Config.json
              ├─ resolveBundledBrowser() read resources/browser/manifest.json
              └─ fork(desktop/runner.js, {ELECTRON_RUN_AS_NODE: '1'})
                     ├─ env INSTALING_ROOT, INSTALING_CONFIG
                     ├─ env INSTALING_CHROME, PUPPETEER_EXECUTABLE_PATH
                     ├─ env PUPPETEER_CACHE_DIR
                     └─ require('../src/main.js')
```

IPC/event flow:

- The engine calls `notify(event, payload)` → `process.send({type: 'bot-event', ...})`.
- `desktop/main.js` turns `answer`, `answered`, `new-word`, `phase`, `error` and `finished` into counters/status, writes `logs/last-run.log`, and broadcasts `bot:status`.
- Renderer receives `bot:log`, `bot:status`, `bot:clear-log`, `window:maximized`, `app:update-available` and `app:reminder`. Log lines carry an increasing `seq`; the main process keeps the last 2000 in `logBuffer` and a recreated window replays them via `app:get-log-buffer`, so closing to tray does not lose the console.
- Stop: renderer → `bot:stop` → `requestStop()` sends `{type: 'stop'}` to the child → `src/control.js` flag → engine saves words, closes Chrome and exits. A 15 s watchdog kills the child if it does not stop.
- Closing the window while the bot runs triggers `before-quit`: request stop, wait up to 12 s, then kill the child. With `background.run_in_tray` the window is **destroyed** (not hidden) by `hideToTray()` and `window-all-closed` keeps the app alive; the tray icon recreates the window on demand. On macOS this also calls `app.setActivationPolicy('accessory')` + `app.dock.hide()`, and the window path restores the Dock icon.
- Tray notifications: a bot run that finishes while no window is visible (for example started from the tray menu) shows a native notification with the answer/correct counts (or the error). Clicking it opens the window. The notification is skipped when the window is visible or when the same run was already announced. Since 4.3.3, if the native API fails on macOS (unsigned builds), `postNotification()` re-sends it through `osascript`.
- Reminder: `src/reminder.js` owns `reminder-state.json`. `checkReminder()` compares `reminder.time` with local time, skips when `lastSession` or `lastNotified` is today, shows an OS notification plus `app:reminder`, then calls `markNotified()`. `markSessionDone()` runs when a bot process ends with code 0 and at least one answer (the CLI does the same in `handleStop()`).
- Updates: `src/update.js` `checkLatestRelease()` calls the GitHub API. The result is exposed through `app:check-updates` / `app:update-status`; the renderer shows a banner whose **Pobierz** button opens `html_url`. Nothing is downloaded or installed automatically.

### Mobile

```
build-mobile.js
  ├─ esbuild mobile/userscript/entry.js       → dist/instaling-bot.user.js
  ├─ esbuild mobile/engine/browser.js         → android/app/src/main/assets/core.js
  └─ esbuild mobile/engine/browser.js         → ios/InstalingBot/Resources/core.js

Android MainActivity
  ├─ WebView loads https://instaling.pl/ (cookies persist; flushed on pause/destroy)
  ├─ onPageFinished → evaluate core.js → InstalingBot.create({config}) → resume()
  ├─ JS posts events through InstalingBotNative.postEvent(json)
  ├─ toolbar: PL/EN, reminder, ⚙ settings, ☕ Ko-fi, Start, Stop; update check via GitHub API
  ├─ settings dialog: valid_chance + all timing controls (click/type/pause/typo),
  │   reminder hour/minute + repeat → prefs + setConfig()
  ├─ stats line from engine.getStats() (today, accuracy, streak)
  ├─ AlarmManager reminder (repeat every N minutes, stops once today's session is done via
  │   dateKey(Calendar)/last_session_date) + ReminderReceiver + BootReceiver
  └─ intents instalingbot://start|stop → start()/stop()

iOS MainViewController
  ├─ WKUserScript (core.js + boot with persisted config) at documentEnd, main frame only
  ├─ engine posts JSON through webkit.messageHandlers.instalingBot
  ├─ toolbar: PL/EN, reminder, ⚙ settings, ☕ Ko-fi, Start, Stop; update check via URLSession
  ├─ settings sheet: valid_chance + all timing controls (click/type/pause/typo),
  │   reminder hour/minute + repeat → UserDefaults + setConfig()
  ├─ stats line from engine.getStats()
  ├─ bounded batch of one-shot local notifications (rebuilt when settings change;
  │   stops once last_session_date is today)
  └─ AppDelegate open URL → requestStart()/requestStop()
```

The mobile engine is **tick-based**, not a long `while` loop: instaling.pl performs a real navigation after "check", which destroys the JS context. Each page load resumes the persisted run (`instalingBot.run` in WebView storage or GM storage). Before clicking "check" the engine stores `pending` (polish, typed answer, known translation, sentence, mistake); the result page reads `#word`, saves the word, updates counters and clears `pending`. Without this, answers were lost on every reload.

**Ko-fi support entry points.** Desktop uses `KOFI_URL` in the tray menu and the settings panel. Android (`KOFI_URL` + `kofiButton`, label `L_KOFI`) and iOS (`kofiURL` + `kofiButton`, label index 56) add a `☕` title-bar button; the userscript adds a second `.kofi` footer link with the `panel.support` string (PL/EN). All of them open `https://ko-fi.com/bmonekkk` externally — never inside the WebView — and are UI-only, so they carry no version bump.

## The important fixes (don't regress these)

1. **Cookie consent overlay** — Google Funding Choices renders a dialog over the login form. `fundingchoicesmessages.google.com` is blocked, and `dismissConsent()` clicks `.fc-cta-do-not-consent` as a fallback.
2. **Windows hidden window** — Puppeteer hardcodes `windowsHide: true` in `@puppeteer/browsers`. `src/main.js` monkey-patches `child_process.spawn` before requiring Puppeteer so Chrome appears in the taskbar when `show_browser` is true.
3. **Selectors change** — never rely on one selector. `SELECTORS` in `main.js` holds arrays; `findSelector()` returns the first match.
4. **`isVisible()` semantics** — must return `true` when visible. An older fork had this inverted.
5. **Saved words path** — `ROOT` in `helpers.js` and `words.js` honors `INSTALING_ROOT`; the CLI falls back to the project root. Never use `process.cwd()`.
6. **Config compatibility** — `src/config.js` accepts both `credentials.login/password` and old top-level `login/password`, and honors `INSTALING_CONFIG`.
7. **Login reliability** — credentials use `typeExact()` (fast, verified, direct-value fallback), and a rejected submit is retried once. Do not replace it with the humanized typer.
8. **Typo results** — for a "Literówka" result InstaLing may leave `#word` empty. `answerQuestion()` falls back to the translation it already knows instead of throwing.
9. **Navigation clicks** — `clickAndWait()` is called with a short timeout (2.5 s) for session buttons; the following `findSelector()` waits for the real content. Do not restore the old 8–15 s waits.
10. **Bundled Chrome path** — the desktop passes `INSTALING_CHROME`/`PUPPETEER_EXECUTABLE_PATH`; the manifest must stay at `resources/browser/manifest.json` and its path must be relative to that directory.
11. **asar disabled** — `electron-builder.yml` uses `asar: false` because `desktop/runner.js` and `src/` are loaded as normal files by the forked child process. Do not turn asar on without testing the packaged app.
12. **Packaged dependencies** — electron-builder must not include Electron/electron-builder dev dependencies. The `package.json` file list keeps runtime deps only; `dist/win-unpacked/resources/app/node_modules` should stay small.
13. **IPC safety** — `contextIsolation: true`, `nodeIntegration: false`, `sandbox: true`; every handler calls `assertSender()` and external links are restricted to `https://`.
14. **Randomized errors** — `valid_chance` failure must stay an equal 1/3 split between blank, wrong saved word and misspelling (`src/mistakes.js`). `pickWrongTranslation()` must skip the correct answer and return `null` when there is no other word so the caller can fall back to a misspelling.
15. **Reminder state** — never mark a reminder as sent before the notification is attempted, and never remind when `lastSession` is today. Desktop state lives in `userData`, the CLI uses the project root; both call the same helpers in `src/reminder.js`.
16. **Updates stay manual** — installers are unsigned, so `src/update.js` only reports the latest release and its URL. Do not add silent download/install without also adding code signing and testing it on both platforms.
17. **Destroy, don't hide, in tray mode** — `hideToTray()` destroys the BrowserWindow and nulls it so the renderer process exits (the shared GPU/network processes stay at idle). Do not replace it with `mainWindow.hide()`; that was the ~150 MB background footprint. The main process must keep the bot child, reminder loop and tray alive, and `showWindow()` must recreate the window and replay the log buffer.
18. **Log replay after window recreation** — every log line gets a `seq`; the renderer ignores out-of-order/duplicate sequences. `clear log` clears both the DOM and the main-process buffer, otherwise old lines come back when the window reopens.
19. **macOS tray glyph** — `templateTrayIcon()` paints `TRAY_GLYPH` into a 16×16/32×32 bitmap and calls `setTemplateImage(true)`. Do not go back to the coloured `build/icon.png` on macOS; a template image is what makes the icon readable in light and dark menu bars.
20. **Dock visibility** — in tray mode macOS uses `setActivationPolicy('accessory')` + `dock.hide()`; showing the window restores `regular` + `dock.show()`. Keep both calls paired, otherwise the app either stays in the Dock or cannot get focus.
21. **Isolated testing** — set `INSTALING_DESKTOP_DATA=/tmp/whatever` to redirect the whole Electron profile (config, cache, `reminder-state.json`) away from the real user data. Do not test by overriding `HOME`; Electron ignores it for `userData`.
22. **Mobile pending answers** — never remove `state.pending`/`completePending()`. The site reloads on "check", so counting the answer only on the answer page loses data. `test/mobile-engine.test.js` covers both the no-reload and reload paths.
23. **Tick scheduling** — `tick()` performs one page step, sets `busy`, then schedules the next tick. Do not turn it into a synchronous loop: navigation can interrupt any pending promise, and the fresh page must resume from storage.
24. **No credentials on mobile** — the shells must not read `Config.json` or ask for a password. They reuse the website session in the WebView. Keep the login-page guard in `startSession()`.
25. **Mobile assets are generated** — `mobile/android/app/src/main/assets/core.js` and `mobile/ios/InstalingBot/Resources/core.js` are gitignored build outputs. Run `npm run build:mobile` before Gradle/XcodeGen; CI does this in every mobile job.
26. **Unsigned builds** — Android falls back to the debug key when `ANDROID_KEYSTORE_*` is missing, and iOS is built with `CODE_SIGNING_ALLOWED=NO`. Do not add store signing assumptions without testing SideStore/AltStore.
27. **External links stay external** — the Ko-fi buttons/links (desktop tray + settings, APK/IPA title bar, userscript footer) and the update button must open the system browser, never navigate the WebView or the Electron window. On Android keep `openExternally()`, on iOS `UIApplication.shared.open`, and on desktop `openExternalUrl()`; the userscript uses a normal `target="_blank"` anchor.
28. **Weekly goal is Monday-based** — `weekSessions()` / `weekKey()` must keep Monday as day 0 (`(weekday + 5) % 7` for `Calendar`, `(getDay() + 6) % 7` for `Date`). The shells compare the stored `week_key` with the current week before trusting `week_sessions`, so a stale count from last week never silences reminders.
29. **`isFinished()` must not fire on actionable pages** — keep the `hasSessionControl()` guard. Without it a pre-session page containing "Wyniki"/"results" ends the run with zero answers; the desktop never had this bug because it always clicks the start/continue control first.
30. **The iOS login sheet is a bridge, not a second login** — it must fill the website's `#log_email`/`#log_password` inputs via the native value setter and click the site's submit button. Never store or send the credentials anywhere else.

## Config cheat sheet

```jsonc
{
  "credentials": { "login": "...", "password": "..." },
  "delays": {
    "think_min": 1500, "think_max": 4000,
    "review_min": 2500, "review_max": 5500,
    "review_correct_min": 500, "review_correct_max": 1200,
    "click_min": 2000, "click_max": 4500,
    "nav_min": 2000, "nav_max": 4500,
    "type_min": 90, "type_max": 230,
    "type_pause_chance": 0.12,
    "type_pause_min": 250, "type_pause_max": 700,
    "typo_chance": 0.15,
    "quick_click_min": 120, "quick_click_max": 300,
    "selector": 15000,
    "check_min": 3000, "check_max": 5500,
    "next_word_min": 2000, "next_word_max": 4500
  },
  "valid_chance": 0.8,      // 0.8 = 80% correct, 1 = always correct
  "show_browser": true,
  "mute_audio": true,
  "window_width": 1366,
  "window_height": 900,
  "debug": false,
  "reminder": { "enabled": true, "time": "17:00", "repeat_minutes": 0 },
  "background": { "run_in_tray": false, "start_at_login": false },
  "notifications": { "session_finished": true }
}
```

- Raising delays = slower and less aggressive.
- `think_min` / `think_max` run after the prompt is visible and before the first keystroke. `review_min` / `review_max` run before "next" after a mistake, typo, empty answer or new word; `review_correct_min` / `review_correct_max` after a correct answer. Every value is a random point in its range.
- `nav_min` / `nav_max` still drive the login and start/continue waits and remain a fallback for navigation pacing; the engine keeps the deadline across instaling.pl's reloads. `click_min` / `click_max` stay as a post-click fallback. Both pairs are hidden from every settings panel. `check_min` / `check_max` and `next_word_min` / `next_word_max` remain internal fallbacks.
- `type_min` / `type_max` are per character. `typo_chance` simulates a wrong key + Backspace and is verified afterwards.
- `valid_chance` failures pick one of three errors with equal probability: blank, wrong saved translation (fallback: misspelling), misspelling.
- `reminder.time` is local `HH:MM`; `repeat_minutes` re-fires every N minutes until the day's session is done (`0` = once a day). The desktop checks every minute while running, the CLI via `npm run remind`.
- `background.*` only affects the desktop app (tray icon and OS login item). Hidden startup requires **both** `run_in_tray` and `start_at_login`; autostart alone opens the window.
- The canonical template is `config/Config.defaults.json`; there is no remote word database.
- Desktop clamps GUI values before writing the file: 0–1 for chances, 0–120000 ms for click and pause delays, 0–5000 ms for per-character typing.

## Building

```bash
npm install                    # runs scripts/ensure-electron.js (downloads Electron if needed)
npm run desktop                # run the Electron app from source
npm run check                  # syntax-check every JS file
npm test                       # node --test (desktop + mobile)
npm run build:mobile           # userscript + APK/IPA core.js assets
npm run prepare:browser        # copy Chrome for Testing into resources/browser
npm run dist:win               # Windows .exe (NSIS, x64)
npm run dist:mac               # macOS .pkg (current arch; must run on macOS)
cd mobile/android && ./gradlew :app:assembleDebug    # Android debug APK
cd mobile/ios && xcodegen generate                    # Xcode project (needs XcodeGen)
```

- `dist:win` / `dist:mac` run `prepare:browser` automatically.
- `prepare:browser` uses the local Puppeteer cache; if Chrome is absent it downloads stable. `--arch=arm64|x64` selects the macOS Chrome build.
- If the Chrome for Testing release metadata endpoint is unavailable, `prepare:browser` falls back to the pinned build `156.0.8078.47`. Override it with `--build=<version>` or `CHROME_BUILD_ID=<version>`.
- The Windows installer is about 288 MB because it contains Chrome and Electron.
- `dist/win-unpacked/` is useful for testing the packaged app without installing it.
- `scripts/ensure-electron.js` exists because Electron's own postinstall can be skipped by npm's allow-scripts policy. It is wired as `postinstall`.

## CI and release workflow

`.github/workflows/release.yml` runs on `workflow_dispatch` and on tags matching `v*`:

| Job | Runner | Output |
|---|---|---|
| `userscript` | `ubuntu-latest` | `dist/instaling-bot.user.js` |
| `android` | `ubuntu-latest` | `*-android.apk` |
| `ios` | `macos-15` | `*-ios.ipa` (unsigned) |
| `windows` | `windows-latest` | `dist/*.exe` → `windows-installer` artifact |
| `macos` arm64 | `macos-15` | `dist/*.pkg` → `macos-installer-arm64` |
| `macos` x64 | `macos-15-intel` | `dist/*.pkg` → `macos-installer-x64` |
| `release` | `ubuntu-latest` | downloads all artifacts into a **draft** GitHub release (tags only) |

The release job uses `.github/RELEASE_NOTES_<tag>.md` when present, otherwise generates notes. It creates the release as a draft; **verify the assets and publish it manually**.

macOS `.pkg` files cannot be built reliably on Windows. Use the workflow (or a Mac) for those. The installers are unsigned (`CSC_IDENTITY_AUTO_DISCOVERY=false`, `mac.identity: null`), so SmartScreen/Gatekeeper warnings are expected.

Release checklist:

1. Bump `version` in `package.json` and `package-lock.json`. The Android version name/code is read from `package.json`; update `MARKETING_VERSION` in `mobile/ios/project.yml` too.
2. Update `CHANGELOG.md`, `README.md`, `README.en.md`, `docs/index.html`, `docs/llms.txt`, `PROJECT_NOTES.md`, `NOTICE`, wiki pages, and add `.github/RELEASE_NOTES_vX.Y.Z.md`.
3. Run `npm ci`, `npm run check`, `npm test`, `npm run build:mobile`, and a short CLI smoke test (stop the run manually once enough answers have gone through).
4. For mobile changes, build `./gradlew :app:assembleDebug` and the unsigned Xcode build; install the APK on a device/emulator when possible.
5. Test the desktop Stop button and reset local test config to production defaults.
6. Commit, push to `origin master`.
7. Optionally trigger the workflow with `workflow_dispatch` and verify the artifacts.
8. Push the tag (`git tag vX.Y.Z && git push origin vX.Y.Z`) and wait for the workflow.
9. Open the draft release, verify `.exe` + both `.pkg` + `.apk` + `.ipa` + `.user.js`, then publish.
10. Check that GitHub Pages reflects the new version and the asset links resolve.

## Community and repository setup

Health files live at the repository root: `SECURITY.md`, `CONTRIBUTING.md`, `SUPPORT.md`,
`CODE_OF_CONDUCT.md`. Issue forms are in `.github/ISSUE_TEMPLATE/`, discussion forms in
`.github/DISCUSSION_TEMPLATE/`, and the PR template is `.github/pull_request_template.md`.

- `ci.yml` runs on pushes and PRs to `master`: syntax check, unit tests (`node --test`),
  whitespace, `install.sh` and CLI smoke tests. The `Check` job is a required status check
  for `master`.
- `codeql.yml` runs CodeQL `security-and-quality` for JavaScript on pushes, PRs and weekly.
- `dependabot.yml` updates npm dependencies and GitHub Actions weekly (minor/patch grouped).
- `master` is protected by a ruleset: PR required (0 approvals), conversation resolution,
  linear history, no deletion/force-push, required `Check` status; repository admins can bypass
  for urgent releases.
- Repository settings: issues and discussions enabled, wiki enabled, squash-only merges,
  auto-delete branches, auto-merge and update-branch enabled.
- Security: Dependabot alerts and security updates, private vulnerability reporting, secret
  scanning + push protection, non-provider patterns and validity checks.
- Wiki source is versioned in `wiki/` and published to
  `https://github.com/bmonekkk/instaling-bot/wiki` with `scripts/sync-wiki.sh`. GitHub has no
  API for the **first** wiki page; that initial page already exists, so future updates only
  need the script run after editing `wiki/`.

### Search engine visibility

- `docs/index.html` has a Polish title and description, canonical URL, `hreflang`, Open Graph
  and Twitter cards, `SoftwareApplication` + `FAQPage` JSON-LD, a favicon, an English summary
  section, `robots.txt`, `sitemap.xml` and `llms.txt` for AI crawlers.
- `docs/social-preview.png` is the 1200x630 card used by `og:image`/`twitter:image`, showing
  the `v4.5.0` window chrome, the keep-screen line and the six download targets. It is
  re-rendered from a throwaway HTML mock screenshot; the GitHub repository settings slot is
  still manual — upload `docs/social-preview.png` in Settings → Social preview (GitHub does
  not read the file from the repo).
- The card-generation mock (not committed) is a 1200x630 HTML page: navy grid background,
  silver Win98 window with `instaling-bot.exe — v4.5.0`, the robot face redrawn as inline
  SVG, and the READY/OK strip. Keep the palette from `docs/site.css`.
- `scripts/submit-indexnow.sh` (`npm run indexnow`) submits the page to IndexNow, which covers
  Bing, Yandex, Seznam, Naver and other participants. Run it after a Pages deploy.
- Google does not use IndexNow. Add the URL-prefix property
  `https://bmonekkk.github.io/instaling-bot/` in Google Search Console, verify it (HTML tag
  or HTML file in `docs/`), then submit `https://bmonekkk.github.io/instaling-bot/sitemap.xml`.
  Bing Webmaster Tools can import the property from Search Console.
- The Search Console HTML-file verification lives at
  `docs/google0890551163baf2b9.html`. **Do not delete or rename it** — removing it breaks the
  property verification. Add a new file from Search Console if the project ever gets another
  property or a custom domain.
- `robots.txt` in a GitHub Pages project subdirectory is not the host-level file Google
  fetches, so the sitemap must be submitted directly in Search Console.
- Backlinks (Reddit, forums, project lists) and a custom domain matter more than meta tags
  for a new site; indexing can take days to weeks.

## Common tasks

```bash
npm start                                  # CLI run
npm run remind                             # CLI daily reminder loop
npm run update-check                       # compare with the latest GitHub release
npm run desktop                            # Electron app
npm run check                              # syntax check only
npm install --omit=dev                     # CLI-only install (skips Electron/electron-builder)
npx puppeteer browsers install chrome      # if CLI Chrome is missing
npx electron-builder --win nsis --publish never   # build without browser copy
```

**Publish a change:**

```bash
git add -A
git commit -m "..."
git push origin master
gh release create vX.Y.Z --repo bmonekkk/instaling-bot --target master \
  --title "instaling-bot vX.Y.Z" --notes-file .github/RELEASE_NOTES_vX.Y.Z.md
```

The release workflow also creates the release on tag push (as a draft). Prefer the workflow so installers are attached automatically.

**Debug a changed website:**

1. set `"debug": true`
2. run a short session and stop it manually once the pages you care about are captured
3. inspect `pages/answer-*.html` and `screenshots/`
4. add/adjust selectors in `SELECTORS` in `src/main.js`
5. add the new case to `CHANGELOG.md`

**Debug the desktop shell:**

```bash
npm run desktop -- --remote-debugging-port=9333
```

Then connect Puppeteer/Chrome DevTools to `http://127.0.0.1:9333`. Set `INSTALING_DEVTOOLS=1` to open DevTools automatically in development.

## Known limitations

- Selectors are tied to the current HTML; InstaLing can change them any time.
- Detection is never guaranteed — no amount of delay makes a bot invisible.
- Single account, single run; the reminder only works while the desktop app or `npm run remind` is running.
- Words are flat JSON, no dedupe beyond normalizing text.
- Humanization reduces obvious patterns but cannot guarantee the bot is undetectable.
- Uses Chrome for Testing, not the user's installed Chrome.
- Installers are unsigned; macOS builds require CI or a Mac. Updates are manual (download + run installer).
- Credentials are stored in plain text in the local config file (same as the CLI). The UI says so; use full-disk encryption and do not share the data folder.
- Mobile sessions stop when the WebView is suspended in the background; no background automation in 4.0.
- Userscript reminders are an in-page banner only — browsers cannot schedule background notifications; native repeating reminders live in the phone apps.
- APK/IPA are unsigned and outside the stores; the IPA needs a 7-day refresh on a free Apple ID.
- Selector/DOM coverage for mobile is fixture-based (jsdom); real-device validation still needs a logged-in account.
- Android APK smoke-tested on an API 35 emulator (2026-10-27): launches without a crash, PL/EN switch, Start/Stop, `instalingbot://stop`, 17:00 AlarmManager reminder and the Android 13+ notification prompt all work. The engine/bridge reaches the live site ("Szukam przycisku rozpoczęcia sesji..." on the logged-out home page).
- Android layout notes: the wordmark lives in the status row so the four toolbar controls share the width evenly; a `WindowInsets` listener pads the root for targetSdk 35 edge-to-edge.

## MVP done in 3.0.0

- Electron shell with a retro Windows 95/98 UI, custom titlebar and Start/Stop.
- Credentials and settings GUI (valid_chance, browser/audio, humanization, debug).
- Live log, counters, elapsed time, data-folder and log shortcuts.
- Bundled Chrome for Testing and a manifest consumed by the engine.
- Windows NSIS installer and macOS PKG builds for arm64/x64 via GitHub Actions.
- Shared engine/config/words with the CLI, including graceful stop and IPC events.

## What changed in 4.5.0

- **Keep screen on during a session (Android, iOS).** Opt-in (default off). `MainActivity.java` reads `keep_screen_on` from prefs and `applyKeepScreenOn()` adds/clears `WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON` only while the engine reports `running === true` (`lastRunning` guards no-op toggles); it is applied in `handleEvent()` and cleared on stop/finish/error or instantly when the setting is toggled off. `MainViewController.swift` mirrors it with `UIApplication.shared.isIdleTimerDisabled`. Both settings dialogs gained a checkbox/switch row (Android label index 61, iOS index 62) with PL/EN text, and `keep_screen_on` is included in save/reset.
- Version bumped to `4.5.0` (userscript `4.5.0`, iOS 4.5.0 / 40500).

## What changed in 4.4.1

- **Premium "possible word" upsell is skipped.** A marketing new word makes instaling.pl show `#possible_word_page` (the "Dodatkowe słówka" ad) instead of the revealed answer, so the desktop/CLI bot waited for `#next_word` and threw `None of the selectors appeared in 15000ms` while the mobile engine sat idle on the page. `src/core/selectors.js` gained `possibleWordPage` / `possibleWordSkip` (`#skip`, `#possible_word_page #skip`, buttons inside it). `src/main.js` `skipPossibleWord()` runs after `#dont_know_new` in `newWord()` and lets the loop read the next word. `mobile/engine/engine.js` has `dismissUpsell()` (id selectors incl. a generic button inside the page) called in `handleNewWord()` and in the idle branch of `tick()`; new i18n key `log.skipUpsell`.
- Version bumped to `4.4.1` (userscript `4.4.1`, iOS 4.4.1 / 40401).

## What changed in 4.4.0

- **Weekly session goal.** `reminder.weekly_goal` (desktop) / `reminder_weekly_goal` (Android prefs, iOS UserDefaults), default `0` = off, clamped to 0–99. `src/stats.js` gained `startOfWeek()` / `weekRange()` / `weekSessions()` (Monday-start, `dateKey`-based) and the mobile engine exposes `getStats().thisWeek = {from, to, sessions}`. `src/reminder.js` gained `weeklyGoal()` and `isReminderDue(config, state, now, weekSessions)`; `desktop/main.js` `checkReminder()` passes `weekSessions(stats)`. Android mirrors the count into `week_key`/`week_sessions` prefs from `refreshStats()` and `ReminderReceiver` skips once the goal is met; iOS mirrors it in `refreshStats()` / `syncWeekProgress()` and `scheduleReminder()` jumps to the next Monday when the goal is met. The desktop settings, the Android stats line and the iOS stats line show `X/Y`.
- **Userscript reminders removed.** The banner element/styles, `maybeShowBanner()`, `readReminder()`, the `reminder`/`repeat` settings fieldset and the `settings.reminder*`/`repeat.*`/`reminder.banner*` i18n keys are gone. The userscript keeps stats/autostart only.
- **Mobile session-start fix.** `mobile/engine/engine.js` `isFinished()` now calls `hasSessionControl()` first: while the page still has a visible continue control (or, before the first answer, a start control) it is not "finished". Prevents a "get ready" page containing words like "Wyniki" from ending the run early.
- **iOS native login sheet.** `MainViewController.detectLoginPage()` checks `#log_email` after every `didFinish`, and `presentLoginSheet()` shows classic Email/login + Password fields using `makeDoneAccessory()` (shared with the settings fields). `submitLogin()` sets the inputs through the native value setter and clicks the form's submit button. Presentation is guarded by `loginSheetVisible`/`loginSheetDismissed` and `UIAdaptivePresentationControllerDelegate`.
- **Ko-fi entry points** (see the previous section): desktop tray/settings, APK/IPA title bar, userscript footer.

## What changed in 4.3.3

- **macOS notifications actually appear.** `Notification.show()` uses the `UNNotification` API, which rejects unsigned binaries with `UNErrorDomain` error 1 (`notificationsNotAllowed`); the packaged `.app` is ad-hoc/linker-signed, so every banner was silently dropped even though `Notification.isSupported()` returned `true` and the code ran. `desktop/main.js` now routes every notification through `postNotification()`: it keeps the native path, listens for the `failed` event, and on macOS re-sends the message with `osascript` (`display notification ... with title ...`). The script is AppleScript-escaped, and `osascript` runs asynchronously so it never blocks the main process.
- **Reminders too.** `checkReminder()` uses the same helper, so the daily reminder appears on macOS as well.
- **Windows/Linux unchanged.** The native path still runs first; Windows keeps `app.setAppUserModelId(APP_ID)` and the click-to-open handler on the native notification. The `osascript` fallback is macOS-only.
- Verified on the affected Mac (Electron 45, macOS 2026): native `show()` emits `failed`, the fallback `osascript` returns 0, and `com.apple.scripteditor2` becomes the registered sender.
- Version bumped to `4.3.3` (userscript `4.3.3.1` after the Ko-fi rebuild, iOS 4.3.3 / 40303). No security-surface change; the desktop and the engine are unchanged.

## What changed in 4.3.2

- **Desktop password encryption.** `Config.json` no longer stores the InstaLing password as plaintext. `desktop/credential-store.js` wraps Electron `safeStorage` (macOS Keychain, Windows DPAPI, Linux libsecret/kwallet) and keeps only `credentials.password_enc` + `password_scheme: safeStorage-v1`.
- **Automatic migration.** `loadConfig()` detects a plaintext `credentials.password` (or legacy top-level `login`/`password`), encrypts it, deletes the plaintext key and rewrites the file atomically. `ensureDataFiles()` never re-adds an empty `password` beside an existing `password_enc`.
- **Sealed writes.** `saveSettings()` and the language switch write `seal(safeStorage, config)`, so no other path can persist the plaintext.
- **Renderer isolation.** `configForRenderer()` now returns `password: ''` and `password_saved: true/false`; the settings field is cleared, shows a "saved — leave empty to keep" placeholder and a dedicated hint, and `applySettings()` treats an empty submitted password as "keep the current one".
- **Engine hand-off.** `startBot()` decrypts in the main process and puts `INSTALING_LOGIN` / `INSTALING_PASSWORD` in the child environment; `src/config.js` already prefers those over the file.
- **Fallbacks.** Without keychain support `seal()` keeps the plaintext rather than dropping it; an undecryptable blob reads as an empty password so the app asks again. `session-recon.js` explains that it cannot decrypt `password_enc` and points at `INSTALING_PASSWORD` / `--manual`.
- Tests: `test/credential-store.test.js` covers migration, sealing, idempotence, legacy configs, keychain-unavailable and undecryptable cases. 99 tests pass on the research branch; 85 on master (no research-only suites).
- Verified against real Electron 45: `isEncryptionAvailable()` is true, `seal()` writes no plaintext and decrypts back correctly.
- Follow-up: Electron 45 deprecates the synchronous `safeStorage` methods in favour of `isAsyncEncryptionAvailable()` / `encryptStringAsync()` / `decryptStringAsync()`. The sync calls still work; moving `credential-store.js` to the async variants is a future cleanup.
- Version bumped to `4.3.2` (userscript `4.3.2`, iOS 4.3.2 / 40302). Android, iOS and the userscript do not store credentials and are functionally unchanged.

## What changed in 4.3.1

- **iOS crash on launch on iOS 26+.** Apps built with the iOS 26 SDK must adopt the `UIScene` lifecycle; without it UIKit raised a runtime issue (`_UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption`) and the process trapped before the first frame, so the app showed white or bounced straight back to the home screen. Added `SceneDelegate.swift` plus `UIApplicationSceneManifest` / `UISceneConfigurations` in `project.yml`, and moved window + `MainViewController` creation, `openURL` handling and the `instalingbot://start|stop` deep links into the scene. `AppDelegate` keeps only notifications and a `shared` reference.
- **Floating "Gotowe"/"Done" button.** The `UIToolbar` was replaced with a clear `UIView` accessory that contains only a 104×36 `ClassicButton` pinned 12 pt from the trailing edge, because iOS 26 renders a toolbar's `.done` item as an oversized glass capsule over the field. Dismissal still goes through `UIApplication.sendAction` and the keyboard stays `.light`.
- **Android sizes aligned with iOS.** `classicButton` zeroes the platform `minWidth`/`minHeight` (88×48 dp) it inherits from the default `Button` style, and `titleButton` pins the title-bar controls to 34×30 dp in a 44 dp bar so the `#000080 → #1084d0` gradient stays visible. The title is single-line with `TruncateAt.END`, so the wordmark no longer wraps into four lines, and Start/Stop are 34 dp tall.
- **Android window frame.** The outline is drawn by a `FrameLayout` shell and the content is inset by the same 2 dp, so the title bar and WebView no longer cover the border on the left/right and the frame stays symmetric.
- **Android status bar matches iOS.** The shell background is the same `#000080 → #1084d0` gradient as the title bar, so the status-bar inset shows a continuation of it; `setSystemBarsAppearance(0, APPEARANCE_LIGHT_STATUS_BARS)` forces white clock/battery icons.
- Version bumped to `4.3.1` (userscript `4.3.1`, iOS 4.3.1 / 40301). 4.3.0 was tagged but never published because of the crash.

## What changed in 4.3.0

- Reworked the timing into two human-like pauses. `answerOne()` now waits `think_min`–`think_max` after the prompt is visible and before typing, then `review_min`–`review_max` before "next" when the answer was wrong, misspelled, blank or a new word, and `review_correct_min`–`review_correct_max` after a correct answer. `completePending()` returns the correctness (or `null`) so the tick path can choose the right pause; a revealed new word uses the longer review pause too. The desktop (`src/main.js`) mirrors this with `thinkPause()` / `reviewPause()`.
- New config pairs `think_min/max`, `review_min/max`, `review_correct_min/max` (defaults 1500–4000, 2500–5500, 500–1200 ms) added to `Config.defaults.json`, the engine defaults, `USER_DELAY_KEYS`, `DELAY_BOUNDS` and pair normalization.
- Replaced the `click_min/max` and `nav_min/max` fields in the desktop Advanced section, Android ⚙, iOS ⚙ and the userscript panel with the six new pause fields. The old keys remain in configs and are still applied by the engine as silent fallbacks.
- iOS keyboard fix: `makeNumberField` forces `keyboardAppearance = .light`, themes the accessory toolbar with the classic palette and ends editing through `UIApplication.sendAction` so "Gotowe"/"Done" always hides the number pad.
- Two new engine tests cover the think pause / correct review and the longer review after a mistake. Version bumped to `4.3.0` (userscript `4.3.0`, iOS 4.3.0 / 40300).

## What changed in 4.2.2

- Fixed the navigation-click speed on the phones. instaling.pl reloads the page on "next"/"continue"/start, which destroyed the in-page `setTimeout` that applied the `nav_min`/`nav_max` pause; the "pause after next" looked fine only when the click stayed on the same page, and the between-word transition was always as fast as the page load. The engine now persists the pause deadline (`navUntil`) *before* the click and re-applies it at the start of the next tick, so every transition waits out the remaining `nav_min`/`nav_max` on the fresh page. Covered by two new tests.
- The desktop session **start / continue / new-session** buttons now honor `nav_min`/`nav_max` too (a shared `navDelays()` helper replaced the inline fallbacks); previously only the between-word "next" used them.
- Version bumped to `4.2.2` (userscript `4.2.3`).

## What changed in 4.2.1

- Statistics on every platform: the mobile engine now records `sessions` and `durationMs` per day and exposes `periods` (week/month/year/all) mirroring `src/stats.js`. Android (📊 title-bar button + period spinner), iOS (📊 button + segmented control) and the userscript (toggleable tabbed panel) show the same sessions/answers/correct/wrong/accuracy/new-words/time/active-days grid as the desktop stats modal.
- Restore defaults everywhere: the desktop app (`Domyślne`), the Android settings dialog, the iOS settings sheet and the userscript panel reset every setting except login, password and language.
- Shared navigation-button click speed: new `nav_min` / `nav_max` delays (defaults 2000/4500 ms) drive the "next word", login and session start/continue waits on the desktop (`src/main.js`), in the shared engine and in every shell, exposed in `config/Config.defaults.json` and the desktop Advanced section.
- Mobile reminder frequency is a dropdown (once a day, every 15/30/60/120/180 min) on Android and iOS, matching the desktop select; the reminder time is left-aligned on iOS and in the userscript.
- Userscript Safari fix: the settings panel uses `max-height: calc(100dvh - 96px)` with a `100vh` fallback and `overscroll-behavior: contain`, so it no longer overflows the viewport.
- Version bumped to `4.2.1` (userscript `4.2.2`) across `package.json`, the iOS project (xcodegen: `MARKETING_VERSION` 4.2.1, `CURRENT_PROJECT_VERSION` 40201), the desktop renderer, the website, README (PL/EN), the wiki, `docs/llms.txt`, `PROJECT_NOTES.md` and release notes.

## What changed in 4.2.0

- Answer limit removed everywhere: `max_answers` is gone from the desktop GUI, `config/Config.defaults.json`, `src/main.js`, `desktop/main.js`, the shared mobile engine, the Android/iOS shells and the tests. A run simply follows the page until the session ends; an existing `max_answers` key in `Config.json` is ignored.
- Mobile timing parity: the Android settings dialog, the iOS settings sheet and the userscript panel expose all desktop timing controls (`click_min`, `click_max`, `type_min`, `type_max`, `typo_chance`, `type_pause_chance`) plus `valid_chance`. The engine persists/sanitizes them via `USER_DELAY_KEYS`/`DELAY_BOUNDS` and restores them per shell.
- Repeating native reminders: Android and iOS reminders can repeat every N minutes (`reminder.repeat_minutes`) like the desktop and stop once a session is finished for the current day (`last_session_date`). Android gained `dateKey(Calendar)`, `last_session_date` tracking and repeat scheduling (`ReminderReceiver` gates on completed sessions/time and dedupes once a day); the iOS shell rebuilds a bounded batch of one-shot local notifications because iOS caps pending notifications.
- Userscript reminder banner: an in-page banner appears when a tab opens after the reminder time and today's session is not done, instead of background notifications.
- Visual parity: the desktop window, the userscript panel and the website share one classic light-gray, Tahoma/MS Sans Serif, square-bevel, navy-title-bar look.
- Website: a single primary CTA downloads the recommended build and scrolls to the install tutorial, a "Pobierz dla innego systemu" secondary button remains, download cards show only system/minimum version + architecture + file format, a new "O bocie" (about) section was added, the CLI docs are reduced to `--help` + the GitHub link, and badges/wording were refreshed.
- Version bumped to `4.2.0` across `package.json`, the iOS project (regenerated with xcodegen: `MARKETING_VERSION` 4.2.0, `CURRENT_PROJECT_VERSION` 40200), the engine default, the desktop renderer title/footer, the website, README (PL/EN), the wiki, `docs/llms.txt`, `PROJECT_NOTES.md` and release notes.
- Fixed the CodeQL alert `java/unused-parameter` in the Android shell (`evaluateJavascript` callback no longer captures an unused value).

## What changed in 4.1.0

- Mobile settings parity: Android and iOS expose answer accuracy, answer limit and a configurable reminder time; values live in `SharedPreferences`/`UserDefaults`, are passed to `InstalingBot.create({config})` and pushed live with `setConfig()`. `ReminderReceiver`/`BootReceiver` read the stored hour/minute.
- Engine API: persisted user settings (`config` key, only `valid_chance`/`max_answers`), `getConfig()`, `getStats()` (today/total/session/streak/accuracy) and `max_answers` enforcement in `tick()`.
- Mobile statistics: shells and the userscript show today's answers, accuracy and streak from `getStats()`.
- Userscript: persisted settings `<details>` panel and a viewport-centred popup (`min(340px, calc(100vw - 24px))`, clamped height).
- One icon: `scripts/generate-icons.py` derives Android mipmaps, iOS 1024, website favicons/ICO and `mobile/userscript/icon.png` from `build/icon.png`; `build-mobile.js` inlines the icon into the userscript.
- Website: `docs/download-detect.js` detects OS/device/arch (Client Hints first, iPadOS `MacIntel`+touch heuristic, fallback to UA/unknown), highlights the recommended card, updates the hero CTA and keeps all alternatives selectable.
- Android no longer appends a custom User-Agent suffix and flushes cookies on pause/destroy. iOS surfaces are explicitly opaque. `TARGETED_DEVICE_FAMILY` is `"1,2"` (iPhone + iPad).
- Tests: `test/download-detect.test.js` and additional `test/mobile-engine.test.js` cases for config, stats, streak, PL/EN parity and the answer limit.
- Security: CLI `Config.json` is permission-hardened on load (mirrors desktop), Android subframe navigations stay in the WebView, and Electron denies web permissions and blocks top-level navigation; renderer CSP tightened. Findings and accepted limitations recorded in `SECURITY_AUDIT.md`.

## What changed in 4.0.0

- Shared `src/core/` (RNG, typing steps, answer choice, mistakes, selectors) consumed by desktop/CLI and mobile.
- `mobile/engine/` tick-based session engine with persisted run + pending answer so a full page reload does not lose an answer. jsdom tests cover answer, deliberate mistake, missing form, resume and pending-result completion.
- Android plain WebView shell (`MainActivity`, `ReminderReceiver`, `BootReceiver`) with native toolbar, deep links and debug-key fallback for release builds.
- iOS UIKit/WKWebView shell with `WKUserScript` injection, local notifications and URL scheme; built unsigned on the macOS CI runner.
- Userscript floating panel with GM storage, `?autostart=1`, `?lang=en` and `@updateURL`.
- Release workflow now builds/attaches APK, IPA and userscript; CI builds the userscript bundle, Android debug APK and unsigned iOS app.
- Mobile hardening: the engine is injected only on `instaling.pl`/`*.instaling.pl` over HTTPS, non-bot links open in the system browser, the JS bridge ignores anything but the bot main frame, file/content access, form-data saving and geolocation are off, and mixed content is blocked. Deep links require the `instalingbot` scheme and `BootReceiver` only reacts to `ACTION_BOOT_COMPLETED`. CodeQL also scans the Java shell.

## What changed in 3.3.2

- Offline dialogs (`kind: 'offline'`) no longer append "Help: README FAQ" in any `error.offline*` string, and `showErrorModal()` hides the `error-modal-readme` button for that kind. Bot errors keep the button.
- README changelog section shows the two most recent releases; the pattern is "latest patch + previous release" with a link to `CHANGELOG.md` for history.

## What changed in 3.3.1

- Update checks now run at startup, every 24 hours (`UPDATE_CHECK_INTERVAL_MS`) and at every `startBot()` call, but not when a session ends. This covers long-running minimized/tray sessions.
- `trayIcon()` reads `updateInfo.available`: macOS swaps in `TRAY_GLYPH_UPDATE` (template-safe 4×4 block), Windows/Linux overlay a red badge via `updateBadgeImage()`.
- `updateTray()` now refreshes an existing tray image, tooltip and context menu instead of returning early. `trayMenuTemplate()` adds Ko-fi below Show window and an Update available item when relevant.
- Transient update-check errors preserve a previously discovered update, so the badge/banner does not flicker away.

## What changed in 3.3.0

- Full PL/EN desktop interface via `desktop/renderer/i18n.js`, shared by the main process and renderer. `language` is persisted in `Config.json`; engine logs remain Polish.
- `notifications.session_finished` (default `true`) plus a GUI checkbox. Notifications fire when the window is hidden to the tray, minimized, or absent; visible windows are skipped.
- Security Phase 1: `secureFile()` tightens `Config.json` to `0600` (POSIX) or a private `icacls` ACL (Windows); `appendLog()`/notifications redact known passwords; `INSTALING_LOGIN` / `INSTALING_PASSWORD` override stored credentials in `src/config.js` and are reflected (with disabled fields) in the GUI.
- SEO refresh for `docs/`: cleaner title/site name, `WebSite` and updated `SoftwareApplication` JSON-LD, sitemap `lastmod`, IndexNow submission.
- Repository description/topics, discussion roadmap and these notes now reflect the no-native-mobile decision; a userscript is the planned mobile experiment after 3.3.x.

## What changed in 3.2.0

- Statistics: `src/stats.js` stores per-day aggregates in `stats.json`; the engine records every finished run with at least one answer. Desktop exposes an `app:get-stats` IPC handler and a statistics modal with week/month/year/all tabs. CLI: `instaling-bot stats [--period ...] [--json]`.
- Repeating reminders: `reminder.repeat_minutes` plus `lastNotifiedAt` in `reminder-state.json`. `isReminderDue` allows another notification after the interval, but never after a session was completed that day.
- New CLI entry `bin/instaling-bot.js`; `src/main.js` now exports `{run}` and only auto-starts with `require.main === module`. `desktop/runner.js` calls `run()`.
- CLI update gate: `start` checks GitHub first and exits on an outdated version unless `--skip-update-check` / `INSTALING_SKIP_UPDATE_CHECK=1`; network errors warn and continue.
- `install.sh` + `bin` field + `npm start` routed through the CLI. Help/version/stats work without `Config.json`.
- Desktop console cleanup: `INSTALING_LOG_CLEANUP_MS` (default 2 h, test hook) clears the log buffer, renderer and log file after the run, guarded by a run token so a new session is not wiped.
- UI: quick-start moved below Ko-fi; site-FAQ button removed from the error modal; repeat-notification select added; stats button/modal added.
- Packaging: Windows artifact `instaling-bot-<version>-setup-win64.exe`, macOS `instaling-bot-<version>-macos-<arch>.pkg`; release title is just the version (tag keeps the `v`).

## What changed in 3.1.0

- Wrong answers are randomized: blank field, another saved translation, or a misspelling (equal chance), still gated by `valid_chance`.
- Daily reminder shared by the desktop app and the CLI (`src/reminder.js`, `scripts/remind.js`), with `reminder-state.json`.
- Optional tray mode and start-at-login in the desktop app.
- Update checking in both variants (`src/update.js`, `scripts/check-updates.js`) — notify only, never install.
- Ko-fi support box and author footer in the app; faster default click pause (2000–4500 ms).

## What changed in 3.1.2

- The offline/error modal is now fully manual: only the **Zamknij** button hides it. Removed the automatic hide on `online` and the backdrop-click dismissal. The `online` event still shows a toast.
- This fixes the modal flashing for a fraction of a second when the network flaps or when the same click that revealed the dialog landed on the backdrop.

## What changed in 3.1.1

- macOS tray icon is generated as a monochrome template bitmap, so the menu bar renders it correctly in light and dark mode.
- Closing to the tray destroys the renderer; on macOS the Dock icon is hidden (`accessory` activation policy) and the menu-bar icon is the only entry point.
- A session started from the tray shows a native notification when it finishes (success or error); clicking it opens the app. No notification when the window is already visible.
- Close-to-tray memory dropped from roughly 150 MB to ~50 MB at a cold hidden start (main ~34 MB + GPU ~10 MB + network ~7 MB); after opening and closing a window the measured total stayed below 100 MB (~84 MB).
- Offline/error modal in the renderer: detects `navigator.onLine`, bot errors and connection failures, with buttons to the site FAQ (`#faq`) and the README troubleshooting section.
- Ko-fi support box moved above the login form; macOS/autostart behavior documented in the app and README.
- `INSTALING_DESKTOP_DATA` env var added for isolated testing of the Electron profile.

## Future ideas

- Signed installers and real auto-update (`electron-updater`) once a certificate exists.
- Encrypted credential storage (Windows Credential Manager / macOS Keychain via `keytar` or Electron `safeStorage`) — security Phase 2.
- SQLite for words with import/export and search.
- Regression tests using saved HTML fixtures instead of hitting the live site.
- OS-level scheduled reminder that fires even when the app is closed (Task Scheduler / launchd).
- Userscript for mobile browsers — shipped in 4.0.0 together with the Android APK and the
  unsigned iOS IPA. Linux desktop builds stay out of scope — Linux uses the CLI.

## Starter prompt for a new session

Copy this into a new chat:

> Project: `/Users/bmonek/Projects/instaling-bot` (fork of PanSzelescik/instaling-bot, v4.5.0).
> Read `PROJECT_NOTES.md`, `README.md`, `src/main.js`, `desktop/main.js`, `src/helpers.js`, `src/config.js` first.
> Current state: Electron desktop app for Windows/macOS + fully supported CLI for Linux + three mobile shells sharing `src/core/` and `mobile/engine/` (Android WebView APK, unsigned iOS WKWebView IPA for SideStore/AltStore, and a userscript for Safari iOS / Firefox Android). Shared engine in `src/`, IPC events and graceful stop, bundled Chrome for Testing in `resources/browser`, Windows NSIS and macOS PKG builds via `.github/workflows/release.yml`; the same workflow attaches the APK, IPA and userscript. Cookie consent is blocked/dismissed; the Windows hidden-window bug is patched; typing is humanized (random per-letter delays, simulated typos with Backspace) and login is fast/verified with one retry. Wrong answers randomize between blank/wrong-word/misspelling. The desktop has a full PL/EN interface, configurable session-finished notifications, owner-only config permissions, password redaction and `INSTALING_LOGIN` / `INSTALING_PASSWORD` overrides. Update checks run at startup, daily and at session start; the tray icon/menu indicate available updates, and Ko-fi sits under Show window. Daily reminder (optionally repeated), statistics and update checking are shared by desktop and CLI. The CLI entry point is `bin/instaling-bot.js` (`start`, `stats`, `remind`, `update-check`, `help`, `version`); `src/main.js` exports `run()`. The CLI blocks outdated starts unless `--skip-update-check` is passed. The desktop clears its console two hours after a run. Mobile shells never read `Config.json` or store the password; they keep words in WebView/GM storage, inject the engine only on `instaling.pl`, and route every other link to the system browser. Since 4.2.0 the shells and userscript also expose accuracy plus every desktop timing control and repeating native reminders, and all platforms share one classic look and one icon generated from `build/icon.png`. Since 4.2.1 desktop, Android, iOS and the userscript all show the same week/month/year/all statistics panel and a restore-defaults button, share one `nav_min`/`nav_max` navigation-click speed, and use a reminder-frequency dropdown on mobile; the website detects the visitor's device and highlights the matching download. 4.2.2 makes that navigation-click speed actually apply across the page reloads instaling.pl performs (a persisted `navUntil` deadline) and extends it to the desktop session start/continue buttons. 4.3.0 replaces the old click/nav timing fields with three random pause ranges (think before typing, review after a mistake/new word, quick review after a correct answer) and hides the old keys as fallbacks. 4.3.1 fixes the iOS 26 launch crash by adopting the UIScene lifecycle, turns "Gotowe" into a floating button above the number pad, and aligns the Android chrome with iOS (44 dp gradient title bar, 34×30 dp buttons, status bar continuing the gradient). 4.3.2 encrypts the desktop password with `safeStorage` (Keychain/DPAPI/libsecret), migrates the old plaintext entry, keeps it away from the renderer and passes the decrypted value to the engine through the child environment. 4.3.3 fixes macOS notifications: unsigned builds cannot use the native `UNNotification` API, so when `show()` fires `failed` the app re-sends the banner through `osascript` (session-finished and reminder). 4.4.0 adds the weekly session goal (desktop/Android/iOS, Monday-based, reminders go quiet once met), a native iOS login sheet with the clean Done accessory, stops the mobile engine from ending a run on a pre-session "get ready" page, and removes the userscript reminder banner. 4.4.1 detects the marketing "possible word" page (`#possible_word_page` with only "Pomiń") and skips it on desktop/CLI/mobile instead of failing while waiting for `#next_word`. 4.5.0 adds an opt-in "keep screen on during session" switch to the Android and iOS apps (`FLAG_KEEP_SCREEN_ON` / `isIdleTimerDisabled`, held only while the engine is running and released on stop, finish, error or when the switch is turned off).
> Do not regress: cookie handling, notification visibility semantics (visible window = no duplicate), update checks not firing on session end, tray icon refresh, offline dialogs without the README FAQ button, saved-words path, config compatibility, login reliability, quick navigation, bundled Chrome path, `asar: false`, IPC sender checks, equal-random error types, reminder state and its repeat interval, stats aggregation, credential redaction, manual-only updates. Mobile: engine injected only on `instaling.pl` over HTTPS, non-bot links open externally, the JS bridge ignores non-bot frames, no `Config.json` or password on phones, pending answer saved before the reload/check, runs older than 15 minutes are not resumed, persisted settings stay limited to `valid_chance` and the user timing controls, and the download page keeps every option visible even when detection is inconclusive.
> Stop a run manually for testing (there is no answer limit), update `CHANGELOG.md`, and prepare a release.
