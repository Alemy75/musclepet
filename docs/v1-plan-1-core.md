# MusclePet v1, план 1: ядро логики прогресса

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Swift-пакет `MusclePetCore` с чистой логикой дней, норм, стадий, настроения и событий бобра, полностью покрытый тестами. Собирается и тестируется командой `swift test`, без Xcode.

**Architecture:** Один Swift-пакет без зависимостей, кроме Foundation. Всё построено на значениях (struct, enum) и чистых функциях. На вход: словарь «день → ладони и норма», профиль и «сегодня». На выход: снимок состояния. Хранилище, интерфейс и текущее время живут в приложении (план 2) и передают данные сюда.

**Tech Stack:** Swift 6 (language mode 6), SwiftPM, Swift Testing. Платформы пакета: iOS 17 и macOS 14 (macOS — чтобы `swift test` шёл на Mac).

**Spec:** [docs/v1-design.md](v1-design.md) (§5 механика, §9.2–9.3), [docs/product-concept.md](product-concept.md). Карта этапов — [docs/v1-roadmap.md](v1-roadmap.md).

## Global Constraints

- Граница дня — 04:00 по местному времени (`boundaryHour = 4`). Перевод из `Date` в день — по компонентам календаря, не сдвигом на 4 часа (иначе ломается при переходе на летнее время).
- Нормы: малыш 2, подросток 3, взрослый 4. Ручная норма — от 2 до 6, только у взрослого.
- Пороги дней силы: подросток 7, взрослый 30. Задаются в конфигурации.
- Вопрос про потолок — после 3 дней силы на норме 4.
- Не больше 10 ладоней в день. Редактируются только сегодня и вчера.
- Стадия никогда не понижается (`highestStage`).
- Пропуск — день без единой ладони. День создания профиля пропуском не считается.
- Сырые значения — контракт с Rive (§9.4): `Stage` baby 0, teen 1, adult 2; `Mood` normal 0, happy 1, sleepy 2, sad 3.
- Никаких зависимостей кроме Foundation, никакого UIKit или SwiftUI в пакете. Все публичные типы `Sendable`.
- Пакет лежит в `Packages/MusclePetCore/` в корне репозитория `/Users/max/Documents/git-personal/musclepet`.

## Review Focus

Случаи, которые дизайн подразумевает, но которые легко упустить. Тест для каждого добавлен в задачу, которая отвечает за этот код.

1. **Вчерашний день дописан задним числом**, а вчера приложение не открывали (записи о дне нет). Норма вчера должна браться из истории до вчерашнего дня, а не из сегодняшней стадии. → задача 3.
2. **Часы устройства переведены назад**, и в данных есть дни «из будущего». Движок не падает, такие дни считаются в днях силы, пропуски не уходят в минус. → задачи 3 и 4.
3. **Приложение не открывали полгода.** Бобёр грустный, без падения и без перебора всей истории. → задача 4.
4. **Испорченная ручная норма в данных** (0 или 9). Зажимается в диапазон 2–6. → задача 2.
5. **Отладочная конфигурация, где порог взрослого меньше порога подростка.** Взрослый не наступает раньше подростка, стадии не скачут. → задача 2.

## Файлы

```
Packages/MusclePetCore/
  Package.swift
  Sources/MusclePetCore/
    DayKey.swift          — календарный день (год, месяц, число) и арифметика дней
    DayClock.swift        — Date → DayKey с границей 04:00
    ProgressConfig.swift  — все числа механики
    Model.swift           — Stage, Mood, DayLog, ShownEvent, ProfileState
    GoalRules.swift       — стадия по дням силы, норма дня, дни силы
    MoodRules.swift       — настроение
    PetEvents.swift       — PetEvent, CeilingAnswer, отложенные события, изменения профиля
    Snapshot.swift        — ProgressSnapshot, сборка снимка, правила записи, реакции
  Tests/MusclePetCoreTests/
    TestSupport.swift     — общие хелперы тестов
    DayClockTests.swift
    GoalRulesTests.swift
    MoodRulesTests.swift
    PetEventsTests.swift
    SnapshotTests.swift
.gitignore
```

