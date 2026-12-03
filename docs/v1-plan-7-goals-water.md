# MusclePet v1, план 7: цели и вода

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ядро знает общее понятие «цель». Белок остаётся первой целью, вода становится второй: стаканы на панели, бочонок в хатке, вода в виджете, норма воды в настройках. Вода открывается у подростка.

**Architecture:** В ядре — описание цели (`GoalID`, `GoalSpec`) и общие правила записи и отмены по цели. Белок хранится как раньше (`PalmEntry`, `DayRecord`), чтобы старые данные не переносить. Вода и будущие цели — в новых моделях `GoalEntry` и `GoalDayRecord` схемы `SchemaV2` с лёгкой миграцией из `SchemaV1`. `ProgressStore` даёт по цели одно и то же: дни, запись, отмену. Экран, виджет и настройки работают с водой через эти функции.

**Tech Stack:** как в плане 4: Swift 6, SwiftUI, SwiftData (`VersionedSchema`, `SchemaMigrationPlan`), WidgetKit, Swift Testing, XCUITest, XcodeGen, Node для арта. Тесты — `scripts/test-app.sh` (`SIM_UDID=…` — iPhone SE) и `cd Packages/MusclePetCore && swift test`. После изменения текстов — `scripts/sync-strings.py`, затем `--check`.

**Spec:** [v1-engagement-design.md](v1-engagement-design.md) — §6.1, §6.6, §7.1–7.2, §8, §9.1–9.4, §13 (план 7). [v1-design.md](v1-design.md) — §5.2, §9.4–9.5. [visual-style.md](visual-style.md).

**Начинать после слияния плана 4 в `main`**: план опирается на `SchemaV1`, App Group, виджет и отладочное меню оттуда.

## Global Constraints

- **Всё, что действует с плана 4:** iOS 17+, iPhone, портрет, Swift 6; никаких системных эмодзи и текста в картинках; стадия на экране — только показанная (`highestStage`); Dynamic Type до самого крупного размера на iPhone SE; тексты — в String Catalog; отладочное — только в `DEBUG`.
- **Вода [дизайн §6.1]:** единица — стакан; норма по умолчанию 6, в настройках 4–10; лимит 15 записей в день; открывается у подростка; запись и отмена — за сегодня и вчера; норма дня фиксируется в начале дня; граница дня 04:00.
- **Вода — только задание дня:** не влияет на настроение бобра, дни силы, стадии и серию [дизайн §6.6].
- **Данные v1 не теряются:** база версии 1 открывается как версия 2, ладони, нормы дней и профиль на месте.
- **Анимации бобра не меняются** [дизайн §8]: бочонок и стаканы — элементы сцены и панели.
- **Аналитика:** добавляются ровно два события — `water_logged` (параметр `day`: today/yesterday) и `water_undone`. Количество стаканов не отправляется.

## Review Focus

1. **Перенос базы с телефона владельца** (ладони планов 2–4, дни с нормами, профиль). После обновления всё на месте, вода пустая, повторный запуск ничего не меняет. → задача 2.
2. **Вода открывается по показанной стадии.** 7-й день силы записан, но эволюция ещё не показана → воды нет нигде: ни на панели, ни в виджете, ни в настройках. Сразу после «Ура!» вода появляется. → задачи 4 и 6.
3. **Норма воды меняется посреди дня.** Если сегодня уже есть стакан, сегодняшняя норма остаётся, новая — с завтрашнего дня, и экран это говорит. Если сегодня стаканов ещё не было — новая норма сразу. → задачи 2 и 5.
4. **Смешанная отмена.** Ладонь, стакан, ладонь, потом «Отменить» → снимается последняя ладонь. Ещё раз «Отменить» → снимается стакан. Долгое нажатие на ряд стаканов снимает стакан. → задача 4.
5. **Панель с двумя рядами при самом крупном шрифте на iPhone SE:** бобёр не уходит под панель и табличку с именем, кнопки нажимаются. → задача 4.

## Файлы

