# MusclePet v1, план 2: каркас приложения

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Приложение для iOS, которое запускается в симуляторе. Главный экран: хатка, временный бобёр в нужной стадии и настроении, ладони за день, кнопка «+ ладонь», отмена и переключатель «Сегодня / Вчера». Данные сохраняются между запусками.

**Architecture:** Проект Xcode генерируется XcodeGen из `project.yml`. Логика прогресса берётся из пакета `MusclePetCore` (план 1). Хранение — SwiftData: записи ладоней, нормы дней, профиль. `ProgressStore` переводит хранилище в словарь дней для ядра. `HomeModel` (`@Observable`) соединяет хранилище, ядро и экран. Бобёр рисуется через `PetView` с тем же входом, что у будущего Rive (§9.4).

**Tech Stack:** Xcode 26.3, Swift 6 (language mode 6), SwiftUI, SwiftData, Swift Testing, XcodeGen 2.49, iOS 17+.

**Spec:** [v1-design.md](v1-design.md) (§5, §6.2, §9), [v1-roadmap.md](v1-roadmap.md) («Заметки для плана 2»), [art-placeholder.md](art-placeholder.md), [visual-style.md](visual-style.md).

## Global Constraints

- **Платформа:** iOS 17.0+, только iPhone (`TARGETED_DEVICE_FAMILY = 1`), только портрет. Swift 6, строгая проверка concurrency.
- **Идентификаторы:** Bundle ID `app.musclepet.MusclePet` **[моё, временно]**. Настоящий ID и App Group регистрируются в плане 4 вместе с аккаунтом Apple Developer.
- **Хранилище:** пока в стандартном контейнере приложения. Перенос в App Group — в плане 4, вместе с виджетом и подписью. До TestFlight данных у пользователей нет, переносить нечего.
- **Язык:** основной язык разработки — русский (`developmentLanguage: ru`). Все тексты интерфейса — через `Text`/`String(localized:)`, они собираются в String Catalog. Никакого текста внутри картинок.
- **Графика:** только картинки из `Art/placeholder`, без системных эмодзи. SF Symbols — только в системных элементах (дизайн §8). В этом плане их нет.
- **День:** берётся из `DayClock` (граница 04:00). У записи ладони навсегда хранится свой день — число `yyyymmdd`.
- **Бобёр на экране:** стадия — `profile.highestStage`, а не `snapshot.stage`. Эволюция проигрывается по `pendingEvents`, затем вызывается `markShown`.
- **Ограничения записи:** не больше 10 ладоней в день; добавлять и отменять можно только сегодня и вчера (через `ProgressEngine.canLog/canUndo`).
- **Генерированный проект** `MusclePet.xcodeproj` не коммитится: источник правды — `project.yml`.

## Review Focus

1. **Перелёт в другой часовой пояс.** Уже записанные ладони не переезжают в другой день и не дублируются. → задача 4.
2. **Нажатие ровно в 04:00** (смена дня между «до» и «после»). Реакции бобра не считаются по двум разным дням. → задача 1.
3. **Отмена сразу после эволюции.** Стадия не падает, счётчик дней силы уменьшается, лишних событий нет. → задача 1.
4. **Быстрые нажатия «+ ладонь»** (10 подряд). Ровно 10 записей, 11-я не проходит, кнопка выключается. → задачи 4 и 5.
5. **Переключение на «Вчера» в первый день** (вчера профиля ещё не было). Запись за вчера работает, норма вчера — норма малыша, пропуском этот день не считается. → задача 4.

## Файлы

