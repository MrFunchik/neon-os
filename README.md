# NEON OS v1.7

Консольная мини-ОС и сборник неоновых мини-игр для Windows, написанные на открытых `.bat` + PowerShell скриптах.

Console mini-OS and a collection of neon mini-games for Windows built with open-source `.bat` + PowerShell scripts.

Страница проекта и скачивание на itch.io / Download page on itch.io: [NEON OS v1.7 on itch.io](https://mr-funchik.itch.io/neon-os)

## Что внутри / What's inside

- **Оболочка `NEON OS v1.7`** (`mini_os.bat`): рабочий стол, часы в реальном времени, смена языка (`RU / EN`), темы оформления, встроенные анимированные обои и поддержка своих `.png / .jpg / .bmp` (`[W]`), скрытие рамки (`[H]`), просмотр фото и запуск видео (`[V]`).
- **Мини-игры / Mini-games**:
  1. `pong.bat` / `pong_en.bat` — **NEON PONG**
  2. `night_forest.bat` / `night_forest_en.bat` — **НОЧНОЙ ЛЕС / NIGHT FOREST**
  3. `snake.bat` — **NEON SNAKE**
  4. `doom.bat` — **NEON DOOM**
  5. `breakout.bat` — **NEON BREAKOUT** (3 уровня, мультиболл, сохранение рекорда и фона)

## Запуск / How to run

1. Скачайте все `.bat`-файлы в одну папку (или архив из раздела **Releases**).
2. Запустите `mini_os.bat` двойным кликом (или любую мини-игру отдельно).
3. Пользовательские данные (язык, рекорды, выбранные обои и медиа) хранятся в папке `Документы` (`NEON_OS_Notes`, `NEON_OS_Walls`, `NEON_OS_Media`).

## Прозрачность кода / Why antivirus tools may warn

Весь исходный код полностью открыт — любой `.bat` можно открыть обычным Блокнотом и проверить до запуска. Некоторые сканеры реагируют на стандартные команды оформления консоли:

- `-ExecutionPolicy Bypass` в шапке `.bat` позволяет Windows выполнить PowerShell-часть этого же файла.
- `Add-Type` подключает функции Windows (`GetConsoleWindow`, `SetConsoleMode`, `ShowWindow`) для отключения выделения мышкой (QuickEdit) и разворачивания окна. PowerShell компилирует `Add-Type` во временную `.dll` через штатный `csc.exe`.
- Сетевых обращений, загрузки файлов и автозагрузки в проекте нет.