```
Packages/MusclePetCore/Sources/MusclePetCore/
  Goals.swift                      — GoalID, GoalSpec, правила записи и отмены по цели, открытие цели
  ProgressConfig.swift             — + water: норма по умолчанию, диапазон, лимит, стадия открытия
App/MusclePet/Persistence/
  Schema.swift                     — + SchemaV2, этап миграции V1 → V2
  Models.swift                     — + GoalEntry, GoalDayRecord (в SchemaV2)
  ProgressStore.swift              — days(for:), log(_:on:), undo(_:on:), норма воды из настроек
  WaterSettings.swift              — норма воды в AppGroup.defaults
App/MusclePet/Home/
  HomeModel.swift                  — вода: состояние, addGlass, отмена последнего действия
  PalmPanel.swift                  — ряд стаканов, «+ стакан»
  HomeView.swift                   — бочонок в сцене
  EvolutionView.swift              — объявление новой цели «Вода»
App/MusclePet/Settings/            — норма воды, отладка: вода
App/Shared/WidgetState.swift, WidgetViews.swift — вода в виджете
Art/tools/…                        — стаканы, бочонок, маска воды; цвета воды в палитре
```

---

### Task 1: Ядро — общее понятие «цель»

**Files:**
- Create: `Packages/MusclePetCore/Sources/MusclePetCore/Goals.swift`
- Modify: `ProgressConfig.swift`, `Snapshot.swift` (старые `canLog`/`canUndo` для белка вызывают новые)
- Test: `Packages/MusclePetCore/Tests/MusclePetCoreTests/GoalsTests.swift`

**Interfaces:**
- Produces:
  - `public enum GoalID: String, Sendable, Codable, CaseIterable { case protein, water }`
  - `public struct GoalSpec: Sendable, Equatable { public let id: GoalID; public let dailyCap: Int; public let unlockStage: Stage }`
  - в `ProgressConfig`: `waterGoalDefault = 6`, `waterGoalRange = 4...10`, `maxGlassesPerDay = 15`, `waterUnlockStage: Stage = .teen`
  - в `ProgressEngine`:
    - `func spec(_ goal: GoalID) -> GoalSpec` — белок: лимит `maxPalmsPerDay`, открыт с `.baby`; вода: `maxGlassesPerDay`, `waterUnlockStage`
    - `func canLog(_ goal: GoalID, on day: DayKey, today: DayKey, days: [DayKey: DayLog]) -> Bool`
    - `func canUndo(_ goal: GoalID, on day: DayKey, today: DayKey, days: [DayKey: DayLog]) -> Bool`
    - `func isUnlocked(_ goal: GoalID, profile: ProfileState) -> Bool` — по `highestStage`
    - `func waterGoal(setting: Int?) -> Int` — `nil` → 6, иначе в пределах 4…10
  - `DayLog` для воды: `palms` — число стаканов, `goal` — норма воды. Новое поле не заводится.

- [ ] **Step 1: Падающие тесты:**
  - `waterCapIs15` — 14 стаканов → можно, 15 → нельзя; белок по-прежнему 10.
  - `onlyTodayAndYesterday` — для воды позавчера и завтра нельзя.
  - `undoNeedsAGlass` — 0 стаканов → `canUndo(.water…) == false`.
  - `waterOpensAtShownTeen` — малыш → закрыта; `highestStage = .teen` → открыта; белок открыт всегда.
  - `waterGoalClamped` — `nil` → 6, 3 → 4, 11 → 10, 8 → 8.
  - старые тесты `canLog(on:…)` без изменений проходят.
- [ ] **Step 2: Убедиться, что падают** (`swift test`, ошибка компиляции).
- [ ] **Step 3: Реализовать.**
- [ ] **Step 4: Все тесты ядра проходят.**
- [ ] **Step 5: Commit** — `feat(core): goals with per-goal log rules, water spec`

---

### Task 2: Данные — `SchemaV2`, вода в хранилище

**Files:**
- Modify: `Persistence/Schema.swift`, `Persistence/Models.swift`, `Persistence/ProgressStore.swift`
- Create: `Persistence/WaterSettings.swift`
- Test: `ProgressStoreTests.swift`, `WaterStoreTests.swift`