```
project.yml                                  — описание проекта для XcodeGen
scripts/sim-destination.sh                   — печатает -destination первого доступного iPhone-симулятора
Art/tools/export-xcassets.mjs                — копирует Art/placeholder в каталог ресурсов
Packages/MusclePetCore/…                     — дополнения ядра (задача 1)
App/MusclePet/
  MusclePetApp.swift                         — точка входа, ModelContainer
  Persistence/Models.swift                   — @Model PalmEntry, DayRecord, PetProfileRecord
  Persistence/ProgressStore.swift            — хранилище ↔ ядро
  Home/HomeModel.swift                       — состояние и действия главного экрана
  Home/HomeView.swift                        — экран: хатка, HUD, бобёр, панель
  Home/PalmPanel.swift                       — ладони, «+ ладонь», отмена, «Сегодня/Вчера»
  Pet/PetView.swift                          — бобёр: стадия, настроение, разовые анимации
  Resources/Assets.xcassets                  — генерируется скриптом из Art/placeholder
App/MusclePetTests/
  AssetsTests.swift, ProgressStoreTests.swift, HomeModelTests.swift
```

---

### Task 1: Дополнения ядра для приложения

**Files:**
- Modify: `Packages/MusclePetCore/Sources/MusclePetCore/DayKey.swift`, `.../Snapshot.swift`
- Test: `Packages/MusclePetCore/Tests/MusclePetCoreTests/DayClockTests.swift`, `.../SnapshotTests.swift`

**Interfaces:**
- Consumes: всё из плана 1.
- Produces:
  - `extension DayKey { public var number: Int; public init?(number: Int) }`. Число в формате `yyyymmdd`, например 20261203. `init?` возвращает `nil` для несуществующих дат: месяц не 1–12, день не существует в этом месяце.
  - `public func reactionsForLog(on day: DayKey, before: ProgressSnapshot, after: ProgressSnapshot) -> [PetReaction]`:
    - если `before.today != after.today` → `[]`;
    - если `day == after.today` → то же, что `reactions(before:after:)`;
    - если день вчерашний → `[.eat]` плюс `.welcomeBack`, когда `before.mood` sleepy или sad, а `after.mood` — normal или happy.

- [ ] **Step 1: Написать падающие тесты**

```swift
// DayClockTests
@Test func dayNumberRoundTrip() {
    #expect(d(2026, 12, 3).number == 20261203)
    #expect(DayKey(number: 20261203) == d(2026, 12, 3))
    #expect(DayKey(number: 20260230) == nil)
    #expect(DayKey(number: 20261301) == nil)
}

// SnapshotTests
@Test func yesterdayLogReactions() {
    let e = ProgressEngine()
    func snap(_ today: DayKey, _ mood: Mood) -> ProgressSnapshot {
        ProgressSnapshot(today: today, todayPalms: 0, todayGoal: 2, strengthDays: 0, stage: .baby, mood: mood, pendingEvents: [])
    }
    let y = today.adding(days: -1)
    #expect(e.reactionsForLog(on: y, before: snap(today, .sleepy), after: snap(today, .normal)) == [.eat, .welcomeBack])
    #expect(e.reactionsForLog(on: y, before: snap(today, .normal), after: snap(today, .normal)) == [.eat])
}

@Test func dayChangedBetweenSnapshotsGivesNoReactions() {      // Review Focus 2
    let e = ProgressEngine()
    let before = ProgressSnapshot(today: today.adding(days: -1), todayPalms: 1, todayGoal: 2, strengthDays: 0, stage: .baby, mood: .normal, pendingEvents: [])
    let after = ProgressSnapshot(today: today, todayPalms: 1, todayGoal: 2, strengthDays: 0, stage: .baby, mood: .normal, pendingEvents: [])
    #expect(e.reactionsForLog(on: today, before: before, after: after) == [])
}

@Test func undoRightAfterEvolution() {                        // Review Focus 3
    let e = ProgressEngine()
    var days: [DayKey: DayLog] = [:]
    for i in 1...6 { days[d(2026, 11, i)] = DayLog(palms: 2, goal: 2) }
    days[today] = DayLog(palms: 2, goal: 2)
    var p = ProfileState(createdDay: d(2026, 11, 1))
    p = e.markShown(.evolved(to: .teen), profile: p)
    days[today] = DayLog(palms: 1, goal: 2)                     // undo the palm that made the 7th strength day
    let s = e.snapshot(today: today, days: days, profile: p)
    #expect(s.stage == .teen && s.strengthDays == 6 && s.pendingEvents == [])
}
```

