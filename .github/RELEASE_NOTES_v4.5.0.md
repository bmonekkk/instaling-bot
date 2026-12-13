# instaling-bot 4.5.0 — telefon nie gaśnie w trakcie sesji

Wydanie 4.5.0 dodaje opcję, o którą prosili użytkownicy mobilni: telefon nie blokuje już ekranu, gdy bot pracuje.

## Co nowego w 4.5.0

- 📱 **Niegaszenie ekranu podczas sesji (Android i iOS).** W ustawieniach aplikacji (przycisk **⚙**) jest nowy przełącznik — domyślnie **wyłączony**, więc nic nie zmienia się dla osób, które go nie potrzebują. Po włączeniu ekran nie przygasa i nie blokuje się, ale **tylko wtedy, gdy bot faktycznie pracuje**: po Stopie, końcu sesji lub błędzie blokada wraca natychmiast, a wyłączenie przełącznika zdejmuje ją od razu. Android korzysta z `FLAG_KEEP_SCREEN_ON`, iOS z `isIdleTimerDisabled` — bez nowych uprawnień i bez zużywania baterii poza sesją.
- 🔋 **Wszystko z 4.4.x zostaje.** Tygodniowy cel sesji, natywne logowanie na iOS, pomijanie reklamy premium „Dodatkowe słówka", poprawka startu sesji na telefonie i userscript bez przypomnień działają jak dotąd.

## Pobierz

| System | Plik | Uwagi |
|---|---|---|
| Windows 10/11 (x64) | `instaling-bot-4.5.0-setup-win64.exe` | instalator NSIS |
| macOS 13+ (ARM64) | `instaling-bot-4.5.0-macos-arm64.pkg` | procesory Apple |
| macOS 13+ (Intel) | `instaling-bot-4.5.0-macos-x64.pkg` | procesory Intel |
| Android 7+ (uniwersalny) | `instaling-bot-4.5.0-android.apk` | APK, WebView |
| iPhone / iPad (iOS 16+) | `instaling-bot-4.5.0-ios.ipa` | SideStore/AltStore, bez podpisu |
| Safari iOS/iPadOS / Firefox Android | `instaling-bot.user.js` | userscript (4.5.0), aktualizuje się sam |
| Linux / terminal | — | CLI: `instaling-bot --help` |

> **Aktualizacja userscriptu (4.5.0).** Menedżery skryptów pobiorą nową wersję automatycznie przez `releases/latest/download/instaling-bot.user.js`.

## Co się zmienia po aktualizacji

1. Pobierz i uruchom nowy instalator dla swojego systemu (albo nowy APK/IPA).
2. Ustawienia, zapisane słówka, statystyki i hasło w pęku kluczy zostają zachowane.
3. Na telefonie otwórz **⚙** i włącz **„Nie wygaszaj ekranu podczas sesji"** / **„Keep screen on during session"**, jeśli chcesz, żeby ekran nie gasł w trakcie nauki.

## Wcześniejsze zmiany działają bez zmian

- **4.4.1:** reklama premium „Dodatkowe słówka" z przyciskiem **Pomiń** nie zatrzymuje już bota.
- **4.4.0:** tygodniowy cel sesji (desktop / Android / iOS), natywne logowanie na iOS, poprawka startu sesji na telefonie, userscript bez przypomnień.
- **4.3.3:** powiadomienia o końcu sesji i przypomnienia działają też na niepodpisanych buildach macOS (awaryjna ścieżka `osascript`).
- **4.3.2:** hasło desktopu szyfrowane w pęku kluczy systemu (`safeStorage`) z automatyczną migracją starego jawnego wpisu.
- **4.3.1:** aplikacja iOS nie crashuje na iOS 26, „Gotowe" to unoszący się przycisk, a Android ma kompaktowy wygląd.
- **4.3.0:** trzy losowe zakresy pauz — przed pisaniem, po błędzie lub nowym słówku i krótko po poprawnej odpowiedzi.

## Ograniczenia mobilne

- Sesja działa tylko przy otwartej aplikacji lub karcie — telefon może wstrzymać WebView w tle. Opcja **niegaszenia ekranu** zapobiega blokadzie ekranu, ale nie zastępuje trzymania aplikacji na pierwszym planie.
- Brak trybu ukrytego i pracy w tle; zostaw aplikację na pierwszym planie.
- System limituje liczbę oczekujących powiadomień, więc iOS odbudowuje je przy każdym otwarciu aplikacji.
- APK i IPA nie są w Play Store ani App Store.

## Instalatory desktopowe są niepodpisane

- **Windows:** SmartScreen → **More info** → **Run anyway**.
- **macOS:** kliknij instalator prawym przyciskiem → **Open**, albo zatwierdź aplikację w **System Settings → Privacy & Security**.

Aktualizacja desktopu polega na pobraniu i uruchomieniu nowego instalatora. Ustawienia, zapisane słówka, przypomnienia i statystyki w folderze danych zostają zachowane.

## Pełna lista zmian

Zobacz [`CHANGELOG.md`](https://github.com/bmonekkk/instaling-bot/blob/master/CHANGELOG.md).