**Interfaces:**
- Consumes: задача 1.
- Produces:
  - `SchemaV2: VersionedSchema` (2.0.0): модели V1 плюс `GoalEntry(goal: String, createdAt: Date, dayNumber: Int)` и `GoalDayRecord(goal: String, dayNumber: Int, target: Int)`; в `MigrationPlan` — этап `.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self)`; `makeContainer(at:)` открывает `SchemaV2`.
  - `enum WaterSettings { static func goal(defaults: UserDefaults = AppGroup.defaults) -> Int?; static func setGoal(_ goal: Int, defaults: UserDefaults = AppGroup.defaults) }` — ключ `waterGoal`.
  - в `ProgressStore`:
    - `func days(for goal: GoalID) -> [DayKey: DayLog]` — `.protein` = нынешний `days()`, `.water` = стаканы и норма воды по дням
    - `@discardableResult func log(_ goal: GoalID, on day: DayKey) -> Bool`, `@discardableResult func undo(_ goal: GoalID, on day: DayKey) -> Bool` — для белка вызывают нынешние `logPalm`/`undoPalm`
    - норма воды дня фиксируется при первом касании дня из `engine.waterGoal(setting: WaterSettings.goal(...))`; `ProgressStore` получает `waterDefaults: UserDefaults` в инициализаторе (по умолчанию `AppGroup.defaults`), тесты передают свежие
    - `func isUnlocked(_ goal: GoalID) -> Bool` — `engine.isUnlocked(_:profile:)`; запись воды отказывает, если вода не открыта. Задача 5 добавляет сюда отладочное открытие, поэтому экран и запись спрашивают одно и то же место
  - кеш `days()` из плана 4 работает и для воды (ключ — цель и день).

- [ ] **Step 1: Падающие тесты:**
  - `v1StoreOpensAsV2` (Review Focus 1) — база, созданная схемой V1 (`Schema(versionedSchema: SchemaV1.self)`) с 3 ладонями, нормой дня и профилем «Пончик», открывается через `makeContainer(at:)`: ладони, норма, имя на месте, `days(for: .water)` пусто. Второе открытие той же базы — то же самое.
  - `waterLogAndUndo` — подросток: `log(.water…)` ×3 → 3 из 6; `undo` → 2.
  - `waterLockedForBaby` — малыш: `log(.water…) == false`, ничего не записано.
  - `waterCapIs15` — 16-й стакан не записывается.
  - `waterGoalFixedAtDayStart` (Review Focus 3) — стакан сегодня при норме 6, `setGoal(8)` → сегодня по-прежнему 6, завтра 8.
  - `waterGoalAppliesTodayBeforeFirstGlass` — `setGoal(8)` до первого стакана → сегодня 8.
  - `yesterdayWater` — стакан за вчера: норма вчера фиксируется, позавчера нельзя.
  - `waterDoesNotTouchProtein` — 6 стаканов: `days(for: .protein)` и `snapshot()` (дни силы, настроение) не изменились.
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.**
- [ ] **Step 4: Полный прогон** `scripts/test-app.sh`.
- [ ] **Step 5: На телефоне** (если доступен): `run-device.sh`, дни силы в табличке те же.
- [ ] **Step 6: Commit** — `feat(app): SchemaV2 with goal entries, water in the store`

---

### Task 3: Арт — стаканы и бочонок

**Files:**
- Modify: `Art/tools/icons.mjs` (стакан полный и пустой), `Art/tools/scenes.mjs` или новый `Art/tools/barrel.mjs` (бочонок и маска воды), `Art/tools/build.mjs`, `Art/tools/export-xcassets.mjs` (стаканы и в каталог виджета), `docs/visual-style.md` (цвета воды), `docs/art-placeholder.md`
- Test: `AssetsTests.swift`

**Interfaces:**
- Produces: картинки каталога `icon-glass-full`, `icon-glass-empty` (как ладони: квадрат, читаются от 20 pt), `barrel` (бочонок с прозрачным окном воды), `barrel-water-mask` (форма воды внутри бочонка в тех же координатах).
- Цвета воды добавляются в палитру: вода `#7cc4e8`, блик `#c9ecfa`, обводка — общая `#45291a`.
- Правила рисунка из visual-style: цвет встречается с линией, ничего не висит в воздухе, детали обрезаны по своей форме.

- [ ] **Step 1: Падающий тест** `waterArtInTheCatalog` — `UIImage(named:)` не `nil` для четырёх имён в каталоге приложения. Каталог виджета тесты приложения не видят: его проверяет вывод `export-xcassets.mjs` на шаге 4 (стаканы записаны в оба каталога).
- [ ] **Step 2: Убедиться, что падает.**
- [ ] **Step 3: Нарисовать,** `node Art/tools/build.mjs && node Art/tools/export-xcassets.mjs`. Обновить `Art/placeholder/index.html` (страница просмотра).
- [ ] **Step 4: Посмотреть** на стыки, обрезку и уровни воды 0, ½, полный (собрать уровни в `index.html`). Тест проходит.
- [ ] **Step 5: Commit** — `art: water glasses and the barrel`