`ProgressEngine` — одна структура. Каждая группа правил — расширение `extension ProgressEngine` в своём файле.

---

### Task 1: Репозиторий, пакет и календарные дни

**Files:**
- Create: `.gitignore`
- Create: `Packages/MusclePetCore/Package.swift`
- Create: `Packages/MusclePetCore/Sources/MusclePetCore/DayKey.swift`
- Create: `Packages/MusclePetCore/Sources/MusclePetCore/DayClock.swift`
- Test: `Packages/MusclePetCore/Tests/MusclePetCoreTests/TestSupport.swift`, `.../DayClockTests.swift`

**Interfaces:**
- Consumes: —
- Produces:
  - `public struct DayKey: Hashable, Comparable, Codable, Sendable { public let year: Int; public let month: Int; public let day: Int; public init(year: Int, month: Int, day: Int) }`. Сравнение — по (year, month, day).
  - `extension DayKey { public func adding(days: Int) -> DayKey; public func days(to other: DayKey) -> Int }`. Это арифметика гражданских дат, она не зависит от часового пояса.
  - `public struct DayClock: Sendable { public init(calendar: Calendar, boundaryHour: Int = 4); public func dayKey(for date: Date) -> DayKey }`.
  - Тестовые хелперы (internal, в тестах): `func berlinCalendar() -> Calendar`, `func at(_ s: String, _ cal: Calendar) -> Date` (формат `"yyyy-MM-dd HH:mm"`), `func d(_ y: Int, _ m: Int, _ day: Int) -> DayKey`.

- [ ] **Step 1: Инициализировать git и `.gitignore`**

Выполнить `git init` в корне репозитория. В `.gitignore`: `.DS_Store`, `.build/`, `.swiftpm/`, `DerivedData/`, `xcuserdata/`, `*.xcuserstate`, `.superpowers/`.

- [ ] **Step 2: Создать `Package.swift`**

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MusclePetCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "MusclePetCore", targets: ["MusclePetCore"])],
    targets: [
        .target(name: "MusclePetCore"),
        .testTarget(name: "MusclePetCoreTests", dependencies: ["MusclePetCore"]),
    ]
)
```

- [ ] **Step 3: Написать падающие тесты `DayClockTests.swift`** (и хелперы в `TestSupport.swift`)

```swift
@Test func boundaryAt4am() {
    let clock = DayClock(calendar: berlinCalendar())
    #expect(clock.dayKey(for: at("2026-12-03 03:59", berlinCalendar())) == d(2026, 12, 2))
    #expect(clock.dayKey(for: at("2026-12-03 04:00", berlinCalendar())) == d(2026, 12, 3))
    #expect(clock.dayKey(for: at("2026-12-03 23:59", berlinCalendar())) == d(2026, 12, 3))
}

@Test func springForwardNight() {   // Berlin 2026-03-29: 02:00 → 03:00
    let clock = DayClock(calendar: berlinCalendar())
    #expect(clock.dayKey(for: at("2026-03-29 03:30", berlinCalendar())) == d(2026, 3, 28))
    #expect(clock.dayKey(for: at("2026-03-29 04:00", berlinCalendar())) == d(2026, 3, 29))
}

@Test func fallBackNight() {        // Berlin 2026-10-25: 03:00 → 02:00
    let clock = DayClock(calendar: berlinCalendar())
    #expect(clock.dayKey(for: at("2026-10-25 02:30", berlinCalendar())) == d(2026, 10, 24))
    #expect(clock.dayKey(for: at("2026-10-25 04:00", berlinCalendar())) == d(2026, 10, 25))
}

