# MusclePet v1, план 4: платформа (без платного аккаунта)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Всё, что нужно до TestFlight и не требует платного аккаунта Apple Developer:
- данные в общем контейнере App Group (с версиями схемы);
- напоминания;
- виджет;
- анонимная аналитика;
- отладочное меню;
- иконка приложения, тексты в String Catalog, версии в Info.plist;
- мелочи из ревью плана 3;
- политика конфиденциальности.

Выпуск в TestFlight требует платного аккаунта, его шаги — в [testflight.md](testflight.md).

**Architecture:** Чистые правила — в `MusclePetCore`: какие напоминания нужны и когда. Приложение превращает их в системные уведомления. Виджет не открывает базу. Приложение после каждой записи кладёт в контейнер App Group маленький файл `widget-state.json`: состояние на сегодня и на 3 дня вперёд «если ничего не записывать». Виджет только читает этот файл. Код, общий для приложения и виджета, лежит в `App/Shared`. Аналитика идёт через протокол `AnalyticsSink`: в тестах — запись событий, в сборке — TelemetryDeck, если задан App ID, иначе только лог.

**Tech Stack:** как в плане 3 + WidgetKit, UserNotifications, TelemetryDeck Swift SDK (SPM). Тесты приложения — `scripts/test-app.sh` (`SIM_UDID=…` — iPhone SE). Тесты ядра — `cd Packages/MusclePetCore && swift test`. Свой iPhone — `scripts/run-device.sh`.

**Spec:** [v1-design.md](v1-design.md) — §6.5–6.6, §7, §9.1–9.2, §9.5, §12.1–12.2. [v1-roadmap.md](v1-roadmap.md) — «Заметки для плана 2», «Заметки для планов 3 и 4», «Заметки для плана 4». [visual-style.md](visual-style.md).

## Global Constraints

- **Всё, что действует с плана 3:** iOS 17+, iPhone, портрет, Swift 6; никаких системных эмодзи и текста в картинках; стадия бобра на экране — только показанная (`highestStage`); Dynamic Type до самого крупного размера на iPhone SE.
- **App Group:** `group.app.musclepet`. Подпись — бесплатная личная команда (проверено 2026-12-03: группа регистрируется через Xcode, профиль её содержит). Если контейнер группы недоступен, приложение работает в своём контейнере, а виджет показывает заглушку.
- **Даты:** дни (`DayKey`) и время напоминаний считаются по григорианскому календарю в часовом поясе телефона (урок исправления 1 из плана 3).
- **Напоминания** — только локальные, не больше 7 запланированных за раз, у всех идентификатор `reminder-…`.
- **Аналитика:** только 8 событий из §12.1. Параметры — только из списка: `day` (`today`/`yesterday`), `stage`, `answer`, `kind`. Никогда не отправляются имя бобра, число ладоней и время записи.
- **Сторонние библиотеки:** только TelemetryDeck (Rive — в плане 6).
- **Отладочное** (флаги запуска, меню, заполнение дней) существует только в `DEBUG`.
- **Тексты** — в String Catalog (`ru` — исходный язык). Имя бобра в текстах — только в именительном падеже: имя любое, склонять его нельзя.

## Review Focus

1. **Время напоминания раньше 04:00** (например, 02:30) и день перехода на летнее время. Напоминание дня D приходит в 02:30 следующего числа и по местным часам. → задача 2.
2. **Перенос старых данных.** На телефоне уже есть записи планов 2–3 в контейнере приложения. Первый запуск переносит их в группу целиком (вместе с `-wal`). Второй запуск ничего не трогает. Если база уже есть в обоих местах, побеждает база в группе. → задача 1.
3. **Виджет после 04:00 без открытия приложения:** 0 из новой нормы, настроение по правилам (сонный после дня без ладоней). Стадия — показанная, а не та, до которой бобёр дорос без показа эволюции. → задача 4.
4. **Уведомления запрещены или потом выключены в настройках iPhone.** Ничего не планируется и ничего не падает. Настройки объясняют, где включить. → задача 3.
5. **Смена часового пояса** (поездка). Напоминания приходят по местному времени, расписание пересобирается при `significantTimeChange`. → задача 3.

## Файлы

