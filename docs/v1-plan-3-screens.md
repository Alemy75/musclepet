# MusclePet v1, план 3: экраны вокруг цикла

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Вокруг главного экрана появляются:
- знакомство при первом запуске;
- полноэкранная эволюция («празднует → эволюционирует»);
- вопрос «Как тебе норма?»;
- календарь дней силы;
- настройки.

Плюс доработки главного экрана из ревью плана 2: ладонь летит к бобру, подсветка нормы, хаптик только на запись, обновление в 04:00, VoiceOver, «Уменьшить движение».

**Architecture:** Каждый экран — своя пара «модель `@Observable` + вид SwiftUI». Состояние и правила — в моделях, они покрыты unit-тестами. Вид отвечает только за отрисовку и проверяется UI-тестами со снимками экрана. Новые записи в хранилище идут только через `ProgressStore`. Решения о том, что показывать (эволюция, вопрос про потолок), принимает ядро через `pendingEvents`. Отладочные флаги запуска позволяют UI-тестам начинать с нужного состояния.

**Tech Stack:** как в плане 2: Swift 6, SwiftUI, SwiftData, Swift Testing, XCUITest, XcodeGen. Тесты — `scripts/test-app.sh`. Маленький экран — симулятор iPhone SE (3rd generation).

**Spec:** [v1-design.md](v1-design.md) — §5.4–5.5, §6.1–6.5, §9.4–9.5. [v1-roadmap.md](v1-roadmap.md) — «Заметки для планов 3 и 4». [visual-style.md](visual-style.md), [art-placeholder.md](art-placeholder.md).

## Global Constraints

- **Всё, что действует с плана 2:** iOS 17+, iPhone, портрет, Swift 6; никаких системных эмодзи и текста в картинках; русский язык через `Text`/`String(localized:)`; стадия бобра на экране — только показанная (`highestStage`).
- **Эволюция и вопрос про потолок** приходят только из `pendingEvents` ядра. Одновременно на экране максимум одно: эволюция раньше вопроса.
- **Тон:** только поддержка. В календаре нет красных и «провальных» дней.
- **Имя бобра:** 1–20 символов после обрезки пробелов. Пустое не сохраняется, остаётся прежнее.
- **Ручная норма** (настройки): только у взрослого, шаг ±1, диапазон 2–6, через `ProgressEngine.setManualGoal`.
- **Отладочные флаги запуска** работают только в `DEBUG`:
  - `-resetData` — стереть данные;
  - `-skipOnboarding` — пропустить знакомство;
  - `-seedStrengthDays N` — заранее записать N прошлых дней силы.
- **Новое поле SwiftData** — только со значением по умолчанию (лёгкая миграция). `VersionedSchema` — в плане 4.
- **Dynamic Type:** все новые экраны — на системных стилях шрифта, читаются на iPhone SE при самом крупном шрифте специальных возможностей (длинное — прокручивается, ничего не обрезается).

## Review Focus

1. **Эволюция, заработанная дописыванием «вчера».** При следующем открытии сразу полноэкранная эволюция, без праздника. → задача 2.
2. **Две эволюции разом** (большой дописанный кусок или отладочные пороги). Один экран эволюции — сразу к высшей стадии, обе отмечены показанными. → задача 2.
3. **Эволюция и вопрос про потолок созрели одновременно.** Сначала эволюция, вопрос — после неё, не поверх. → задача 2.
4. **Знакомство прервано** (приложение закрыли на шаге имени). При следующем запуске знакомство начинается снова, введённое имя не теряется, второй профиль не появляется. → задача 4.
5. **Календарь около границы дня:** в 03:00 «сегодня» — ещё вчерашнее число, будущие дни ничем не отмечены, месяц с переходом на летнее время строится без пропусков и дублей. → задача 5.

## Файлы

```
App/MusclePet/
  Persistence/Models.swift            — + PetProfileRecord.onboardingDone
  Persistence/ProgressStore.swift     — + онбординг, ответ про потолок, ручная норма
  Persistence/DebugLaunch.swift       — флаги запуска (DEBUG)
  Home/HomeModel.swift                — эволюция, вопрос, счётчик записей, граница дня
  Home/HomeView.swift, PalmPanel.swift — полёт ладони, подсветка, доступность
  Home/EvolutionView.swift            — полноэкранная эволюция
  Home/CeilingQuestionView.swift      — «Как тебе норма?»
  Onboarding/OnboardingModel.swift, OnboardingView.swift
  Calendar/CalendarMonth.swift        — чистое построение сетки месяца
  Calendar/CalendarView.swift
  Settings/SettingsModel.swift, SettingsView.swift
  Settings/PalmGuideView.swift        — «Что такое ладонь» (общая с онбордингом)
  Pet/PetView.swift                   — подпись для VoiceOver, «Уменьшить движение» на ходу
  RootView.swift                      — онбординг или главный экран
App/MusclePetTests/…                  — тесты моделей и хранилища
App/MusclePetUITests/…                — сценарии экранов со снимками
```