@Test func dayArithmetic() {
    #expect(d(2026, 3, 1).adding(days: -1) == d(2026, 2, 28))
    #expect(d(2026, 12, 31).adding(days: 1) == d(2027, 1, 1))
    #expect(d(2026, 3, 28).days(to: d(2026, 3, 30)) == 2)
    #expect(d(2026, 3, 30).days(to: d(2026, 3, 28)) == -2)
    #expect(d(2026, 12, 2) < d(2026, 12, 3))
}
```

- [ ] **Step 4: Убедиться, что тесты падают**

Run: `swift test --package-path Packages/MusclePetCore`
Expected: ошибка компиляции «cannot find 'DayClock' in scope».

- [ ] **Step 5: Реализовать `DayKey` и `DayClock`**

`DayClock.dayKey(for:)` берёт из `calendar` компоненты year, month, day и hour в часовом поясе календаря. Если `hour < boundaryHour`, возвращает предыдущий день (через `adding(days: -1)`). Арифметика `DayKey` использует внутренний григорианский календарь в UTC и полдень дня как опорную точку.

- [ ] **Step 6: Убедиться, что тесты проходят**

Run: `swift test --package-path Packages/MusclePetCore`
Expected: все тесты `DayClockTests` — passed.

- [ ] **Step 7: Commit**

```bash
git add .gitignore Packages/MusclePetCore docs
git commit -m "feat(core): add MusclePetCore package with day keys and 4am day boundary"
```

---

### Task 2: Конфигурация, модель и правила стадий и норм

**Files:**
- Create: `Sources/MusclePetCore/ProgressConfig.swift`, `Model.swift`, `GoalRules.swift` (часть про стадию и норму нового дня)
- Test: `Tests/MusclePetCoreTests/GoalRulesTests.swift`

(Здесь и дальше пути — от `Packages/MusclePetCore/`.)

**Interfaces:**
- Consumes: `DayKey` (задача 1).
- Produces:
  - `public struct ProgressConfig: Sendable, Equatable`. Поля `var` со значениями по умолчанию: `teenThreshold = 7`, `adultThreshold = 30`, `babyGoal = 2`, `teenGoal = 3`, `adultGoal = 4`, `minGoal = 2`, `maxGoal = 6`, `ceilingQuestionAfter = 3`, `maxPalmsPerDay = 10`, `boundaryHour = 4`. Плюс `public static let standard = ProgressConfig()`.
  - `public enum Stage: Int, Sendable, Codable, Comparable, CaseIterable { case baby = 0, teen = 1, adult = 2 }`.
  - `public enum Mood: Int, Sendable, Codable { case normal = 0, happy = 1, sleepy = 2, sad = 3 }`.
  - `public struct DayLog: Sendable, Equatable, Codable { public var palms: Int; public var goal: Int }`.
  - `public enum ShownEvent: String, Sendable, Codable, Hashable { case evolvedToTeen, evolvedToAdult, ceilingQuestion }`.
  - `public struct ProfileState: Sendable, Equatable, Codable`. Поля: `createdDay: DayKey`, `highestStage: Stage = .baby`, `shownEvents: Set<ShownEvent> = []`, `goalOverride: Int? = nil`. Публичный memberwise-инициализатор с этими значениями по умолчанию.
  - `public struct ProgressEngine: Sendable { public let config: ProgressConfig; public init(config: ProgressConfig = .standard) }`.
  - `public func stage(forStrengthDays n: Int) -> Stage`.
  - `public func goalForNewDay(stage: Stage, goalOverride: Int?) -> Int`.

- [ ] **Step 1: Написать падающие тесты**

```swift
@Test func stageThresholds() {
    let e = ProgressEngine()
    #expect(e.stage(forStrengthDays: 0) == .baby)
    #expect(e.stage(forStrengthDays: 6) == .baby)
    #expect(e.stage(forStrengthDays: 7) == .teen)
    #expect(e.stage(forStrengthDays: 29) == .teen)
    #expect(e.stage(forStrengthDays: 30) == .adult)
}

@Test func goalPerStage() {
    let e = ProgressEngine()
    #expect(e.goalForNewDay(stage: .baby, goalOverride: nil) == 2)
    #expect(e.goalForNewDay(stage: .teen, goalOverride: nil) == 3)
    #expect(e.goalForNewDay(stage: .adult, goalOverride: nil) == 4)
    #expect(e.goalForNewDay(stage: .adult, goalOverride: 6) == 6)
    #expect(e.goalForNewDay(stage: .baby, goalOverride: 6) == 2)   // ручная норма — только у взрослого
}