```
Packages/MusclePetCore/Sources/MusclePetCore/
  Reminders.swift                  — ReminderSettings, PlannedReminder, ProgressEngine.reminders(…)
App/Shared/                        — компилируется и в приложение, и в виджет
  AppGroup.swift                   — идентификатор группы, общие UserDefaults
  Palette.swift, ArtName.swift     — перенесены из Home/PalmPanel.swift и Pet/PetView.swift
  WidgetState.swift                — состояние виджета, файл widget-state.json, шкала времени
  WidgetViews.swift                — вид маленького и среднего виджета
App/MusclePet/
  Persistence/Schema.swift         — SchemaV1, план миграций (модели переезжают сюда)
  Persistence/StoreLocation.swift  — где лежит база, перенос старой базы
  Persistence/ProgressStore.swift  — контейнер по URL, кеш days(), didSave, безопасная запись профиля
  Reminders/…                      — тексты, клиент центра уведомлений, планировщик, делегат
  Analytics/…                      — события, AnalyticsSink, TelemetryDeck, лог
  Settings/…                       — напоминания, отладочный раздел
  Resources/Localizable.xcstrings
App/MusclePetWidget/               — расширение: WidgetBundle, TimelineProvider, Assets, Localizable.xcstrings
Art/tools/…                        — PNG иконки приложения, каталог картинок виджета
docs/privacy-policy.md, docs/testflight.md
```

---

### Task 1: Данные — версии схемы, контейнер App Group, безопасная запись

**Files:**
- Create: `Persistence/Schema.swift`, `Persistence/StoreLocation.swift`, `App/Shared/AppGroup.swift`, `App/MusclePet/MusclePet.entitlements` (генерирует XcodeGen)
- Modify: `Persistence/Models.swift` (модели переезжают в `SchemaV1`), `Persistence/ProgressStore.swift`, `Persistence/DebugLaunch.swift`, `MusclePetApp.swift`, `Settings/SettingsModel.swift` (вибрация в общих настройках), `project.yml`, `scripts/run-device.sh`
- Test: `ProgressStoreTests.swift`, `StoreLocationTests.swift`

**Interfaces:**
- Produces:
  - `enum SchemaV1: VersionedSchema` (версия 1.0.0, модели как сейчас); `typealias PalmEntry = SchemaV1.PalmEntry` и т. д.; `enum MigrationPlan: SchemaMigrationPlan` со схемой V1 и без этапов.
  - `enum AppGroup { static let id = "group.app.musclepet"; static var defaults: UserDefaults; static var containerURL: URL? }`. `defaults` — общие настройки группы, при недоступной группе — `.standard`.
  - `enum StoreLocation`:
    - `static func storeURL(groupContainer: URL?, appSupport: URL) -> URL` — `<группа>/Library/Application Support/MusclePet.store`, без группы — `<appSupport>/default.store`;
    - `@discardableResult static func moveLegacyStore(from appSupport: URL, to storeURL: URL) throws -> Bool` — переносит `default.store`, `-shm`, `-wal`, если в новом месте базы ещё нет.
  - `ProgressStore.makeContainer(at url: URL?) throws -> ModelContainer` (`nil` — в памяти) вместо `makeContainer(inMemory:)`.
  - `ProgressStore.didSave: (@MainActor () -> Void)?` — вызывается после каждого удачного сохранения. На него задачи 3 и 4 вешают напоминания и виджет.
  - `ProgressStore.currentDate: Date` — «сейчас» хранилища (задача 6 сдвигает его в отладке).
- Изменения в поведении:
  - `profile()` читает неизвестную стадию больше 2 как «взрослый», а не «малыш»;
  - запись профиля никогда не понижает `highestStage` и сохраняет неизвестные названия событий;
  - `days()` кешируется до следующего сохранения или смены `today`;
  - `-resetData` стирает базу в обоих местах и общие настройки;
  - `run-device.sh` больше не подменяет `PRODUCT_BUNDLE_IDENTIFIER`: подмена ломала бы идентификатор виджета.