---

### Task 1: Хранилище и отладочные флаги запуска

**Files:**
- Modify: `Persistence/Models.swift`, `Persistence/ProgressStore.swift`, `MusclePetApp.swift`
- Create: `Persistence/DebugLaunch.swift`
- Test: `App/MusclePetTests/ProgressStoreTests.swift`

**Interfaces:**
- Produces:
  - `PetProfileRecord.onboardingDone: Bool = false`
  - `ProgressStore`:
    - `var onboardingDone: Bool { get }`, `func completeOnboarding()`
    - `@discardableResult func setName(_ name: String) -> Bool` — обрезает пробелы; `false`, если пусто или длиннее 20
    - `func answerCeiling(_ answer: CeilingAnswer)` — `engine.applyCeilingAnswer` и запись профиля
    - `@discardableResult func setManualGoal(_ goal: Int) -> Bool` — `false`, если ещё не взрослый
    - `func seedStrengthDays(_ count: Int)` — пишет `count` дней силы подряд, заканчивая позавчера; только для отладки
  - `enum DebugLaunch { static func apply(to store: ProgressStore) }` и `static var resetData: Bool`. Флаги: `-resetData`, `-skipOnboarding`, `-seedStrengthDays N`. Вне `DEBUG` — пустая реализация.

- [ ] **Step 1: Падающие тесты:**
  - `onboardingFlagPersists` — по умолчанию `false`, после `completeOnboarding()` — `true`.
  - `nameIsTrimmedAndValidated` — `"  Пончик "` → «Пончик»; `"   "` и строка из 21 символа → `false`, имя прежнее.
  - `ceilingAnswerSetsGoal` — `.more` → `profile().goalOverride == 5` и `.ceilingQuestion` среди показанных.
  - `manualGoalOnlyForAdult` — малыш → `false`; после `seedStrengthDays(30)` и `markShown` эволюций → `true`, `goalOverride == 6` при попытке 9.
  - `seedMakesStrengthDays` — `seedStrengthDays(6)` → `snapshot().strengthDays == 6`, сегодня и вчера пустые.
- [ ] **Step 2: Убедиться, что падают** (`scripts/test-app.sh`, ошибка компиляции «has no member 'completeOnboarding'»).
- [ ] **Step 3: Реализовать.** `MusclePetApp` вызывает `DebugLaunch` вместо прямой проверки `-resetData`.
- [ ] **Step 4: Убедиться, что проходят.**
- [ ] **Step 5: Commit** — `feat(app): onboarding flag, ceiling answer, manual goal, debug launch flags`

---

### Task 2: `HomeModel` — праздник, эволюция, вопрос про потолок

**Files:**
- Modify: `Home/HomeModel.swift`
- Test: `App/MusclePetTests/HomeModelTests.swift`

**Interfaces:**
- Consumes: задача 1.
- Produces:
  - `struct EvolutionMoment: Equatable { let from: Stage; let to: Stage; let nextGoal: Int }`
  - в `HomeModel`:
    - `private(set) var evolution: EvolutionMoment?`
    - `private(set) var askingCeiling: Bool`
    - `private(set) var currentGoalForQuestion: Int`
    - `private(set) var logCount: Int` — растёт только при успешной записи, на него вешается хаптик
    - `var today: DayKey`
    - `func finishEvolution()` — `markShown` всех показанных эволюций, обновить экран, затем при необходимости показать вопрос
    - `func answerCeiling(_ answer: CeilingAnswer)`
    - `func nextDayBoundary() -> Date` — момент следующей смены дня (граница 04:00)
- Изменения в поведении:
  - `init` сразу вызывает `refresh()`: первый кадр показывает настоящие данные;
  - `refresh()` читает `store.today` один раз;
  - в `addPalm` ожившая эволюция больше не вызывает `markShown` сразу. Модель даёт триггер `.celebrate`, если норма набрана, и выставляет `evolution`. `displayStage` меняется только в `finishEvolution()`;
  - в `onAppear` при отложенной эволюции — сразу `evolution`, без праздника.