- [ ] **Step 2: Убедиться, что тесты падают**

Run: `swift test --package-path Packages/MusclePetCore`
Expected: ошибка компиляции «value of type 'DayKey' has no member 'number'».

- [ ] **Step 3: Реализовать `number`, `init?(number:)` и `reactionsForLog`**

`init?(number:)` проверяет дату через UTC-календарь `DayKey`: собирает дату и сравнивает компоненты обратно.

- [ ] **Step 4: Убедиться, что тесты проходят**

Run: `swift test --package-path Packages/MusclePetCore`
Expected: все тесты passed (38 + 4).

- [ ] **Step 5: Commit** — `feat(core): day numbers for storage, reactions for back-filled days`

---

### Task 2: Проект Xcode, который собирается и проходит тест

**Files:**
- Create: `project.yml`, `scripts/sim-destination.sh`, `App/MusclePet/MusclePetApp.swift`, `App/MusclePetTests/SmokeTests.swift`
- Modify: `.gitignore` (добавить `*.xcodeproj/`)

**Interfaces:**
- Produces: схема `MusclePet` с тестами `MusclePetTests`. Команды, которые используют все следующие задачи:
  - `xcodegen generate`
  - `xcodebuild test -project MusclePet.xcodeproj -scheme MusclePet -destination "$(scripts/sim-destination.sh)" -quiet`

- [ ] **Step 1: Создать `project.yml`**

```yaml
name: MusclePet
options:
  bundleIdPrefix: app.musclepet
  deploymentTarget: { iOS: "17.0" }
  developmentLanguage: ru
settings:
  base:
    SWIFT_VERSION: "6.0"
    MARKETING_VERSION: "0.1.0"
    CURRENT_PROJECT_VERSION: "1"
packages:
  MusclePetCore: { path: Packages/MusclePetCore }
targets:
  MusclePet:
    type: application
    platform: iOS
    sources: [App/MusclePet]
    dependencies: [{ package: MusclePetCore }]
    info:
      path: App/MusclePet/Info.plist
      properties:
        CFBundleDisplayName: MusclePet
        UILaunchScreen: {}
        UISupportedInterfaceOrientations: [UIInterfaceOrientationPortrait]
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: app.musclepet.MusclePet
        TARGETED_DEVICE_FAMILY: "1"
  MusclePetTests:
    type: bundle.unit-test
    platform: iOS
    sources: [App/MusclePetTests]
    dependencies: [{ target: MusclePet }]
schemes:
  MusclePet:
    build: { targets: { MusclePet: all, MusclePetTests: [test] } }
    test: { targets: [MusclePetTests] }
```

- [ ] **Step 2: Создать `scripts/sim-destination.sh`**

Печатает `platform=iOS Simulator,id=<UDID>` первого доступного iPhone из `xcrun simctl list devices available -j`. Если iPhone нет — выходит с кодом 1 и сообщением «Нет iPhone-симулятора: скачайте платформу iOS в Xcode».

- [ ] **Step 3: Написать тест-«дымовушку»** `SmokeTests.swift`: `@Test func coreIsLinked() { #expect(ProgressEngine().config.babyGoal == 2) }`. Минимальный `MusclePetApp` с пустым `ContentUnavailableView` пока не создавать: тест должен упасть на сборке.

- [ ] **Step 4: Убедиться, что падает**

Run: `xcodegen generate && xcodebuild test -project MusclePet.xcodeproj -scheme MusclePet -destination "$(scripts/sim-destination.sh)" -quiet`
Expected: сборка падает — у цели приложения нет точки входа `@main`.

- [ ] **Step 5: Создать `MusclePetApp.swift`** — `@main struct MusclePetApp: App` с `WindowGroup { Color.clear }`.

- [ ] **Step 6: Убедиться, что проходит**

Run: та же команда. Expected: `** TEST SUCCEEDED **`, 1 тест.

- [ ] **Step 7: Commit** — `feat(app): Xcode project from project.yml, smoke test on simulator`

---

### Task 3: Временный арт в каталоге ресурсов