- [ ] **Step 1: Падающие тесты:**
  - `StoreLocationTests` (временные папки):
    - `storeInGroupWhenAvailable`;
    - `storeInAppSupportWithoutGroup`;
    - `legacyStoreMovedOnce` — три файла переехали; повторный вызов возвращает `false` и ничего не трогает;
    - `groupStoreWinsOverLegacy` — обе базы есть: группа не тронута, `false`.
  - `existingUnversionedStoreOpens` — база, созданная старым способом (`Schema([...])` без версий) с одной ладонью, открывается через `makeContainer(at:)`, ладонь на месте.
  - `unknownEventsSurviveWrite` — `shownEvents = ["evolvedToTeen", "builtDam"]`, `markShown(.askCeiling)` → `"builtDam"` остался.
  - `unknownStageKept` — `highestStage = 3` → `profile().highestStage == .adult`; после `markShown` в записи по-прежнему 3.
  - `didSaveCalledOnLog` — `logPalm` вызывает `didSave`.
- [ ] **Step 2: Убедиться, что падают** (`scripts/test-app.sh -only-testing:MusclePetTests`).
- [ ] **Step 3: Реализовать.** В `project.yml` у приложения `entitlements` с группой. Вибрация читается из `AppGroup.defaults`; при первом чтении значение переносится из `.standard`.
- [ ] **Step 4: Рефакторинг под зелёными тестами:** кеш `days()`. Добавить тест `daysCacheFollowsWrites` (лог, отмена, `ensureDayRecord`, смена дня видны сразу). Он проходит и до кеша, и после — это страховка рефакторинга.
- [ ] **Step 5: Полный прогон** `scripts/test-app.sh` — всё зелёное.
- [ ] **Step 6: На телефоне:** `scripts/run-device.sh`. Записи планов 2–3 на месте (дни силы в табличке те же, что до установки).
- [ ] **Step 7: Commit** — `feat(app): versioned schema, App Group store, safe profile writes`

---

### Task 2: Ядро — какие напоминания нужны

**Files:**
- Create: `Packages/MusclePetCore/Sources/MusclePetCore/Reminders.swift`
- Test: `Packages/MusclePetCore/Tests/MusclePetCoreTests/ReminderTests.swift`

**Interfaces:**
- Produces:
  - `public struct ReminderTime: Sendable, Equatable, Codable { public var hour: Int; public var minute: Int }`
  - `public struct ReminderSettings: Sendable, Equatable, Codable` — `enabled = true`, `midday = 13:00`, `evening = 19:00`
  - `public enum ReminderKind: String, Sendable, Codable { case midday, evening, missYou }`
  - `public struct PlannedReminder: Sendable, Equatable` — `kind`, `day: DayKey` (день приложения), `fireAt: DateComponents` (григорианская дата и время, без часового пояса), `palmsLeft: Int`, `var id: String { "reminder-\(kind.rawValue)-\(day.number)" }`
  - `extension ProgressEngine { public func reminders(now: Date, clock: DayClock, days: [DayKey: DayLog], profile: ProfileState, settings: ReminderSettings) -> [PlannedReminder] }`
- **Правила (§7):**
  - для сегодня и 2 следующих дней: дневное — если в этот день 0 ладоней, вечернее — если норма не набрана (`palmsLeft = норма − ладони`);
  - в будущие дни ладоней 0, норма — как у нового дня;
  - уже прошедшие моменты пропускаются;
  - `missYou` — один раз, день `сегодня + 7` в дневное время;
  - время раньше границы дня (04:00) относится к следующему числу;
  - выключено — пустой список.

- [ ] **Step 1: Падающие тесты** (Берлин, норма малыша 2):
  - `morningPlansThreeDaysAndMissYou` — 2026-12-03 09:00, пусто → 7 штук: дневное и вечернее на 3, 4, 5 декабря и `missYou` на 10 декабря; вечерние с `palmsLeft == 2`.
  - `afternoonWithOnePalm` — 14:00, 1 из 2 → сегодня только вечернее с `palmsLeft == 1`.
  - `goalReachedNothingToday` — 2 из 2 → на сегодня ничего, завтра оба.
  - `lateEveningSkipsToday` — 20:00 → на сегодня ничего.
  - `beforeBoundaryIsPreviousDay` — 2026-12-04 03:00 (день приложения 3 декабря) → ничего за 3 декабря; дневное за 4 декабря — `fireAt` 4 декабря 13:00.
  - `earlyTimeGoesToNextDate` — дневное в 02:30 → для дня 5 декабря `fireAt` 6 декабря 02:30.
  - `dstDayKeepsWallClock` — 2026-03-29 → `fireAt.hour == 13`.
  - `disabledPlansNothing`.