- [ ] **Step 1: Падающие тесты** (часть старых тестов про эволюцию переписывается под новый поток):
  - `goalThenEvolution`: 6 дней силы, две ладони → `trigger == .celebrate`, `evolution == EvolutionMoment(from: .baby, to: .teen, nextGoal: 3)`, `displayStage == .baby`; после `finishEvolution()` → `.teen`, `evolution == nil`.
  - `backfilledEvolutionOpensDirectly` (Review Focus 1): 7 дней силы в истории, профиль малыш → `onAppear()` даёт `evolution != nil`, `trigger` не `.celebrate`.
  - `twoEvolutionsAtOnce` (Review Focus 2): 30 дней силы, профиль малыш → `evolution == EvolutionMoment(from: .baby, to: .adult, nextGoal: 4)`; после `finishEvolution()` в профиле обе эволюции показаны.
  - `evolutionBeforeCeiling` (Review Focus 3): взрослый с тремя днями силы на 4, но эволюция во взрослого не показана → сначала `evolution`, `askingCeiling == false`; после `finishEvolution()` → `askingCeiling == true`.
  - `ceilingAnswer`: `askingCeiling`, `answerCeiling(.harder)` → `askingCeiling == false`, норма завтрашнего дня 3.
  - `logEvolveUndo` (из ревью): 6 дней силы → две ладони → `finishEvolution()` → `undo()` → `displayStage == .teen`, `strengthDays == 6`, `evolution == nil`.
  - `logCountOnlyOnSuccess`: `select(.yesterday)` не меняет `logCount`; запись меняет; 11-я запись при лимите — не меняет.
  - `firstFrameIsReal`: сразу после `init` (без `onAppear`) имя — «Бобби», норма 2.
  - `nextBoundaryIs4am`: в 2026-12-03 23:00 по Берлину → 2026-12-04 04:00; в 03:00 → 04:00 того же дня.
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.**
- [ ] **Step 4: Убедиться, что проходят** (старые тесты `HomeModelTests` тоже).
- [ ] **Step 5: Commit** — `feat(app): celebrate then evolve, ceiling question in the home model`

---

### Task 3: Экран эволюции и вопрос про потолок

**Files:**
- Create: `Home/EvolutionView.swift`, `Home/CeilingQuestionView.swift`
- Modify: `Home/HomeView.swift`
- Test: `App/MusclePetUITests/EvolutionUITests.swift`

**Interfaces:**
- Consumes: `HomeModel.evolution`, `finishEvolution()`, `askingCeiling`, `answerCeiling(_:)`.
- Требования (дизайн §6.3, §5.5):
  - **Эволюция** — полноэкранный слой поверх главного экрана, появляется через 0,8 с после праздника (или сразу при открытии).
    - Внутри: мягкие лучи, конфетти из `confetti-*`, `PetView` с триггером `.evolve(to:)` от старой стадии.
    - Тексты: «Бобби стал подростком!» / «Бобби стал взрослым!» (имя из модели) и «Со следующего дня норма — N ладони».
    - Кнопка «Ура!» вызывает `finishEvolution()`. Идентификаторы: `evolution`, `evolutionDone`.
  - **«Как тебе норма?»** — лист снизу (`.sheet`, без закрытия свайпом).
    - Взрослый бобёр, «Сейчас — N ладони в день».
    - Три кнопки: «В самый раз», «Хочу больше», «Тяжело».
    - Идентификаторы: `ceiling`, `ceilingRight`, `ceilingMore`, `ceilingLess`.
  - При «Уменьшить движение» — без лучей и конфетти, только смена картинки.

- [ ] **Step 1: Падающий UI-тест** `testSeventhStrengthDayShowsEvolution`. Запуск: `-resetData -skipOnboarding -seedStrengthDays 6`. Две «+ ладонь» → появляется `evolution` с текстом «Бобби стал подростком!», снимок → «Ура!» → слой исчез, в HUD «Бобби · 7».
- [ ] **Step 2: Убедиться, что падает** («evolution» не найден).
- [ ] **Step 3: Реализовать виды и подключить их в `HomeView`.**
- [ ] **Step 4: Убедиться, что проходит.** Посмотреть снимок на увеличении (стыки, конфетти не перекрывает текст).
- [ ] **Step 5: Commit** — `feat(app): full-screen evolution and the ceiling question`

---

### Task 4: Знакомство

**Files:**
- Create: `Onboarding/OnboardingModel.swift`, `Onboarding/OnboardingView.swift`, `Settings/PalmGuideView.swift`, `RootView.swift`
- Modify: `MusclePetApp.swift`
- Test: `App/MusclePetTests/OnboardingModelTests.swift`, `App/MusclePetUITests/OnboardingUITests.swift`