@Test func corruptedOverrideIsClamped() {   // Review Focus 4
    let e = ProgressEngine()
    #expect(e.goalForNewDay(stage: .adult, goalOverride: 0) == 2)
    #expect(e.goalForNewDay(stage: .adult, goalOverride: 9) == 6)
}

@Test func adultNeverBeforeTeen() {         // Review Focus 5
    var c = ProgressConfig(); c.teenThreshold = 10; c.adultThreshold = 5
    let e = ProgressEngine(config: c)
    #expect(e.stage(forStrengthDays: 9) == .baby)
    #expect(e.stage(forStrengthDays: 10) == .adult)
}
```

- [ ] **Step 2: Убедиться, что тесты падают**

Run: `swift test --package-path Packages/MusclePetCore --filter GoalRulesTests`
Expected: ошибка компиляции «cannot find 'ProgressEngine' in scope».

- [ ] **Step 3: Реализовать типы и обе функции**

Действующий порог взрослого — `max(teenThreshold, adultThreshold)`. Ручная норма зажимается в `minGoal...maxGoal`.

- [ ] **Step 4: Убедиться, что тесты проходят**

Run: `swift test --package-path Packages/MusclePetCore`
Expected: все тесты passed.

- [ ] **Step 5: Commit**

```bash
git add Packages/MusclePetCore
git commit -m "feat(core): add progress config, model types, stage and goal rules"
```

---

### Task 3: Дни силы, норма конкретного дня, текущая стадия

**Files:**
- Modify: `Sources/MusclePetCore/GoalRules.swift`
- Test: `Tests/MusclePetCoreTests/GoalRulesTests.swift`

**Interfaces:**
- Consumes: всё из задачи 2.
- Produces:
  - `public func strengthDays(in days: [DayKey: DayLog]) -> Int` — дни, где `palms >= goal`.
  - `public func strengthDays(in days: [DayKey: DayLog], before day: DayKey) -> Int` — то же, только по дням строго раньше `day`.
  - `public func goalForDay(_ day: DayKey, days: [DayKey: DayLog], profile: ProfileState) -> Int`. Если в `days[day]` есть запись, возвращается её `goal`. Иначе — `goalForNewDay(stage: max(profile.highestStage, stage(forStrengthDays: strengthDays(in:before: day))), goalOverride: profile.goalOverride)`.
  - `public func currentStage(days: [DayKey: DayLog], profile: ProfileState) -> Stage` — `max(profile.highestStage, stage(forStrengthDays: strengthDays(in: days)))`.

- [ ] **Step 1: Написать падающие тесты**

```swift
@Test func countsStrengthDays() {
    let days = [d(2026,12,1): DayLog(palms: 2, goal: 2),
                d(2026,12,2): DayLog(palms: 1, goal: 2),
                d(2026,12,3): DayLog(palms: 5, goal: 3)]
    #expect(ProgressEngine().strengthDays(in: days) == 2)
}

@Test func storedGoalWins() {
    let p = ProfileState(createdDay: d(2026,1,1), highestStage: .adult)
    let days = [d(2026,12,3): DayLog(palms: 0, goal: 3)]
    #expect(ProgressEngine().goalForDay(d(2026,12,3), days: days, profile: p) == 3)
}

@Test func backfilledYesterdayUsesHistoryBeforeIt() {   // Review Focus 1
    // 6 дней силы до вчера, сегодня — 7-й (уже подросток), вчера без записи
    var days: [DayKey: DayLog] = [:]
    for i in 1...6 { days[d(2026,11,i)] = DayLog(palms: 2, goal: 2) }
    days[d(2026,12,3)] = DayLog(palms: 2, goal: 2)
    let p = ProfileState(createdDay: d(2026,11,1))
    #expect(ProgressEngine().goalForDay(d(2026,12,2), days: days, profile: p) == 2)
}