- [ ] **Step 2: Убедиться, что падают** (`swift test`, ошибка компиляции).
- [ ] **Step 3: Реализовать.**
- [ ] **Step 4: Убедиться, что проходят** (все тесты ядра).
- [ ] **Step 5: Commit** — `feat(core): reminder planning rules`

---

### Task 3: Напоминания в приложении

**Files:**
- Create: `Reminders/ReminderTexts.swift`, `Reminders/NotificationCenterClient.swift`, `Reminders/ReminderScheduler.swift`, `Reminders/NotificationDelegate.swift`, `Reminders/ReminderSettingsStore.swift`
- Modify: `MusclePetApp.swift`, `Onboarding/OnboardingModel.swift`, `OnboardingView.swift`, `Settings/SettingsModel.swift`, `SettingsView.swift`, `Home/HomeView.swift`, `Persistence/DebugLaunch.swift`
- Test: `ReminderSchedulerTests.swift`, `SettingsModelTests.swift`, `SettingsUITests.swift`

**Interfaces:**
- Consumes: задачи 1 и 2.
- Produces:
  - `enum ReminderTexts { static func body(_ reminder: PlannedReminder, name: String) -> String }`
  - `protocol NotificationCenterClient: AnyObject`:
    - `authorizationStatus() async -> UNAuthorizationStatus`
    - `requestAuthorization() async -> Bool`
    - `pendingIdentifiers() async -> [String]`
    - `add(_ request: UNNotificationRequest) async throws`
    - `removePending(_ ids: [String])`
    - реализация — `SystemNotificationCenter`, в тестах — фейк
  - `@MainActor final class ReminderScheduler`:
    - `init(center:store:settings:)`
    - `func reschedule() async` — без разрешения убирает свои и выходит; иначе убирает свои лишние и ставит запланированные (`UNCalendarNotificationTrigger`, `repeats: false`)
    - `func requestPermissionIfNeeded() async`
  - `ReminderSettingsStore` — `ReminderSettings` в `AppGroup.defaults`.
- **Тексты** (имя в именительном падеже; формулировка вечернего изменена против §7 из-за склонения — согласовать с пользователем):
  - дневное: «Бобби проголодался. Как насчёт ладони белка на обед?»
  - вечернее: «Бобби ждёт ещё 2 ладони — и будет день силы» («1 ладонь», «2 ладони», «5 ладоней»)
  - «скучает»: «Бобби скучает. Заглянешь?»
- **Когда пересобирается:** `store.didSave`, возврат в приложение, `significantTimeChange`, изменение настроек.
- **Разрешение** спрашивается по «Начать» в конце знакомства. Флаг `-skipReminderPrompt` (только `DEBUG`) — для UI-тестов.
- **Настройки, раздел «Напоминания»:**
  - переключатель `settingsReminders`;
  - время «Днём» `settingsMidday` и «Вечером» `settingsEvening` — видны, когда включено;
  - если запрещено в iPhone — подпись «Уведомления выключены в настройках iPhone» и кнопка «Открыть настройки».
- **Нажатие на уведомление** открывает главный экран; событие аналитики подключает задача 5.

- [ ] **Step 1: Падающие тесты:**
  - `textsAreFriendly` — три текста дословно, плюс «1 ладонь» и «5 ладоней».
  - `authorizedSchedulesPlanned` — фейк «разрешено», 09:00 → 7 запросов, идентификаторы из ядра, тексты с именем.
  - `deniedSchedulesNothing` — «запрещено» → 0 запросов, старые `reminder-…` убраны.
  - `rescheduleRemovesStale` — висит `reminder-evening-20261203`, норма набрана → он убран.
  - `disabledClearsAll` — выключено → свои убраны.
  - `triggerFollowsPhoneTimeZone` (Review Focus 5) — у триггеров нет часового пояса в `dateComponents`, время — 13:00 и 19:00 по часам телефона.
  - `reminderSettingsPersist` — выключение и время переживают новую `SettingsModel`.
  - UI `testReminderSettings` — раздел есть; выключение прячет время.
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.** В `OnboardingUITests` — флаг `-skipReminderPrompt`.
- [ ] **Step 4: Полный прогон.**
- [ ] **Step 5: На телефоне:** `run-device.sh`. В отладочном меню (задача 6) или через время «через минуту» проверить, что уведомление приходит с правильным текстом.
- [ ] **Step 6: Commit** — `feat(app): local reminders with settings and permission`