**Files:**
- Create: `Art/tools/export-xcassets.mjs`, `App/MusclePetTests/AssetsTests.swift`
- Generated (коммитится): `App/MusclePet/Resources/Assets.xcassets/…`

**Interfaces:**
- Produces: имена картинок в каталоге, которыми пользуются задачи 5–6:
  - `beaver-{baby,teen,adult}-{normal,happy,sleepy,sad}` — 12 штук;
  - `icon-{palm-full,palm-empty,strength-day,calendar,undo,reminder,check}`;
  - `lodge`, `palm-guide`.
  Каждый imageset — один SVG с `"preserves-vector-representation": true`.
- `enum ArtName { static func beaver(_ stage: Stage, _ mood: Mood) -> String }` в `App/MusclePet/Pet/PetView.swift` — имя вида `beaver-teen-sleepy`.

- [ ] **Step 1: Написать падающий тест** `AssetsTests`: для всех 3 × 4 сочетаний `UIImage(named: ArtName.beaver(stage, mood))` не `nil`, плюс `lodge`, `palm-guide` и 7 иконок.

- [ ] **Step 2: Убедиться, что падает** (команда тестов из задачи 2). Expected: ошибка компиляции «cannot find 'ArtName'».

- [ ] **Step 3: Написать `export-xcassets.mjs` и `ArtName`.** Скрипт пересоздаёт `Assets.xcassets` целиком (корневой `Contents.json`, папка imageset на каждую картинку) из `Art/placeholder`. Запуск: `node Art/tools/export-xcassets.mjs`.

- [ ] **Step 4: Убедиться, что проходит.** Expected: `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit** — `feat(app): placeholder art in the asset catalog`

---

### Task 4: Хранение — SwiftData и `ProgressStore`

**Files:**
- Create: `App/MusclePet/Persistence/Models.swift`, `.../ProgressStore.swift`, `App/MusclePetTests/ProgressStoreTests.swift`

**Interfaces:**
- Consumes: `DayKey.number`, `ProgressEngine`, `DayClock`, `ProfileState`, `DayLog`, `PetEvent`.
- Produces:
  - `@Model final class PalmEntry { var createdAt: Date; var dayNumber: Int }`
  - `@Model final class DayRecord { @Attribute(.unique) var dayNumber: Int; var goal: Int }`
  - `@Model final class PetProfileRecord { var name: String; var createdDayNumber: Int; var highestStage: Int; var shownEvents: [String]; var goalOverride: Int? }`. Неизвестные строки в `shownEvents` при чтении пропускаются.
  - `@MainActor final class ProgressStore`:
    - `init(context: ModelContext, engine: ProgressEngine = ProgressEngine(), clock: DayClock, now: @escaping () -> Date = Date.init)`
    - `var today: DayKey { get }` — `clock.dayKey(for: now())`
    - `func days() -> [DayKey: DayLog]`
    - `func profile() -> ProfileState` — при первом вызове создаёт профиль: имя «Бобби», день создания — сегодня
    - `func setName(_ name: String)`
    - `func ensureDayRecord(for day: DayKey)` — фиксирует норму дня через `engine.goalForDay(day, today:…)`, если записи ещё нет
    - `@discardableResult func logPalm(on day: DayKey) -> Bool` — проверяет `canLog`, вызывает `ensureDayRecord`, вставляет `PalmEntry(createdAt: now(), dayNumber: day.number)`
    - `@discardableResult func undoPalm(on day: DayKey) -> Bool` — проверяет `canUndo`, удаляет самую позднюю запись этого дня
    - `func markShown(_ event: PetEvent)`
    - `func snapshot() -> ProgressSnapshot`
    - `static func inMemory(clock: DayClock, now: @escaping () -> Date) -> ProgressStore` — для тестов и превью

- [ ] **Step 1: Написать падающие тесты** (все на `ProgressStore.inMemory`, календарь Berlin, «сейчас» управляется из теста):
  - `logAndUndoToday`: 2 записи → `days()[today] == DayLog(palms: 2, goal: 2)`; отмена → 1.
  - `goalIsFixedAtDayStart`: записали ладонь утром (создалась запись дня с нормой 2), затем 7-й день силы делает бобра подростком → у сегодняшнего дня норма остаётся 2, у завтрашнего после `ensureDayRecord` — 3.
  - `tenPalmsCap` (Review Focus 4): 11 вызовов `logPalm(on: today)` → ровно 10 записей, последний вызов вернул `false`.
  - `onlyTodayAndYesterday`: запись на позавчера возвращает `false`, на вчера — `true`.
  - `firstDayYesterday` (Review Focus 5): профиль создан сегодня, запись за вчера проходит, норма вчера 2, `snapshot().mood == .normal`.
  - `timeZoneTravelKeepsDays` (Review Focus 1): записали в 23:00 по Берлину, затем стор с календарём Tokyo (там уже следующий день): `days()` содержит запись на исходный день, ничего не продублировано.
  - `unknownShownEventIsIgnored`: в `PetProfileRecord.shownEvents` строка `"futureEvent"` → `profile()` читается, `shownEvents` пустой.

- [ ] **Step 2: Убедиться, что падают.** Expected: ошибка компиляции «cannot find 'ProgressStore'».

- [ ] **Step 3: Реализовать модели и `ProgressStore`**

- [ ] **Step 4: Убедиться, что проходят.** Expected: `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit** — `feat(app): SwiftData storage and ProgressStore bridge to the core`

