# instaling-bot 4.4.0 — tygodniowy cel sesji i natywne logowanie na iOS

Wydanie 4.4.0 dodaje **tygodniowy cel sesji** na desktopie, Androidzie i iOS oraz porządkuje logowanie i start sesji na telefonie.

## Nowości

- 🎯 **Tygodniowy cel sesji.** W ustawieniach przypomnień ustawiasz, ile sesji potrzebujesz w tygodniu (licząc od **poniedziałku** do niedzieli). Gdy cel zostanie osiągnięty, przypomnienia milkną do następnego poniedziałku. `0` wyłącza cel — wtedy działa samo codzienne przypomnienie. Postęp widać w interfejsie, np. „Tygodniowy cel sesji: 3/3”.
- 🍏 **Natywne logowanie na iOS.** Strona logowania to formularz www, więc iOS pokazywał tam systemowy pasek z chevronami i „Done”. Aplikacja wykrywa logowanie i otwiera klasyczne pola **Email / login** i **Hasło** z czystym przyciskiem **Gotowe** (tym samym co w ustawieniach). „Zaloguj” wypełnia formularz na stronie i wysyła go; arkusz można zamknąć i zalogować się bezpośrednio na stronie.
- 📱 **Poprawka startu sesji na telefonie.** Strona „przygotuj się” z przyciskiem **Kontynuuj** nie jest już mylona z końcem sesji — bot klika dalej, tak jak desktop.
- ☕ **Wsparcie na Ko-fi w aplikacjach mobilnych.** APK i IPA mają przycisk **☕** w pasku tytułu, a panel userscriptu link pod linkiem do GitHuba.

## Zmiany

- 🌐 **Userscript bez przypomnień.** Banner i ustawienia przypomnień zniknęły z userscriptu — działały tylko przy otwartej karcie. Przypomnienia i tygodniowy cel sesji zostają na desktopie, Androidzie i iOS.

## Pobierz

| System | Plik | Uwagi |
|---|---|---|
| Windows 10/11 (x64) | `instaling-bot-4.4.0-setup-win64.exe` | instalator NSIS |
| macOS 13+ (ARM64) | `instaling-bot-4.4.0-macos-arm64.pkg` | procesory Apple |
| macOS 13+ (Intel) | `instaling-bot-4.4.0-macos-x64.pkg` | procesory Intel |
| Android 7+ (uniwersalny) | `instaling-bot-4.4.0-android.apk` | APK, WebView |
| iPhone / iPad (iOS 16+) | `instaling-bot-4.4.0-ios.ipa` | SideStore/AltStore, bez podpisu |
| Safari iOS/iPadOS / Firefox Android | `instaling-bot.user.js` | userscript (4.4.0), aktualizuje się sam |
| Linux / terminal | — | CLI: `instaling-bot --help` |

> **Aktualizacja userscriptu (4.4.0).** Menedżery skryptów pobiorą nową wersję automatycznie przez `releases/latest/download/instaling-bot.user.js`.

## Co się zmienia po aktualizacji

1. Pobierz i uruchom nowy instalator dla swojego systemu (albo nowy APK/IPA).
2. W ustawieniach przypomnień ustaw **tygodniowy cel sesji** (0 = wyłączony).
3. Na iOS przy logowaniu pojawi się natywny arkusz z czystym przyciskiem **Gotowe**.
4. Ustawienia, zapisane słówka, statystyki i hasło w pęku kluczy zostają zachowane.

## Wcześniejsze zmiany działają bez zmian

- **4.3.3:** powiadomienia o końcu sesji i przypomnienia działają też na niepodpisanych buildach macOS (awaryjna ścieżka `osascript`).
- **4.3.2:** hasło desktopu szyfrowane w pęku kluczy systemu (`safeStorage`) z automatyczną migracją starego jawnego wpisu.
- **4.3.1:** aplikacja iOS nie crashuje na iOS 26, „Gotowe” to unoszący się przycisk, a Android ma kompaktowy wygląd.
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
