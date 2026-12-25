# StudyHub (Flutter + Rust)

Нативное Android-приложение **StudyHub**, переписанное с React + TypeScript на **Flutter (Dart)** + **Rust** через `flutter_rust_bridge` (v2.13.0) + отдельный backend-сервер на **Rust (`axum`)**.

---

## Разделение ответственности (Dart vs Rust)

- **Dart (`lib/`):** только UI (виджеты, 10 тем и 8 градиентов, анимации, 5-табовая навигация, переводы `ru/en/kk/uk`, LaTeX-формулы) и доступ к платформе Android (точные будильники `AlarmManager`, системные уведомления, выбор фото из галереи, импорт/экспорт JSON-файлов). Бизнес-логики в Dart нет.
- **Rust (`rust/`):** вся бизнес-логика и хранение данных в `app_support_dir` (атомарная запись JSON): настройки, активная вкладка, расписание и недельные переопределения, репетиторство, звонки и таймеры, точные будильники, Pomodoro (по абсолютному `ends_at_epoch_ms`), решатель уравнений/процентов/пропорций/среднего, правила и боты 5 игр, рекорды, поиск по настройкам на 4 языках, совместимый импорт/экспорт JSON (включая `favFormulas` и старые бэкапы).
- **Сервер (`server/`):** `axum` + `tokio` + `reqwest`. Ключ `GEMINI_API_KEY` хранится только в переменной окружения сервера. Встроены: per-IP rate limit, общий дневной лимит запросов к Gemini (`DAILY_GEMINI_LIMIT`), ограничение размера тела (`10 MB`) и фото (`6 MB`), `Bearer`-токен клиента (`STUDYHUB_CLIENT_TOKEN`) и CORS.

---

## Структура проекта

### Dart (`lib/`)
- `lib/main.dart` — точка входа, инициализация `RustLib`, загрузка состояния, общий контроллер Pomodoro, тосты, обработка системной кнопки «Назад».
- `lib/widgets/app_shell.dart` — шапка `52 px`, фоновый слой (`solid`/`gradient`/`image` + blur/dim), `IndexedStack` из 5 вкладок с отдельными `ScrollController`, нижняя навигация (`bar`/`pill`/`dot`/`none`, `icons-labels`/`icons-only`).
- `lib/widgets/ui_primitives.dart`, `lib/widgets/confirm_modal.dart` — `UiCard`, `UiInset`, `UiAccentButton`, `UiOutlineButton`, `showStudyHubConfirmModal`.
- `lib/theme/theme_presets.dart` — 10 пресетов тем (`dark`, `amoled`, `light`, `cyber`, `neon`, `ocean`, `sunset`, `emerald`, `graphite`, `pastel`), 8 градиентов, `ResolvedThemeTokens`, контраст-хелперы.
- `lib/i18n/app_translations.dart` — полная локализация (`ru`, `en`, `kk`, `uk`).
- `lib/utils/tab_icons.dart` — иконки `lucide_icons_flutter` с 3 толщинами, 4 пака иконок, эмодзи и картинки.
- `lib/data/assessments.dart`, `lib/data/formulas_data.dart` (270 формул), `lib/data/tables_data.dart` (5 таблиц).
- `lib/services/alarm_service.dart` — мост к Android `MethodChannel` для точных будильников звонков и Pomodoro.
- `lib/services/gemini_client.dart` — HTTP-клиент к `axum`-серверу (`baseUrl` и `clientToken` берутся из конфигурации Rust).
- **Экраны (`lib/screens/`):**
  1. `home_tab.dart` — часы, hero-кольцо обратного отсчёта (24 риски), уроки сегодня, контрольные/СОР/СОЧ, ДЗ с чек-листом, репетиторство, Pomodoro (`25/5`, `45/10`), быстрые заметки.
  2. `schedule_tab.dart` + `tutor_schedule_panel.dart` — режимы «Школа» / «Репетиторство», живой баннер звонков, переключатель недель с override-неделями, дни `Пн..Сб`, карточки уроков + inline ДЗ, модалки урока/звонков/AI-импорта.
  3. `tools_tab.dart` — «Формулы» (поиск, предмет, класс, быстрые ссылки, LaTeX через `flutter_math_fork`, таблицы), «Избранное», «Решатель» (квадратное + прямая/обратная Виета, линейное, проценты `of`/`whole`/`change`, пропорция, среднее/медиана).
  4. `games_tab.dart` + `lib/screens/games/` — 2048, Сапёр (`8×8`/`10×10`), Память (`4×4`/`5×4`), Реакция (5 раундов), Крестики-нолики (minimax-бот `easy`/`hard`).
  5. `settings_tab.dart` + `appearance_section.dart` — поиск настроек, быстрый выбор языка, 5 разделов (*Внешний вид и карточки*, *Главная и часы*, *Звонки и уведомления*, *ИИ для расписания*, *Профиль и данные*), 7 подвкладок внешности, настройка сервера, JSON экспорт/импорт.

### Rust (`rust/src/`)
- `api.rs` — публичное API для `flutter_rust_bridge`.
- `models.rs` — структуры данных (`AppSettings`, `WeeklySchedule`, `WeeklyTutorSchedule`, `BellSlot`, `PomodoroSnapshot`, `State2048`, `ServerConfig` и др.).
- `storage.rs` — нормализация настроек и атомарное чтение/запись JSON-файлов.
- `schedule.rs` — недельная математика, локализованные даты (в т.ч. `kk`), `compute_live_schedule_status`, `compute_upcoming_bell_alarms`.
- `pomodoro.rs` — `PomodoroStateData` с подсчётом по `ends_at_epoch_ms`.
- `solver.rs` — вся математика решателя (`solve_quadratic`, `solve_vieta_reverse`, `solve_linear`, `solve_percent`, `solve_proportion`, `solve_average`).
- `games.rs` — логика и боты 2048, Сапёра, Памяти, Крестиков-ноликов и хранение рекордов.
- `backup.rs` — совместимый экспорт/импорт JSON (с `favFormulas` и обратной совместимостью).
- `settings_search.rs` — локализованный поиск настроек (`ru`, `en`, `kk`, `uk`).

### Android (`android/`)
- `StudyHubAlarmReceiver.kt`, `MainActivity.kt`, `AndroidManifest.xml` — точные будильники (`SCHEDULE_EXACT_ALARM` + `RECEIVE_BOOT_COMPLETED` с перепланировкой после перезагрузки).
- `android/app/build.gradle.kts` — подпись release-APK постоянным keystore (`android/app/studyhub-release.jks` + `android/key.properties`, не коммитятся в Git).

---

## Команды разработки и сборки

```powershell
# 1. Тесты Rust (ядро и сервер)
cd rust; cargo test
cd ..\server; cargo test

# 2. Генерация биндингов flutter_rust_bridge (после правки rust/src/api.rs или models.rs)
flutter_rust_bridge_codegen generate

# 3. Проверка Dart и виджет-тесты
flutter analyze --no-pub
flutter test --no-pub

# 4. Сборка нативных библиотек Rust для Android и релизного APK
$env:ANDROID_NDK_HOME = "C:\Android\Sdk\ndk\28.2.13676358"
cd rust; cargo ndk -t arm64-v8a -t armeabi-v7a -t x86_64 -o ..\android\app\src\main\jniLibs build --release
cd ..; flutter build apk --release --no-pub
```

Итоговый APK: `build/app/outputs/flutter-apk/app-release.apk`.
Для обновления поверх установленного приложения на телефоне повышайте `version` в `pubspec.yaml` (например `1.0.2+3`).