---

### Task 5: `HomeModel` — состояние и действия главного экрана

**Files:**
- Create: `App/MusclePet/Home/HomeModel.swift`, `App/MusclePet/Pet/PetView.swift` (только типы `PetTrigger` и `PetAnimation` — вид в задаче 6), `App/MusclePetTests/HomeModelTests.swift`

**Interfaces:**
- Consumes: `ProgressStore`, `ProgressEngine.reactionsForLog`, `PetEvent`.
- Produces:
  - `enum PetAnimation: Equatable { case eat, welcomeBack, celebrate, evolve(to: Stage) }`
  - `struct PetTrigger: Equatable { let id: UUID; let animation: PetAnimation }`
  - `enum DayChoice { case today, yesterday }`
  - `@MainActor @Observable final class HomeModel`:
    - `init(store: ProgressStore)`
    - читаемые свойства: `name`, `strengthDays`, `displayStage: Stage` (= `profile.highestStage`), `mood`, `dayChoice`, `selectedPalms`, `selectedGoal`, `canLog`, `canUndo`, `undoVisible: Bool`, `trigger: PetTrigger?`
    - `func onAppear()` — `ensureDayRecord(today)`, обновить состояние, проиграть отложенные эволюции
    - `func addPalm()`, `func undo()`, `func select(_ choice: DayChoice)`
    - `func hideUndo()` — вызывается вьюхой через 5 секунд после записи

- [ ] **Step 1: Написать падающие тесты:**
  - `addPalmTodayTriggersEat`: после `addPalm()` → `selectedPalms == 1`, `trigger?.animation == .eat`, `undoVisible`.
  - `reachingGoalTriggersCelebrate`: вторая ладонь при норме 2 → `.celebrate`. Это последний триггер: модель проигрывает только самую «важную» реакцию, порядок важности `evolve > celebrate > welcomeBack > eat` **[моё]**.
  - `seventhStrengthDayEvolves`: 6 дней силы в истории, две ладони сегодня → `trigger?.animation == .evolve(to: .teen)`, затем `displayStage == .teen` (вызван `markShown`).
  - `pendingEvolutionPlaysOnAppear`: в сторе уже 7 дней силы (дописали вчера), а профиль ещё малыш → `onAppear()` выдаёт `trigger?.animation == .evolve(to: .teen)`, и `displayStage == .teen` после этого. До `onAppear()` `displayStage == .baby`, хотя `snapshot().stage == .teen`.
  - `yesterdayLogging`: `select(.yesterday)`, `addPalm()` → ладонь записана во вчера, `trigger?.animation == .eat`.
  - `capDisablesButton` (Review Focus 4): после 10 `addPalm()` → `canLog == false`.