---

### Task 4: Виджет

**Files:**
- Create: `App/Shared/WidgetState.swift`, `App/Shared/WidgetViews.swift`, `App/Shared/Palette.swift`, `App/Shared/ArtName.swift`, `App/MusclePetWidget/MusclePetWidget.swift`, `App/MusclePetWidget/Info.plist` (генерирует XcodeGen), `App/MusclePetWidget/Localizable.xcstrings`
- Modify: `project.yml` (цель виджета, общий `App/Shared`), `Art/tools/export-xcassets.mjs` (второй каталог `App/MusclePetWidget/Assets.xcassets`: 12 бобров и две ладони), `MusclePetApp.swift`, `Home/PalmPanel.swift`, `Pet/PetView.swift`
- Test: `WidgetStateTests.swift`, `WidgetViewsRenderTests.swift`

**Interfaces:**
- Consumes: задача 1 (`AppGroup`, `didSave`).
- Produces:
  - `struct WidgetDay: Codable, Equatable { let day: Int; let startsAt: Date; let stage: Stage; let mood: Mood; let palms: Int; let goal: Int }`
  - `struct WidgetState: Codable, Equatable`:
    - `let name: String; let days: [WidgetDay]`
    - `static func make(name:today:days:profile:engine:clock:) -> WidgetState` — сегодня и 3 следующих дня; стадия — `highestStage`; настроение — `engine.mood` для каждого дня при неизменной истории; `startsAt` — начало дня (04:00)
    - `static let placeholder` — «Бобби», малыш, 0 из 2
    - `func entries(now: Date) -> [(date: Date, day: WidgetDay)]` — первый элемент — день, идущий сейчас, дальше — по началу каждого следующего
  - `struct WidgetStateFile { init(directory: URL); func write(_:) throws; func read() -> WidgetState? }` — файл `widget-state.json`.
  - `struct BeaverWidgetView: View` — `day: WidgetDay`, `name: String`, `family: WidgetFamily`.
- **Виджет:**
  - вид `BeaverWidget`, размеры `.systemSmall` и `.systemMedium`, название «Бобёр», описание «Сколько ладоней сегодня»;
  - маленький: бобёр, «2 из 4», имя;
  - средний: бобёр слева; справа имя, ряд ладоней, «2 из 4 ладоней»;
  - фон — стена хатки `#ffe9dc` через `containerBackground`;
  - подпись VoiceOver — как у бобра на главном экране плюс «2 из 4 ладоней»;
  - шкала времени — `entries(now:)`, политика `.never`: приложение перезагружает её через `WidgetCenter.shared.reloadAllTimelines()` после каждого `didSave` и при открытии.
- **Цель `MusclePetWidget`:**
  - тип `app-extension`, bundle `app.musclepet.MusclePet.Widget`;
  - entitlements с той же группой;
  - зависит от `MusclePetCore`;
  - встроена в приложение.

- [ ] **Step 1: Падающие тесты:**
  - `todayMatchesHome` — ладони, норма, настроение и стадия сегодняшнего дня совпадают с `HomeModel`.
  - `nextDaysWithoutLogs` (Review Focus 3) — 3 декабря 1 из 2. Тогда 4 декабря: 0 из 2, `startsAt` = 4 декабря 04:00 по Берлину, настроение обычное. 5 декабря — сонный, 6 декабря — грустный.
  - `shownStageOnly` — 7-й день силы записан, эволюция не показана → стадия малыш во всех днях.
  - `entriesFollowBoundary` — `now` = 4 декабря 03:00 → первый элемент — 3 декабря, следующий — 4 декабря 04:00.
  - `fileRoundTrip` — запись и чтение во временной папке; нет файла → `nil`.
  - `WidgetViewsRenderTests` — `ImageRenderer` для маленького и среднего (малыш-радуется, взрослый-грустный, самый крупный шрифт) → вложения PNG для просмотра; проверка, что картинка не пустая.
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.** Перегенерировать каталоги: `node Art/tools/export-xcassets.mjs`.
- [ ] **Step 4: Полный прогон.** Посмотреть PNG виджетов (стыки, обрезка, крупный шрифт).
- [ ] **Step 5: Шаг пользователя (один раз):** в Xcode у цели `MusclePetWidget` → Signing & Capabilities → App Groups → `group.app.musclepet`, как сделали 2026-12-03 для приложения. Без этого `run-device.sh` не подпишет виджет.
- [ ] **Step 6: На телефоне:** `run-device.sh`, добавить виджет на экран «Домой», записать ладонь — виджет обновился.
- [ ] **Step 7: Commit** — `feat(widget): small and medium beaver widget from a shared state file`