@Test func stageNeverDrops() {
    let p = ProfileState(createdDay: d(2026,1,1), highestStage: .teen)
    let days = [d(2026,12,3): DayLog(palms: 2, goal: 2)]
    #expect(ProgressEngine().currentStage(days: days, profile: p) == .teen)
}

@Test func futureDaysStillCount() {                    // Review Focus 2
    let days = [d(2026,12,10): DayLog(palms: 2, goal: 2), d(2026,12,1): DayLog(palms: 2, goal: 2)]
    #expect(ProgressEngine().strengthDays(in: days) == 2)
}
```

- [ ] **Step 2: Убедиться, что тесты падают**

Run: `swift test --package-path Packages/MusclePetCore --filter GoalRulesTests`
Expected: ошибка компиляции «value of type 'ProgressEngine' has no member 'strengthDays'».

- [ ] **Step 3: Реализовать четыре функции из блока Interfaces**

- [ ] **Step 4: Убедиться, что тесты проходят**

Run: `swift test --package-path Packages/MusclePetCore`
Expected: все тесты passed.

- [ ] **Step 5: Commit**

```bash
git add Packages/MusclePetCore
git commit -m "feat(core): count strength days, per-day goal and non-decreasing stage"
```

---

### Task 4: Настроение бобра

**Files:**
- Create: `Sources/MusclePetCore/MoodRules.swift`
- Test: `Tests/MusclePetCoreTests/MoodRulesTests.swift`

**Interfaces:**
- Consumes: `DayKey.adding(days:)`, `DayLog`, `ProfileState`, `Mood`.
- Produces: `public func mood(today: DayKey, days: [DayKey: DayLog], profile: ProfileState, todayGoal: Int) -> Mood`.

Правила (дизайн §5.6):
1. Ладоней сегодня `>= todayGoal` → `.happy`.
2. Ладоней сегодня `> 0` → `.normal`.
3. `profile.createdDay >= today.adding(days: -1)` (профиль создан вчера или сегодня) → `.normal`.
4. Иначе считаем пропущенные дни: идём назад от вчера, пока день `> createdDay` и в нём 0 ладоней. Достаточно двух шагов, всю историю не перебираем. 0 пропусков → `.normal`, 1 → `.sleepy`, 2 и больше → `.sad`.

- [ ] **Step 1: Написать падающие тесты**

```swift
private let today = d(2026,12,3)
private let old = ProfileState(createdDay: d(2026,1,1))
private func m(_ days: [DayKey: DayLog], _ p: ProfileState = old, goal: Int = 2) -> Mood {
    ProgressEngine().mood(today: today, days: days, profile: p, todayGoal: goal)
}

