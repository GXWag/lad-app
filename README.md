# Лад

Учёт денег и задач в одном приложении. Android + Windows, локальная база, синхронизация через облачный диск с end-to-end шифрованием.

> `design_preview.html` — это только HTML-превью для обсуждения дизайна. Само приложение — нативный Flutter-клиент, не сайт и не WebView.

## Почему это нативное приложение

- UI написан на Flutter и компилируется в нативный код Dart AOT.
- На Android работает Flutter engine внутри обычного Android-приложения; APK ставится как обычная программа.
- На Windows работает нативный C++ runner + Flutter engine. Это `.exe`, который открывает собственное окно, использует нативные файлы/сеть и не поднимает локальный веб-сервер.
- В проекте нет Electron, WebView, Tauri-обёртки или PWA. HTML-файл в корне — только макет для просмотра скриншотов.

## Что уже готово

- Тема **Cozy Glass**: тёплые clay-поверхности, стеклянный баланс, пастельные акценты, Manrope, 3D-иконки Fluent.
- Главный экран: баланс, доход/расход, статистика, «Фокус дня», ближайшие платежи, последние операции, нижний док.
- Android release APK и Windows-сборка (после установки компонентов Visual Studio).
- Golden-тесты для проверки визуальных регрессий.

## Структура

```
lib/
  theme/                 цвета, градиенты, тени, типографика
  widgets/               стекло, clay-карточки, кольцо прогресса, док
  features/dashboard/    главный экран и его блоки
assets/
  fonts/                 Manrope (Regular..ExtraBold)
  icons/                 Fluent Emoji 3D
test/
  goldens/               эталонные скриншоты
  dashboard_golden_test.dart
```

## Сборка

```powershell
flutter pub get
flutter analyze
flutter test

# Android
flutter build apk --release

# Windows (нужен Visual Studio 2022 с workload "Desktop development with C++")
flutter build windows --release
```

## Дальше

1. Экраны «Деньги» и «Задачи», быстрый ввод.
2. Локальная SQLite/Drift, реальные данные.
3. Синхронизация Mail.ru Cloud через WebDAV: зашифрованные append-only журналы, field-level merge.
4. E2EE: XChaCha20-Poly1305, ключ из парольной фразы, recovery-kit.
5. ПК-layout: сайдбар и три колонки, а не растянутый телефон.
