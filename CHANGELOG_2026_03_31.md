# Оновлення: Голосовий Режим, Єдина Валідація та Архітектурне Прибирання

## Додано
- **Голосовий режим тренування**: додано `TrainingDirection` з режимами `hearing` та `speaking`. У режимі `speaking` на екрані показується числовий prompt, а відповідь можна дати голосом або ввести цифрами.
- **Розпізнавання мовлення**: додано `VoiceRecognitionService` для запису з мікрофона та перетворення німецької мови в текст.
- **Контекстний словник для ASR**: додано `GermanSpeechContextVocabulary`, щоб покращити підказки для розпізнавання чисел, часу та дат.
- **Окремий валідатор відповідей**: додано `AnswerValidator`, який централізує перевірку відповідей користувача й прибирає бізнес-логіку з `TrainingViewModel`.
- **Централізоване керування аудіосесією**: додано `AudioSessionCoordinator`, щоб TTS і запис з мікрофона більше не конфліктували через незалежне перемикання `AVAudioSession`.
- **Протоколи для DI**: додано `TrainingDependencies.swift` з протоколами `NumberGenerating`, `SpeechSynthesizing`, `VoiceRecognizing` та `AudioSessionCoordinating`.
- **Нові unit-тести**:
  - `AnswerValidatorTests`
  - `TrainingViewModelTests`
  - розширені `TimeValidationTests`
  - розширені `GermanAnswerMatcherTests`

## Покращено
- **Єдине правило перевірки часу**: `GeneratedItem` тепер зберігає `timeStyle`, а typed і voice validation використовують одне канонічне правило.
- **Коректна семантика formal/informal часу**:
  - formal `19:45` більше не приймає `07:45`
  - informal `viertel vor acht` приймає еквівалентний 12-годинний запис
- **Edge-case покриття для часу**: додано перевірки для `00:00`, `12:00`, `01:00`, а також для варіантів на кшталт `7:45`.
- **TrainingViewModel став тоншим**: модель тепер відповідає переважно за стан сесії, а не за правила валідації.
- **Dependency injection**: `TrainingViewModel` більше не створює жорстко `NumberGenerator`, `SpeechService` або `VoiceRecognitionService`.
- **Стабільніший життєвий цикл SwiftUI state**: `TrainingWrapperView` тепер володіє `StateObject` для `viewModel` і `voiceRecognition`, а `TrainingView` лише спостерігає за ними.

## Прибрано
- **Word input flow**: текстове поле для відповіді словами повністю прибрано з активної логіки, UI та validator-а. Якщо повертати його пізніше, то вже як окремо спроєктований і консистентний сценарій.
- **Дублювання AppStorage по в’ю**: налаштування `tasksPerSession` і `trainingDirection` винесено в `SettingsManager` як єдине джерело правди.

## Оновлено
- **SettingsManager**: із майже порожнього класу перетворений на реальний шар налаштувань.
- **SettingsView**: тепер працює через `SettingsManager`, а опис режиму `speaking` приведено у відповідність до фактичної поведінки додатка.
- **HomeView / TrainingWrapperView**: оновлено створення сесії тренування через новий settings layer та DI.
- **Xcode project**: нові файли додано в `Zahlen.xcodeproj/project.pbxproj`, щоб вони збиралися в app/test target-ах.

## Перевірено
- **Unit-тести в Xcode**: пройшли успішно.
- **Запуск на телефоні**: додаток запускається; повну польову перевірку голосового режиму заплановано окремо на пристрої.
