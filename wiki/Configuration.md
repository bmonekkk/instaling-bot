# ⚙️ Konfiguracja

Wzór wszystkich opcji: [`config/Config.defaults.json`](https://github.com/bmonekkk/instaling-bot/blob/master/config/Config.defaults.json).
Desktop pokazuje najważniejsze opcje w GUI, ale pełny plik można edytować ręcznie.

## Pliki i foldery

### Desktop

| System | Folder danych |
|---|---|
| Windows | `%APPDATA%\instaling-bot` |
| macOS | `~/Library/Application Support/instaling-bot` |

### CLI

`config/` w katalogu projektu. Po instalacji `curl`: `~/.local/share/instaling-bot/config/`.

### Zawartość

```text
config/Config.json        ustawienia i dane logowania
config/SavedWords.json    zapamiętane tłumaczenia
stats.json                statystyki sesji (wspólne z CLI)
reminder-state.json       stan przypomnień
logs/last-run.log         log ostatniego uruchomienia
pages/                    diagnostyczne zrzuty HTML
screenshots/              diagnostyczne zrzuty ekranu
```

`Config.json`, `SavedWords.json`, `stats.json` i logi nie powinny trafiać do repozytorium.

### Mobile

Aplikacje mobilne **nie czytają `Config.json`** i nie mają osobnego `Config.json` do
edytowania. Ustawienia i zapamiętane słówka trzymają w pamięci WebView (Android/iOS) albo w
`GM_setValue` (userscript). Język przełączasz w aplikacji (**PL/EN**), a nie w pliku.

## Najważniejsze opcje

| Opcja | Znaczenie |
|---|---|
| `credentials.login` / `password` | dane logowania do InstaLing. W desktopie hasło jest zapisywane jako `password_enc` (szyfrowane przez `safeStorage`); CLI nadal czyta `password` lub zmienne środowiskowe |
| `valid_chance` | część poprawnych odpowiedzi, np. `0.8` = 80% |
| `show_browser` | pokazuje okno Chrome; `false` na serwerze bez GUI |
| `mute_audio` | wycisza dźwięk przeglądarki |
| `window_width` / `window_height` | rozmiar okna Chrome |
| `debug` | dodatkowe logi i zrzuty stron |
| `reminder.enabled` | włącza przypomnienie |
| `reminder.time` | godzina `HH:MM`, domyślnie `17:00` |
| `reminder.repeat_minutes` | powtarzanie co N minut, `0` = raz dziennie |
| `reminder.weekly_goal` | tygodniowy cel sesji (poniedziałek–niedziela), `0` = wyłączony. Po osiągnięciu celu przypomnienia milkną do następnego poniedziałku |
| `background.run_in_tray` | zamykanie okna chowa aplikację do zasobnika |
| `background.start_at_login` | uruchamianie przy logowaniu systemu |
| `notifications.session_finished` | powiadomienie o końcu sesji, gdy okno jest ukryte lub zminimalizowane (`true` domyślnie). Na macOS niepodpisany build wysyła je awaryjną ścieżką `osascript` |
| `language` | język interfejsu desktopowego: `pl` lub `en`; przełącznik **PL/EN** jest na pasku menu |
| `INSTALING_LOGIN` / `INSTALING_PASSWORD` | zmienne środowiskowe z danymi logowania; mają pierwszeństwo przed `Config.json` |

## Humanizacja pisania

- `delays.think_min` / `think_max` — pauza po pojawieniu się słówka, przed pierwszym znakiem (domyślnie 1500–4000 ms).
- `delays.review_min` / `review_max` — pauza przed „dalej" po błędzie, literówce, pustym polu lub nowym słówku (2500–5500 ms).
- `delays.review_correct_min` / `review_correct_max` — krótsza pauza przed „dalej" po poprawnej odpowiedzi (500–1200 ms).
- `delays.type_min` / `type_max` — opóźnienie na literę.
- `delays.type_pause_chance` — szansa na pauzę w trakcie pisania.
- `delays.typo_chance` — szansa na symulowaną literówkę z backspace.
- `delays.click_min` / `click_max` — dawna pauza po kliknięciu; ukryta w panelach, nadal działa jako fallback.
- `delays.nav_min` / `nav_max` — dawna pauza przed przejściem dalej; ukryta w panelach, nadal działa jako fallback.
- `delays.quick_click_min` / `quick_click_max` — krótka pauza po nawigacji.

Te same czasy (`think_min`/`think_max`, `review_min`/`review_max`, `review_correct_min`/
`review_correct_max`, `type_min`/`type_max`, `typo_chance`, `type_pause_chance`) wraz z
`valid_chance` możesz ustawić także na telefonie (APK/IPA) i w userscripcie; przycisk
przywracania domyślnych resetuje je jednym kliknięciem.

Więcej w [README → Konfiguracja](https://github.com/bmonekkk/instaling-bot#%EF%B8%8F-konfiguracja)
i [README → Humanizacja](https://github.com/bmonekkk/instaling-bot#-humanizacja-pisania).

## Prywatność

Bot działa lokalnie. Nie wysyła danych logowania ani słówek na żaden serwer. Dane trafiają
do plików w folderze aplikacji. Desktop nie zapisuje hasła jawnym tekstem: `Config.json`
zawiera tylko zaszyfrowany `password_enc` z systemowego pęku kluczy (Keychain / DPAPI /
libsecret), a silnik dostaje odszyfrowaną wartość przez zmienne środowiskowe na czas jednego
przebiegu. Plik ma też uprawnienia tylko dla właściciela (`600` na macOS/Linux, prywatna
lista ACL na Windows), a hasła są maskowane w logach i powiadomieniach. Jeśli pęk kluczy
jest niedostępny (np. minimalny Linux bez libsecret), aplikacja zachowuje dotychczasowe
zachowanie zamiast zgubić hasło. Zamiast zapisywać hasło w pliku, możesz użyć
`INSTALING_LOGIN` i `INSTALING_PASSWORD`. Nie publikuj `Config.json` ani logów — usuń z nich
dane osobowe przed wklejeniem do issue.

Adres `sites.login` jest walidowany: musi wskazywać oficjalną stronę logowania `instaling.pl`
po HTTPS. Dzięki temu zmodyfikowany `Config.json` nie może przekierować loginu i hasła na obcą
stronę.