---

### Task 5: Аналитика

**Files:**
- Create: `Analytics/AnalyticsEvent.swift`, `Analytics/AnalyticsSink.swift` (протокол, `LogSink`, `TelemetryDeckSink`)
- Modify: `project.yml` (пакет `https://github.com/TelemetryDeck/SwiftSDK`, `from: 2.0.0`; ключ Info.plist `TelemetryDeckAppID = $(TELEMETRYDECK_APP_ID)`, по умолчанию пусто), `MusclePetApp.swift`, `Home/HomeModel.swift`, `Onboarding/OnboardingModel.swift`, `Reminders/NotificationDelegate.swift`
- Test: `AnalyticsTests.swift`, `HomeModelTests.swift`, `OnboardingModelTests.swift`, `App/MusclePetTests/AppTestSupport.swift` (`RecordingSink`)

**Interfaces:**
- Produces:
  - `enum AnalyticsEvent: Equatable` — `onboardingCompleted`, `appOpen`, `palmLogged(yesterday: Bool)`, `palmUndone`, `strengthDay`, `stageReached(Stage)`, `ceilingAnswer(CeilingAnswer)`, `reminderOpened(ReminderKind)`:
    - `var name: String` — ровно названия из §12.1;
    - `var parameters: [String: String]` — только ключи `day`, `stage`, `answer`, `kind`.
  - `protocol AnalyticsSink: AnyObject { func send(_ event: AnalyticsEvent) }`. `HomeModel(store:analytics:)` и `OnboardingModel(store:analytics:)`, по умолчанию — `LogSink`.
- **Правила:**
  - `strength_day` — один раз на день приложения (номера отправленных дней — в `AppGroup.defaults`, последние 7);
  - `app_open` — при каждом переходе приложения в активное;
  - TelemetryDeck включается, только если `TelemetryDeckAppID` не пустой.

- [ ] **Step 1: Падающие тесты:**
  - `eventNamesMatchDesign` — 8 названий дословно.
  - `noEventCarriesPersonalData` — у всех событий ключи параметров ⊂ {day, stage, answer, kind}; значения не содержат имени.
  - `logToGoalSendsPalmsAndStrengthDay` — `[palmLogged(false), palmLogged(false), strengthDay]`.
  - `strengthDayOncePerDay` — лог, лог, отмена, лог → `strengthDay` один.
  - `yesterdayLogTagged` — `palmLogged(yesterday: true)`.
  - `undoSends`, `evolutionSendsStageReached` (`finishEvolution` → `.stageReached(.teen)`), `ceilingAnswerSent`, `onboardingCompletedSent`.
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.**
- [ ] **Step 4: Полный прогон.**
- [ ] **Step 5: Commit** — `feat(app): anonymous analytics events`

---

### Task 6: Отладочное меню

**Files:**
- Create: `Settings/DebugSection.swift`, `Persistence/DebugTools.swift` (всё под `#if DEBUG`)
- Modify: `Settings/SettingsView.swift`, `Persistence/ProgressStore.swift` (`seedStrengthDays` → в `#if DEBUG`), `Persistence/DebugLaunch.swift`, `MusclePetApp.swift` (`now` с отладочным сдвигом; `DayClock` берёт границу из `engine.config.boundaryHour`), `RootView.swift`
- Test: `DebugToolsTests.swift`, `SettingsUITests.swift`