---

### Task 4: Главный экран — вода

**Files:**
- Modify: `Home/HomeModel.swift`, `Home/PalmPanel.swift`, `Home/HomeView.swift`, `Analytics/AnalyticsEvent.swift`, `docs/privacy-policy.md`
- Test: `HomeModelTests.swift`, `AnalyticsTests.swift`, `HomeUITests.swift`

**Interfaces:**
- Consumes: задачи 1–3.
- Produces в `HomeModel`:
  - `private(set) var waterUnlocked: Bool`, `selectedGlasses: Int`, `selectedWaterGoal: Int`, `canLogWater: Bool`, `canUndoWater: Bool`
  - `func addGlass()` — запись за выбранный день («Сегодня / Вчера» общий для обеих целей)
  - `func undo()` — снимает последнее записанное в этом экране действие (ладонь или стакан); `func undoGlass()` — для долгого нажатия на ряд стаканов
  - `private(set) var glassCount: Int` — растёт при удачной записи стакана (хаптик, как `logCount`)
- `AnalyticsEvent`: `.waterLogged(yesterday: Bool)` → `water_logged` + `day`; `.waterUndone` → `water_undone`.
- **Панель:** под рядом ладоней — ряд стаканов, «3 из 6 стаканов», кнопка «+ стакан» (второстепенная: белая с обводкой цвета воды). Только при `waterUnlocked`. VoiceOver: «Записать стакан воды, 3 из 6»; действие «Отменить последний стакан».
- **Бочонок** в сцене хатки на полу слева от бобра (координаты подбираются по снимку, в системе 390×844 хатки). Вода внутри — заливка цвета воды по `barrel-water-mask`, высота = стаканы / норма (не больше полной), плавная анимация. Только при `waterUnlocked`. Скрыт от VoiceOver.
- `.celebrate` и эволюция вызываются только ладонями.

- [ ] **Step 1: Падающие тесты:**
  - `waterHiddenUntilTeenShown` (Review Focus 2) — 7-й день силы записан, эволюция не показана → `waterUnlocked == false`; после `finishEvolution()` → `true`.
  - `addGlassCountsAndStops` — подросток: `addGlass()` ×15 → 15, 16-й не записывается, `glassCount == 15`.
  - `mixedUndo` (Review Focus 4) — ладонь, стакан, ладонь, `undo()` → ладоней 1, стаканов 1; `undo()` → стаканов 0; `undoGlass()` при 0 ничего не делает.
  - `waterNeverCelebrates` — подросток, 6 стаканов → `trigger` не `.celebrate`, `mood` не изменилось.
  - `waterEventsSent` — `addGlass()` → `.waterLogged(yesterday: false)`, за вчера → `true`, `undo` стакана → `.waterUndone`; параметры — только `day`.
  - UI `testWaterRowForTeen` — `-seedStrengthDays 6`, две ладони, «Ура!» → кнопка `addGlass` есть, нажатие → «1 из 6 стаканов»; снимок.
  - UI `testLargeTextWithWater` (Review Focus 5) — как `testLargeTextKeepsBeaverClear`, но с водой: `-seedStrengthDays 7`, пройти эволюцию «Ура!», затем проверить, что бобёр выше панели и ниже таблички. Запускать и на iPhone SE.
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.** Политика конфиденциальности: два новых события в списке.
- [ ] **Step 4: Полный прогон,** UI-тест крупного шрифта ещё и на iPhone SE (`SIM_UDID`). Посмотреть снимки: бочонок стоит на полу, вода внутри не вылезает за контур.
- [ ] **Step 5: Commit** — `feat(app): water on the home screen, the barrel in the lodge`

---

### Task 5: Эволюция, настройки, отладка