**Interfaces:**
- Produces:
  - `enum OnboardingStep: Int, CaseIterable { case welcome, name, palm, start }`
  - `@MainActor @Observable final class OnboardingModel`:
    - `init(store:)`
    - `var step`, `var name: String` (из профиля)
    - `var canContinue: Bool` — на шаге имени: имя валидно
    - `func next()` — на шаге имени сохраняет имя через `store.setName`
    - `func finish()` → `store.completeOnboarding()`
  - `struct RootView: View` — знакомство, пока `!store.onboardingDone`, иначе `HomeView`.
  - `struct PalmGuideView: View` — картинка `palm-guide` и подпись «Порция белка размером с твою ладонь: кусок мяса, рыбы, творога или три яйца». Используется и в знакомстве, и в настройках.
- **Тексты шагов (дизайн §6.1):**
  1. Малыш-бобёр и «Привет! Это твой бобёр. Он растёт, когда ты ешь белок».
  2. «Как зовут твоего бобра?» и поле с «Бобби».
  3. `PalmGuideView`.
  4. «Начнём с 2 ладоней в день. Бобёр растёт — растёт и норма». Кнопка «Начать».
- **Идентификаторы:** `onboardingNext`, `onboardingName`, `onboardingStart`.

- [ ] **Step 1: Падающие тесты:**
  - модель: `walksAllSteps`, `nameStepBlocksEmptyName`, `nameSavedOnNext`, `finishMarksDone`;
  - `interruptedOnboardingResumes` (Review Focus 4): имя сохранено, `completeOnboarding` не вызван → новая модель начинает с `welcome`, `name` — сохранённое, профиль один;
  - UI `testFirstLaunchOnboarding`: `-resetData` → 4 шага → имя «Пончик» → главный экран, HUD «Пончик · 0»; снимок каждого шага. Существующие UI-тесты получают `-skipOnboarding`.
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.**
- [ ] **Step 4: Убедиться, что проходят;** осмотреть снимки шагов на увеличении, включая iPhone SE.
- [ ] **Step 5: Commit** — `feat(app): onboarding with the beaver, name and palm guide`

---

### Task 5: Календарь дней силы

**Files:**
- Create: `Calendar/CalendarMonth.swift`, `Calendar/CalendarView.swift`
- Modify: `Home/HomeView.swift` (иконка календаря становится кнопкой)
- Test: `App/MusclePetTests/CalendarMonthTests.swift`, `App/MusclePetUITests/CalendarUITests.swift`

**Interfaces:**
- Produces:
  - `enum DayMark: Equatable { case strength, partial, empty, future }`
  - `struct CalendarCell: Equatable { let day: DayKey?; let mark: DayMark; let isToday: Bool }` — `day == nil` у пустых ячеек до первого числа
  - `enum CalendarMonth { static func cells(year: Int, month: Int, firstWeekday: Int, today: DayKey, days: [DayKey: DayLog]) -> [CalendarCell] }`. Отметки:
    - `palms >= goal` → `.strength`;
    - `0 < palms < goal` → `.partial`;
    - `palms == 0` или записи нет → `.empty`;
    - день позже `today` → `.future`.
  - `CalendarView` — месяц со стрелками назад и вперёд; вперёд нельзя дальше текущего месяца. Заголовок — «Декабрь 2026» по локали. Дни силы — иконка `icon-strength-day`, частичные — полупрозрачная точка, сегодня — обведено. Идентификатор ячейки — `day-yyyymmdd`, в `accessibilityValue`: «день силы», «есть записи», «пусто».

- [ ] **Step 1: Падающие тесты:**
  - `marksByPalms` — четыре вида отметок;
  - `leadingBlanksMondayFirst` — декабрь 2026 начинается со вторника → при `firstWeekday = 2` одна пустая ячейка;
  - `todayBeforeBoundary` (Review Focus 5) — `today` = 2 декабря (в 03:00 третьего) → ячейка 3 декабря `.future`, а не сегодня;
  - `dstMonthHasAllDays` — март 2026: ровно 31 ячейка с днями;
  - `zeroPalmDayIsEmpty` — запись дня с нормой и 0 ладоней → `.empty`;
  - UI `testCalendarShowsStrengthDays`: `-seedStrengthDays 3` → календарь → у трёх дней value «день силы», снимок.
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.**
- [ ] **Step 4: Убедиться, что проходят;** осмотреть снимок на увеличении.
- [ ] **Step 5: Commit** — `feat(app): calendar of strength days`