**Interfaces:**
- Produces:
  - `enum DebugTools`:
    - `static var timeOffset: TimeInterval` — в `AppGroup.defaults`
    - `static func wipe(_ store: ProgressStore)`
    - `static func seed(_ store: ProgressStore, strengthDays: Int)` — сначала `wipe`
    - `static func scheduleSampleReminders(name: String) async` — три текста через 5, 10 и 15 секунд
  - флаг запуска `-debugToday yyyymmdd` — сдвиг так, что «сегодня» — эта дата, 12:00.
- **Раздел «Отладка»** внизу настроек:
  - сдвиг времени: «+1 час», «+1 день», «Сбросить», текущий сдвиг;
  - «Записать 6 дней силы», «Записать 29 дней силы»;
  - «Показать знакомство», «Стереть всё»;
  - «Напоминания через 5 секунд».

- [ ] **Step 1: Падающие тесты:**
  - `wipeEmptiesStore`;
  - `timeOffsetMovesToday` — сдвиг на сутки → `store.today` на день позже;
  - `seedThenEvolutionPending` — `seed(6)` и две ладони → `HomeModel.evolution != nil`;
  - `debugTodayFlag` — `-debugToday 20261215` → `today == 2026-12-15`;
  - UI `testDebugSeed` — «Записать 6 дней силы» → табличка «Бобби, дней силы: 6».
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.** Release-сборка не содержит ни раздела, ни `seedStrengthDays`: проверить `xcodebuild -configuration Release build`.
- [ ] **Step 4: Полный прогон.**
- [ ] **Step 5: Commit** — `feat(app): debug menu with time travel, seeding and sample reminders`

---

### Task 7: Иконка, String Catalog, версии

**Files:**
- Create: `Art/tools/app-icon-png.mjs` (или иной способ отрисовки — на усмотрение исполнителя, без альфа-канала), `Art/placeholder/app-icon/app-icon-1024.png`, `Resources/Localizable.xcstrings`
- Modify: `Art/tools/export-xcassets.mjs` (`AppIcon.appiconset` — один размер 1024), `project.yml` (`ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon`, `SWIFT_EMIT_LOC_STRINGS: YES`, Info.plist: `CFBundleShortVersionString = $(MARKETING_VERSION)`, `CFBundleVersion = $(CURRENT_PROJECT_VERSION)`, `ITSAppUsesNonExemptEncryption = NO`), `Settings/SettingsModel.swift` (`PalmWords` — через формы множественного числа каталога)
- Test: `AssetsTests.swift`, `SettingsModelTests.swift`

- [ ] **Step 1: Падающие тесты:**
  - `appIconInBundle` — `CFBundleIcons` → `CFBundlePrimaryIcon` есть;
  - `versionsFromProject` — `0.1.0` и `1`;
  - `noEncryptionDeclared`;
  - `palmPluralsFromCatalog` — в `Localizable.xcstrings` у ключей ладоней есть формы `one`/`few`/`many`/`other`; старый `palmPlurals` по-прежнему проходит.
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.** Все строки интерфейса, уведомлений и подписей VoiceOver — в каталоге; в коде нет `String` с русским текстом мимо `LocalizedStringKey`/`String(localized:)`. Проверка — `grep` по кириллице в `App/` вне каталогов и тестов.
- [ ] **Step 4: Полный прогон;** иконка видна на экране «Домой» симулятора (снимок через `simctl io screenshot`).
- [ ] **Step 5: Commit** — `feat(app): app icon, string catalog, versions in Info.plist`

---

### Task 8: Мелочи ревью — главный экран и настройки

Мелочи из ревью плана 3 про тайминги и настройки ([v1-roadmap.md](v1-roadmap.md), «Заметки для плана 4»).

**Files:**
- Modify: `Home/HomeModel.swift`, `Home/HomeView.swift`, `Settings/SettingsModel.swift`, `SettingsView.swift`, `Onboarding/OnboardingModel.swift`, `OnboardingView.swift`
- Test: `HomeModelTests.swift`, `SettingsModelTests.swift`, `OnboardingModelTests.swift`

**Interfaces:**
- Produces:
  - `HomeModel.presentationDelay: Duration` — 0,8 с, если последним был праздник, иначе 0. Им пользуются и эволюция, и вопрос про потолок.
  - `HomeModel.dayRefreshLoop(sleep: (Duration) async -> Void) async` — цикл обновления в 04:00 вместо разовой задачи.
  - `SettingsModel.goalChanged: Bool` — показать «С завтрашнего дня».
  - `SettingsModel.nameTooLong`, `OnboardingModel.nameTooLong` — подпись «Не больше 20 символов».