- [ ] **Step 2: Убедиться, что падают.** Expected: «cannot find 'HomeModel'».

- [ ] **Step 3: Реализовать `HomeModel`**

- [ ] **Step 4: Убедиться, что проходят.**

- [ ] **Step 5: Commit** — `feat(app): HomeModel ties storage, core rules and beaver reactions`

---

### Task 6: Главный экран и временный бобёр

**Files:**
- Modify: `App/MusclePet/Pet/PetView.swift`, `App/MusclePet/MusclePetApp.swift`
- Create: `App/MusclePet/Home/HomeView.swift`, `App/MusclePet/Home/PalmPanel.swift`

**Interfaces:**
- Consumes: `HomeModel`, `ArtName`, `PetTrigger`.
- Produces: `struct PetView: View { init(stage: Stage, mood: Mood, trigger: PetTrigger?) }` — тот же вход, что получит Rive-версия в плане 6.

Требования к экрану (дизайн §6.2, превью в `Art/placeholder/index.html`):
- **Фон:** `lodge` на весь экран, `aspectFill`. Бобёр шириной 260 pt в координатах фона 390×844 стоит ногами в точке (195, 600) — пересчитать с тем же масштабом, что у фона.
- **HUD сверху:** слева иконка календаря (в этом плане неактивна), справа «Бобби · N» и иконка `icon-strength-day`, белые плашки.
- **Панель снизу:** переключатель «Сегодня / Вчера»; ряд иконок ладоней (`icon-palm-full` и `icon-palm-empty`) по норме выбранного дня, плюс записанные сверх нормы; текст «N из M ладоней»; кнопка «+ ладонь» (акцент `#ff8a65`, выключена при `!canLog`); кнопка «Отменить» с `icon-undo` видна 5 секунд после записи. Долгое нажатие на ряд ладоней тоже отменяет.
- **Хаптик** при записи. **VoiceOver:** кнопка «Записать ладонь белка, N из M». **Dynamic Type:** тексты — системными стилями шрифта, панель растёт вместе с ними и не перекрывает бобра на крупном шрифте.
- **Эволюция в `PetView`:** вид сам помнит последнюю показанную стадию. Когда приходит `evolve(to:)`, он проигрывает анимацию от старой стадии к новой, а не показывает новую мгновенно.
- **Анимации `PetView`:** дыхание всегда. `eat` — короткое сжатие и подпрыгивание. `celebrate` — прыжок. `welcomeBack` — покачивание. `evolve` — увеличение со сменой картинки. При «Уменьшить движение» — только смена картинки.

- [ ] **Step 1: Реализовать `PetView`, `PalmPanel`, `HomeView`; в `MusclePetApp` создать `ModelContainer` и показать `HomeView`.**

- [ ] **Step 2: Собрать и прогнать все тесты.** Run: команда тестов из задачи 2. Expected: `** TEST SUCCEEDED **`.

- [ ] **Step 3: Запустить в симуляторе и проверить глазами** (снимки экрана):
  - бобёр стоит на коврике;
  - HUD и панель не перекрывают бобра;
  - «+ ладонь» дважды → бобёр радуется, «2 из 2 ладоней»;
  - «Отменить» → «1 из 2»;
  - «Вчера» → своя ладонь и норма;
  - перезапуск приложения → данные на месте.

- [ ] **Step 4: Осмотр на увеличении** (правило из [visual-style.md](visual-style.md)): стыки плашек, выравнивание ряда ладоней, отступы под системными зонами (вырез сверху, полоса жестов снизу). Найденное — исправить и снять снимок заново.

- [ ] **Step 5: Commit** — `feat(app): home screen with lodge, placeholder beaver and palm logging`

## Что этот план сознательно не делает

- Знакомство, полноэкранная эволюция, вопрос про потолок, календарь, настройки — план 3. Здесь эволюция — только анимация бобра.
- Виджет, напоминания, аналитика, App Group, иконка приложения (нужен PNG), отладочное меню — план 4.