**Files:**
- Modify: `Home/HomeModel.swift` (`EvolutionMoment`), `Home/EvolutionView.swift`, `Settings/SettingsModel.swift`, `Settings/SettingsView.swift`, `Settings/DebugSection.swift`, `Persistence/DebugTools.swift`, `Persistence/DebugLaunch.swift`
- Test: `HomeModelTests.swift`, `SettingsModelTests.swift`, `DebugToolsTests.swift`, `EvolutionUITests.swift`

**Interfaces:**
- Produces:
  - `EvolutionMoment.newGoals: [GoalID]` — цели, которые открывает новая стадия (`[.water]` при переходе в подростка, в том числе при скачке малыш → взрослый).
  - Экран эволюции: после «Со следующего дня норма — N ладони» — строка с иконкой стакана «Новая цель — вода: 6 стаканов в день» (норма — из `engine.waterGoal(setting:)`).
  - `SettingsModel`: `waterUnlocked: Bool`, `waterGoal: Int` (4…10, шаг ±1, сохраняется в `WaterSettings`), `waterGoalChanged: Bool` → подпись «С завтрашнего дня», если сегодня уже есть стакан.
  - Отладка: `DebugTools.unlockWater: Bool` (в `AppGroup.defaults`, только `DEBUG`) — `ProgressStore.isUnlocked(.water)` возвращает `true` при любой стадии; кнопки «Открыть воду» и «Записать воду до нормы»; флаг запуска `-debugUnlockWater`.
  - `HomeModel.waterUnlocked` и `SettingsModel.waterUnlocked` берутся из `ProgressStore.isUnlocked(.water)`.

- [ ] **Step 1: Падающие тесты:**
  - `teenEvolutionAnnouncesWater` — `EvolutionMoment(from: .baby, to: .teen…).newGoals == [.water]`; `.teen → .adult` → `[]`; `.baby → .adult` → `[.water]`.
  - `waterGoalSettings` — подросток: 6 → `+1` → 7, сохранено; 10 → `+1` → 10; малыш → `waterUnlocked == false`.
  - `waterGoalHintWhenTodayStarted` (Review Focus 3) — стакан сегодня, `+1` → `waterGoalChanged == true`; без стаканов → `false`.
  - `debugUnlockWater` — флаг включён → у малыша `HomeModel.waterUnlocked == true`.
  - UI в `EvolutionUITests` — при переходе в подростка видна строка «Новая цель — вода: 6 стаканов в день».
- [ ] **Step 2–4:** падают → реализовать → полный прогон, `sync-strings.py` и `--check`.
- [ ] **Step 5: Commit** — `feat(app): water in evolution, settings and the debug menu`

---

### Task 6: Виджет — вода

**Files:**
- Modify: `App/Shared/WidgetState.swift`, `App/Shared/WidgetViews.swift`, `Persistence/WidgetBridge.swift`, `docs/v1-roadmap.md`
- Test: `WidgetStateTests.swift`

**Interfaces:**
- Consumes: задачи 2 и 3.
- Produces: `WidgetDay.glasses: Int?`, `WidgetDay.waterGoal: Int?` — `nil`, пока вода закрыта; файл без этих полей (из плана 4) читается, поля `nil`. `WidgetState.make(…)` получает `water: [DayKey: DayLog]?` и стадию открытия; будущие дни — 0 стаканов и норма из настроек. Средний виджет: под ладонями — ряд стаканов на той же белой плашке; маленький — без изменений. Подпись VoiceOver добавляет «3 из 6 стаканов».

- [ ] **Step 1: Падающие тесты:**
  - `widgetWaterForTeen` — подросток с 3 стаканами → сегодня `glasses == 3`, `waterGoal == 6`; завтра `glasses == 0`.
  - `widgetNoWaterForBaby` (Review Focus 2) — 7-й день силы без показанной эволюции → `glasses == nil` во всех днях.
  - `oldWidgetFileStillReads` — JSON без полей воды читается, `glasses == nil`.
  - `WidgetViewsRenderTests` — средний с водой (3 из 6) и без; вложения PNG.
- [ ] **Step 2–4:** падают → реализовать → полный прогон; посмотреть PNG.
- [ ] **Step 5: Дорожная карта:** план 7 — статус и заметки для плана 8.
- [ ] **Step 6: На телефоне:** `run-device.sh`, вода на панели и в виджете (после шага пользователя в Xcode для виджета, если он ещё не сделан).
- [ ] **Step 7: Commit** — `feat(widget): water row in the medium widget`