---

### Task 6: Настройки

**Files:**
- Create: `Settings/SettingsModel.swift`, `Settings/SettingsView.swift`
- Modify: `Home/HomeView.swift` (плашка с именем открывает настройки)
- Test: `App/MusclePetTests/SettingsModelTests.swift`, `App/MusclePetUITests/SettingsUITests.swift`

**Interfaces:**
- Produces:
  - `@MainActor @Observable final class SettingsModel`:
    - `init(store:defaults: UserDefaults = .standard)`
    - `var name: String`, `func saveName()` — через `store.setName`
    - `var canEditGoal: Bool` — только взрослый
    - `var goal: Int`, `func changeGoal(by delta: Int)` — в пределах 2…6, через `store.setManualGoal`
    - `var hapticsEnabled: Bool` — ключ `hapticsEnabled` в `UserDefaults`, по умолчанию `true`
  - `SettingsView`:
    - секции «Бобёр» (имя), «Норма» (степпер или «Откроется, когда бобёр вырастет»), «Отклик» (хаптики), «Подсказки» («Что такое ладонь»);
    - напоминания — в плане 4, здесь их нет;
    - идентификаторы: `settingsName`, `settingsGoalUp`, `settingsHaptics`.
  - Хаптик в `PalmPanel` срабатывает на `logCount` и только при `hapticsEnabled`.

- [ ] **Step 1: Падающие тесты:**
  - `goalLockedBeforeAdult`;
  - `goalStepsWithinRange` — взрослый: 4 → 5 → 6 → 6; 2 → 2;
  - `emptyNameKeepsOld`;
  - `hapticsDefaultOn`;
  - UI `testRenameInSettings`: тап по плашке с именем → «Пончик» → назад → HUD «Пончик · 0».
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.**
- [ ] **Step 4: Убедиться, что проходят.**
- [ ] **Step 5: Commit** — `feat(app): settings with name, goal, haptics and palm guide`

---

### Task 7: Доработки главного экрана и доступность

**Files:**
- Modify: `Home/HomeView.swift`, `Home/PalmPanel.swift`, `Pet/PetView.swift`
- Create: `Pet/PetDescription.swift`
- Test: `App/MusclePetTests/PetDescriptionTests.swift`, `App/MusclePetUITests/HomeUITests.swift`

**Interfaces:**
- Produces: `enum PetDescription { static func accessibilityLabel(name: String, stage: Stage, mood: Mood) -> String }`. Например: «Бобби, подросток, радуется», «Бобби, малыш, скучает» — для грустного без слова «грустный» **[моё]**.
- Требования (дизайн §6.2, заметки ревью):
  - **Полёт ладони.** По «+ ладонь» иконка ладони летит из панели к бобру и исчезает (0,5 с), потом бобёр ест.
  - **Норма набрана.** Ряд ладоней коротко празднично подсвечивается: тёплое свечение и лёгкое увеличение.
  - **Граница дня.** `.task(id: model.today)` ждёт до `nextDayBoundary()` и вызывает `onAppear()`.
  - **VoiceOver.** У бобра — `PetDescription.accessibilityLabel`. Ряд ладоней скрыт от VoiceOver, счётчик озвучивается один раз. У панели есть действие доступности «Отменить последнюю ладонь», если `canUndo`.
  - **«Уменьшить движение» на ходу.** `PetView` следит за `accessibilityReduceMotion` и останавливает или включает «дыхание».
  - **Ничего не мешает:** полёт и подсветка не мешают нажатиям и не сдвигают раскладку.

- [ ] **Step 1: Падающие тесты:**
  - `labelsForAllStagesAndMoods` — 12 подписей, грустный → «скучает»;
  - UI: в `testLogUndoYesterdayAndRelaunch` добавить проверку, что у `beaver` подпись содержит «малыш», а у панели есть действие «Отменить последнюю ладонь».
- [ ] **Step 2: Убедиться, что падают.**
- [ ] **Step 3: Реализовать.**
- [ ] **Step 4: Убедиться, что проходят.** Снимки главного экрана после записи и при набранной норме — осмотр на увеличении.
- [ ] **Step 5: Commit** — `feat(app): palm flight, goal glow, day boundary refresh, accessibility`

## Что этот план сознательно не делает

- **Напоминания, разрешение на уведомления после первой ладони, виджет, App Group, аналитика, иконка приложения, `VersionedSchema`, версии в Info.plist** — план 4.
- **Кеш `days()`** — план 4: до TestFlight истории мало, а кеш легко сломать вместе с границами дня.