@Test func happyWhenGoalMet()        { #expect(m([today: DayLog(palms: 2, goal: 2)]) == .happy) }
@Test func normalAfterFirstPalm()    { #expect(m([today: DayLog(palms: 1, goal: 2)]) == .normal) }
@Test func belowGoalYesterdayIsNotAMiss() {
    #expect(m([d(2026,12,2): DayLog(palms: 1, goal: 2)]) == .normal)
}
@Test func lateNightInstall()        { #expect(m([:], ProfileState(createdDay: d(2026,12,2))) == .normal) }
@Test func oneMissedDayIsSleepy()    { #expect(m([d(2026,12,1): DayLog(palms: 2, goal: 2)]) == .sleepy) }
@Test func twoMissedDaysIsSad()      { #expect(m([d(2026,11,30): DayLog(palms: 2, goal: 2)]) == .sad) }
@Test func creationDayIsNotAMiss()   { #expect(m([:], ProfileState(createdDay: d(2026,12,1))) == .sleepy) }
@Test func halfYearAwayIsSad()       { #expect(m([d(2026,6,1): DayLog(palms: 3, goal: 2)]) == .sad) }   // Review Focus 3
@Test func futureDaysDoNotBreakMood() {                                                               // Review Focus 2
    #expect(m([d(2026,12,9): DayLog(palms: 2, goal: 2), d(2026,12,1): DayLog(palms: 2, goal: 2)]) == .sleepy)
}
```

- [ ] **Step 2: Убедиться, что тесты падают**

Run: `swift test --package-path Packages/MusclePetCore --filter MoodRulesTests`
Expected: ошибка компиляции «value of type 'ProgressEngine' has no member 'mood'».

- [ ] **Step 3: Реализовать `mood(today:days:profile:todayGoal:)` по четырём правилам выше**

- [ ] **Step 4: Убедиться, что тесты проходят**

Run: `swift test --package-path Packages/MusclePetCore`
Expected: все тесты passed.

- [ ] **Step 5: Commit**

```bash
git add Packages/MusclePetCore
git commit -m "feat(core): beaver mood from days without any palms"
```

---

### Task 5: События и изменения профиля

**Files:**
- Create: `Sources/MusclePetCore/PetEvents.swift`
- Test: `Tests/MusclePetCoreTests/PetEventsTests.swift`

**Interfaces:**
- Consumes: `currentStage`, `strengthDays`, `ProfileState`, `ShownEvent`, `ProgressConfig`.
- Produces:
  - `public enum PetEvent: Sendable, Equatable { case evolved(to: Stage); case askCeiling }`.
  - `public enum CeilingAnswer: Sendable { case justRight, more, harder }`.
  - `public func pendingEvents(days: [DayKey: DayLog], profile: ProfileState) -> [PetEvent]`. Порядок: сначала неп­оказанные эволюции по возрастанию стадии, затем `.askCeiling`.
  - `public func markShown(_ event: PetEvent, profile: ProfileState) -> ProfileState`. Для `.evolved(to:)` добавляет соответствующий `ShownEvent` и поднимает `highestStage` до `max`. Для `.askCeiling` добавляет `.ceilingQuestion`.
  - `public func applyCeilingAnswer(_ answer: CeilingAnswer, profile: ProfileState) -> ProfileState`. `goalOverride` = зажатое (`adultGoal` + 0 / +1 / −1), плюс отмечает `.ceilingQuestion` как показанный.
  - `public func setManualGoal(_ goal: Int, days: [DayKey: DayLog], profile: ProfileState) -> ProfileState?`. Возвращает `nil`, если `currentStage != .adult`; иначе `goalOverride` = зажатое `goal`.

Правило `.askCeiling`: `currentStage == .adult`, `goalOverride == nil`, `.ceilingQuestion` ещё не показан, и дней с `goal == config.adultGoal && palms >= goal` не меньше `config.ceilingQuestionAfter`.

- [ ] **Step 1: Написать падающие тесты**

```swift
private func strengthRun(_ n: Int, goal: Int = 2) -> [DayKey: DayLog] {
    Dictionary(uniqueKeysWithValues: (0..<n).map { (d(2026,1,1).adding(days: $0), DayLog(palms: goal, goal: goal)) })
}
private let fresh = ProfileState(createdDay: d(2026,1,1))

@Test func teenEvolutionPending()  { #expect(ProgressEngine().pendingEvents(days: strengthRun(7), profile: fresh) == [.evolved(to: .teen)]) }
@Test func bothEvolutionsInOrder() { #expect(ProgressEngine().pendingEvents(days: strengthRun(30), profile: fresh) == [.evolved(to: .teen), .evolved(to: .adult)]) }
@Test func shownEvolutionNotRepeated() {
    var p = fresh; p.shownEvents = [.evolvedToTeen]
    #expect(ProgressEngine().pendingEvents(days: strengthRun(30), profile: p) == [.evolved(to: .adult)])
}
@Test func ceilingAfterThreeDaysAtFour() {
    var days = strengthRun(30)
    for i in 0..<3 { days[d(2026,3,1).adding(days: i)] = DayLog(palms: 4, goal: 4) }
    var p = fresh; p.shownEvents = [.evolvedToTeen, .evolvedToAdult]; p.highestStage = .adult
    #expect(ProgressEngine().pendingEvents(days: days, profile: p) == [.askCeiling])
    days.removeValue(forKey: d(2026,3,3))
    #expect(ProgressEngine().pendingEvents(days: days, profile: p) == [])
}
@Test func markShownRaisesStage() {
    let p = ProgressEngine().markShown(.evolved(to: .teen), profile: fresh)
    #expect(p.highestStage == .teen && p.shownEvents.contains(.evolvedToTeen))
}
@Test func ceilingAnswers() {
    let e = ProgressEngine()
    #expect(e.applyCeilingAnswer(.more, profile: fresh).goalOverride == 5)
    #expect(e.applyCeilingAnswer(.harder, profile: fresh).goalOverride == 3)
    #expect(e.applyCeilingAnswer(.justRight, profile: fresh).goalOverride == 4)
    #expect(e.applyCeilingAnswer(.more, profile: fresh).shownEvents.contains(.ceilingQuestion))
}
@Test func manualGoalOnlyForAdult() {
    let e = ProgressEngine()
    #expect(e.setManualGoal(6, days: strengthRun(30), profile: fresh)?.goalOverride == 6)
    #expect(e.setManualGoal(9, days: strengthRun(30), profile: fresh)?.goalOverride == 6)
    #expect(e.setManualGoal(5, days: strengthRun(7), profile: fresh) == nil)
}
```

- [ ] **Step 2: Убедиться, что тесты падают**

Run: `swift test --package-path Packages/MusclePetCore --filter PetEventsTests`
Expected: ошибка компиляции «cannot find type 'PetEvent' in scope».

- [ ] **Step 3: Реализовать типы и четыре функции из блока Interfaces**

- [ ] **Step 4: Убедиться, что тесты проходят**

Run: `swift test --package-path Packages/MusclePetCore`
Expected: все тесты passed.

- [ ] **Step 5: Commit**

```bash
git add Packages/MusclePetCore
git commit -m "feat(core): evolution and ceiling events, profile updates"
```

---

### Task 6: Снимок состояния, правила записи и реакции бобра

**Files:**
- Create: `Sources/MusclePetCore/Snapshot.swift`
- Test: `Tests/MusclePetCoreTests/SnapshotTests.swift`

**Interfaces:**
- Consumes: всё из задач 2–5.
- Produces:
  - `public struct ProgressSnapshot: Sendable, Equatable`. Поля `let`: `today: DayKey`, `todayPalms: Int`, `todayGoal: Int`, `strengthDays: Int`, `stage: Stage`, `mood: Mood`, `pendingEvents: [PetEvent]`.
  - `public func snapshot(today: DayKey, days: [DayKey: DayLog], profile: ProfileState) -> ProgressSnapshot`. Здесь `todayGoal = goalForDay(today, …)`, `stage = currentStage(…)`, `mood = mood(…, todayGoal:)`, `pendingEvents = pendingEvents(…)`.
  - `public func canLog(on day: DayKey, today: DayKey, days: [DayKey: DayLog]) -> Bool` — день сегодня или вчера, и ладоней `< maxPalmsPerDay`.
  - `public func canUndo(on day: DayKey, today: DayKey, days: [DayKey: DayLog]) -> Bool` — день сегодня или вчера, и ладоней `> 0`.
  - `public enum PetReaction: Sendable, Equatable { case eat, welcomeBack, celebrate }`.
  - `public func reactions(before: ProgressSnapshot, after: ProgressSnapshot) -> [PetReaction]`. Сравнивает только сегодняшний день. Если `after.todayPalms > before.todayPalms` → `.eat`. Плюс `.welcomeBack`, если `before.mood` sleepy или sad. Плюс `.celebrate`, если `before.todayPalms < before.todayGoal <= after.todayPalms`. Порядок именно такой. Если сегодняшние ладони не выросли — `[]`.

- [ ] **Step 1: Написать падающие тесты**

```swift
private let today = d(2026,12,3)

@Test func freshProfileSnapshot() {
    let s = ProgressEngine().snapshot(today: today, days: [:], profile: ProfileState(createdDay: today))
    #expect(s == ProgressSnapshot(today: today, todayPalms: 0, todayGoal: 2, strengthDays: 0,
                                  stage: .baby, mood: .normal, pendingEvents: []))
}

@Test func seventhStrengthDayEvolvesButGoalStaysUntilTomorrow() {
    var days: [DayKey: DayLog] = [:]
    for i in 1...6 { days[d(2026,11,i)] = DayLog(palms: 2, goal: 2) }
    days[today] = DayLog(palms: 2, goal: 2)
    let s = ProgressEngine().snapshot(today: today, days: days, profile: ProfileState(createdDay: d(2026,11,1)))
    #expect(s.stage == .teen && s.todayGoal == 2 && s.mood == .happy && s.pendingEvents == [.evolved(to: .teen)])
}

@Test func loggingWindowAndDailyCap() {
    let e = ProgressEngine()
    #expect(e.canLog(on: today, today: today, days: [today: DayLog(palms: 9, goal: 2)]))
    #expect(!e.canLog(on: today, today: today, days: [today: DayLog(palms: 10, goal: 2)]))
    #expect(e.canLog(on: today.adding(days: -1), today: today, days: [:]))
    #expect(!e.canLog(on: today.adding(days: -2), today: today, days: [:]))
    #expect(!e.canLog(on: today.adding(days: 1), today: today, days: [:]))
    #expect(!e.canUndo(on: today, today: today, days: [:]))
    #expect(e.canUndo(on: today, today: today, days: [today: DayLog(palms: 1, goal: 2)]))
}

@Test func reactionsOnLog() {
    func snap(_ palms: Int, _ mood: Mood) -> ProgressSnapshot {
        ProgressSnapshot(today: today, todayPalms: palms, todayGoal: 2, strengthDays: 0, stage: .baby, mood: mood, pendingEvents: [])
    }
    let e = ProgressEngine()
    #expect(e.reactions(before: snap(0, .sleepy), after: snap(1, .normal)) == [.eat, .welcomeBack])
    #expect(e.reactions(before: snap(1, .normal), after: snap(2, .happy)) == [.eat, .celebrate])
    #expect(e.reactions(before: snap(2, .happy), after: snap(3, .happy)) == [.eat])   // сверх нормы — без наград
    #expect(e.reactions(before: snap(2, .happy), after: snap(1, .normal)) == [])      // отмена
}
```

- [ ] **Step 2: Убедиться, что тесты падают**

Run: `swift test --package-path Packages/MusclePetCore --filter SnapshotTests`
Expected: ошибка компиляции «cannot find 'ProgressSnapshot' in scope».

- [ ] **Step 3: Реализовать тип и пять функций из блока Interfaces**

`ProgressSnapshot` нужен публичный memberwise-инициализатор: им пользуются тесты и, позже, превью в приложении.

- [ ] **Step 4: Прогнать весь пакет**

Run: `swift test --package-path Packages/MusclePetCore`
Expected: все тесты всех файлов passed, без предупреждений компилятора о concurrency.

- [ ] **Step 5: Commit**

```bash
git add Packages/MusclePetCore
git commit -m "feat(core): progress snapshot, logging rules and beaver reactions"
```

---

## Что этот план сознательно не делает

- **Хранение.** SwiftData, App Group и создание записи дня с зафиксированной нормой при первом открытии — план 2. Там же тест на перелёт в другой часовой пояс: у записи хранится свой `DayKey`.
- **Напоминания.** Расписание на 3 дня вперёд и затухание — план 4.
- **Отладочное меню.** Подменяет `ProgressConfig` — план 4. Ядро уже принимает любую конфигурацию.
- **Отдельный тип «метрика».** Дизайн (§9.3) просит заложить, что вода или шаги подключатся без переписывания логики, но без лишних абстракций. Правила ядра работают с парой «количество + норма за день» (`DayLog`) и не знают, что это именно белок. Вторая метрика переиспользует их со своим словарём дней. Отдельный тип появится вместе со второй метрикой.