- **Что исправляется:**
  - пауза 0,8 с только после праздника, в том числе перед вопросом про потолок;
  - обновление в 04:00 переживает смену часового пояса;
  - `canEditGoal` — по `highestStage`;
  - подсказка «С завтрашнего дня»;
  - кнопки −/+ — `minWidth`/`minHeight` 44 вместо фиксированной рамки;
  - объяснение, почему имя не сохраняется.

- [ ] **Step 1: Падающие тесты:**
  - `noDelayForPendingEvolutionAtOpen`, `delayAfterCelebrate`, `ceilingWaitsForCelebrate`;
  - `refreshLoopSurvivesTimeZoneChange` — фейковый `sleep` двигает часы и меняет пояс; цикл дважды обновляет `today`;
  - `goalLockedUntilAdultShown`, `goalChangeShowsHint`, `longNameExplained`.
- [ ] **Step 2–4:** падают → реализовать → полный прогон. Снимок настроек взрослого бобра при самом крупном шрифте на iPhone SE (`-seedStrengthDays 33`, пройти эволюцию и вопрос).
- [ ] **Step 5: Commit** — `fix(app): review polish for home timing and settings`

---

### Task 9: Мелочи ревью — календарь, доступность, тесты

Мелочи из ревью плана 3 про календарь, доступность и тесты ([v1-roadmap.md](v1-roadmap.md), «Заметки для плана 4»).

**Files:**
- Modify: `Calendar/CalendarMonth.swift`, `CalendarView.swift`, `Pet/PetView.swift`, `Onboarding/OnboardingView.swift`, `App/MusclePetUITests/CalendarUITests.swift`, `SettingsUITests.swift`
- Test: `CalendarMonthTests.swift`, UI-тесты

**Interfaces:**
- Produces:
  - `CalendarMonth.title` → «Декабрь 2026» (без «г.»);
  - `CalendarMonth.dayLabel(_:isToday:locale:)` → «3 декабря, сегодня»;
  - `CalendarMonth.weekdaySymbols(locale:firstWeekday:)` → «пн … вс».

- [ ] **Step 1: Падающие тесты:**
  - `titleWithoutYearSuffix` — ru: ровно «Декабрь 2026»;
  - `todaySpoken`;
  - `weekdaySymbolsDistinct` — 7 разных, для ru первый «пн»;
  - UI `testCalendarLargestTextOnSE` — «31» помещается в ячейку (рамка текста ≤ рамки ячейки);
  - `CalendarUITests` — с `-debugToday 20261215`, проверки больше не пустые.
- [ ] **Step 2–4:** падают → реализовать → полный прогон, отдельно на iPhone SE.
  - **Без теста** (XCUITest не видит фокус VoiceOver и не переключает «Уменьшить движение» на ходу): фокус VoiceOver на заголовке шага знакомства (`AccessibilityFocusState`); «дыхание» перезапускается в следующем цикле после выключения «Уменьшить движение». Обе вещи — с проверкой на телефоне.
  - `SettingsUITests` ждёт `isHittable` перед нажатием на табличку.
- [ ] **Step 5: Commit** — `fix(app): calendar labels, accessibility focus, steadier UI tests`

---

### Task 10: Политика конфиденциальности и документы

**Files:**
- Create: `docs/privacy-policy.md`
- Modify: `docs/testflight.md`, `docs/v1-roadmap.md`, `docs/BACKLOG.md` (если появятся идеи)

- [ ] **Step 1: Политика конфиденциальности** (по-русски, простым языком):
  - что хранится только на телефоне;
  - какие 8 событий уходят в TelemetryDeck и что в них нет;
  - нет рекламы и отслеживания;
  - как удалить данные (удалить приложение);
  - контакт — пометка `[email]`, его заполняет пользователь.
- [ ] **Step 2: `testflight.md`** — дополнить фактами плана: где App ID TelemetryDeck, номер сборки, ответы для метки приватности по событиям.
- [ ] **Step 3: Дорожная карта** — статус плана 4, заметки для плана 4б и плана 6.
- [ ] **Step 4: Commit** — `docs: privacy policy, TestFlight checklist, plan 4 notes`
