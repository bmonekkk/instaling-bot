# instaling-bot 4.4.1 — reklama premium nie zatrzymuje bota

Wydanie 4.4.1 to szybka poprawka po zgłoszeniu z Discussions: instaling.pl pokazuje teraz czasem reklamę konta premium zamiast wyniku nowego słówka i bot się na niej zatrzymywał.

## Co naprawia 4.4.1

- 🛡️ **Nowa strona „Dodatkowe słówka" nie blokuje już sesji.** Zamiast wyniku nowego słówka instaling.pl wyświetla czasem stronę „Robisz świetne postępy! … Odblokuj tę funkcję z kontem premium" z jednym przyciskiem **Pomiń**. Desktop/CLI czekał wtedy na przycisk „Następne" i kończył się błędem `None of the selectors appeared in 15000ms: #next_word…`, a aplikacje mobilne stały w miejscu. Teraz bot wykrywa tę stronę, klika **Pomiń** i wraca do nauki — na desktopie, Androidzie i iOS.
- 🍏 **Wszystko z 4.4.0 zostaje.** Tygodniowy cel sesji, natywne logowanie na iOS z czystym przyciskiem **Gotowe**, poprawka startu sesji na telefonie i userscript bez przypomnień działają jak dotąd.

## Pobierz

| System | Plik | Uwagi |
|---|---|---|
| Windows 10/11 (x64) | `instaling-bot-4.4.1-setup-win64.exe` | instalator NSIS |
| macOS 13+ (ARM64) | `instaling-bot-4.4.1-macos-arm64.pkg` | procesory Apple |
| macOS 13+ (Intel) | `instaling-bot-4.4.1-macos-x64.pkg` | procesory Intel |
| Android 7+ (uniwersalny) | `instaling-bot-4.4.1-android.apk` | APK, WebView |
| iPhone / iPad (iOS 16+) | `instaling-bot-4.4.1-ios.ipa` | SideStore/AltStore, bez podpisu |
| Safari iOS/iPadOS / Firefox Android | `instaling-bot.user.js` | userscript (4.4.1), aktualizuje się sam |
| Linux / terminal | — | CLI: `instaling-bot --help` |

> **Aktualizacja userscriptu (4.4.1).** Menedżery skryptów pobiorą nową wersję automatycznie przez `releases/latest/download/instaling-bot.user.js`.

## Co się zmienia po aktualizacji

1. Pobierz i uruchom nowy instalator dla swojego systemu (albo nowy APK/IPA).
2. Ustawienia, zapisane słówka, statystyki i hasło w pęku kluczy zostają zachowane.
3. Gdy pojawi się reklama „Dodatkowe słówka", bot sam kliknie **Pomiń**.

## Wcześniejsze zmiany działają bez zmian

- **4.4.0:** tygodniowy cel sesji (desktop / Android / iOS), natywne logowanie na iOS, poprawka startu sesji na telefonie, userscript bez przypomnień.
- **4.3.3:** powiadomienia o końcu sesji i przypomnienia działają też na niepodpisanych buildach macOS (awaryjna ścieżka `osascript`).
- **4.3.2:** hasło desktopu szyfrowane w pęku kluczy systemu (`safeStorage`) z automatyczną migracją starego jawnego wpisu.
- **4.3.1:** aplikacja iOS nie crashuje na iOS 26, „Gotowe" to unoszący się przycisk, a Android ma kompaktowy wygląd.
- **4.3.0:** trzy losowe zakresy pauz — przed pisaniem, po błędzie lub nowym słówku i krótko po poprawnej odpowiedzi.

## Ograniczenia mobilne

- Sesja działa tylko przy otwartej aplikacji lub karcie — telefon może wstrzymać WebView w tle.
- Brak trybu ukrytego i pracy w tle; zostaw aplikację na pierwszym planie.
- System limituje liczbę oczekujących powiadomień, więc iOS odbudowuje je przy każdym otwarciu aplikacji.
- APK i IPA nie są w Play Store ani App Store.

## Instalatory desktopowe są niepodpisane

- **Windows:** SmartScreen → **More info** → **Run anyway**.
- **macOS:** kliknij instalator prawym przyciskiem → **Open**, albo zatwierdź aplikację w **System Settings → Privacy & Security**.

Aktualizacja desktopu polega na pobraniu i uruchomieniu nowego instalatora. Ustawienia, zapisane słówka, przypomnienia i statystyki w folderze danych zostają zachowane.

## Pełna lista zmian

Zobacz [`CHANGELOG.md`](https://github.com/bmonekkk/instaling-bot/blob/master/CHANGELOG.md).
