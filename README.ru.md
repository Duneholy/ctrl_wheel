# [![CtrlWheel — One shortcut, four ways to paste](assets/banner.svg)](#скачать)

<p align="center">
  <b>Нажмите для обычной вставки. Удерживайте, чтобы выбрать формат или текст из истории.</b><br>
  CtrlWheel для macOS, Windows и Linux написан на <a href="https://github.com/anomalyco/blood">Blood</a>.<br>
  Каждая из трёх сборок весит <b>меньше 2 МБ</b>.
</p>

<p align="center">
  <a href="LICENSE"><img alt="Лицензия MIT" src="https://img.shields.io/badge/license-MIT-555555?style=flat-square"></a>
  <a href="#скачать"><img alt="macOS, Windows и Linux" src="https://img.shields.io/badge/platforms-macOS%20%C2%B7%20Windows%20%C2%B7%20Linux-555555?style=flat-square"></a>
  <a href="https://blood-lang.org/"><img alt="Написано на Blood" src="https://img.shields.io/badge/written_in-Blood-c80035?style=flat-square"></a>
</p>

<p align="center"><a href="README.md" lang="en">English</a> · <b>Русский</b></p>

<p align="center">
  <img src="docs/screenshots/ctrlwheel.gif" alt="CtrlWheel в MDHero на macOS. Удерживая ⌘V, пользователь вставляет CSV как таблицу, превращает три строки в маркированный список и выбирает заметку из истории буфера обмена." width="100%" />
</p>

## Скачать

| Платформа | CtrlWheel 1.6.1 | Размер загрузки |
| --- | --- | ---: |
| macOS 15 и новее · Apple Silicon и Intel | [Универсальный DMG](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.6.1/CtrlWheel-1.6.1.dmg) | ≈1,8 МБ |
| Windows 10 и 11 · x64 | [CtrlWheel.exe](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.6.1/CtrlWheel.exe) | ≈1,3 МБ |
| Linux · x64 · X11 | [Архив для Linux](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.6.1/CtrlWheel-1.6.1-linux.tar.gz) | ≈0,6 МБ |

[Что нового в релизе](https://github.com/Duneholy/ctrl_wheel/releases/tag/v1.6.1) · [Контрольные суммы SHA-256](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.6.1/SHA256SUMS.txt)

В версии 1.6.1 быстрее строится превью и преобразуются в таблицу большие фрагменты текста. Поддерживаются переносы строк внутри полей CSV в кавычках.

## Как пользоваться

Скопируйте несколько строк. Удерживайте **⌘V** на Mac или **Ctrl+V** в Windows и Linux примерно 300 мс. Наведите курсор на **As a list** и отпустите **V**. Каждая строка превратится в пункт списка. Короткое нажатие вставит текст как обычно. **Esc** закроет колесо без вставки.

| Сектор | Что вставится |
| --- | --- |
| Plain text | Текст без оформления и активных ссылок. |
| As a list | По одному пункту на каждую непустую строку. CtrlWheel сначала уберёт старые маркеры списка. |
| As a table | Таблица из текста с табуляцией, CSV, Markdown или столбцов, разделённых несколькими пробелами. |
| Recent | Один из десяти последних неповторяющихся фрагментов текста. Самые свежие находятся сверху. Наведите курсор на строку и отпустите V. |

На Mac и в Windows можно нажать на сектор мышью, пока клавиши зажаты. На Mac кнопка **Paste** в центре вставит содержимое с исходным форматированием. В Windows и Linux отпускание V в центре отменяет вставку.

Нажмите на значок в строке меню или в трее, чтобы выбрать сектора и цвет выделения. Время удержания меняется в **Hold for**. На Mac **Wheel opacity** меняет непрозрачность стекла и цветной обводки. Если под колесом хватает места, подсказка появится снизу.

## Установка

### macOS

1. Закройте предыдущую версию. Откройте DMG и перетащите **CtrlWheel** в «Программы». Если нужна резервная копия старой версии, воспользуйтесь установщиком **Install CtrlWheel.command**.
2. Запустите **CtrlWheel** из «Программ». В строке меню появится значок с тремя точками. Публичная сборка имеет подпись ad hoc и не проходила нотариальную проверку Apple. Если macOS блокирует первый запуск, см. [инструкцию Apple по открытию загруженных приложений](https://support.apple.com/ru-ru/102445).
3. Нажмите **Continue** и разрешите CtrlWheel доступ в разделе **Универсальный доступ** (в некоторых версиях macOS — **Управление устройством и доступ к данным**). Если появится запрос на **Мониторинг ввода**, разрешите его. Когда права выданы, в меню появится **Keyboard hook: on**. Если macOS предложит перезапустить приложение, согласитесь.
4. Выберите **Match Active Window**, чтобы колесо подстраивалось под активное окно. Для этого macOS запросит разрешение на запись экрана. Вариант **Use System Theme** позволяет пользоваться всеми функциями вставки без этого разрешения.
5. Если macOS запросит доступ к буферу обмена, разрешите его для форматирования текста и работы истории.

Вернуться к настройке можно через **Permissions → Set up permissions…**. Пункт **Match active window…** меняет способ выбора темы. Если после обновления сочетание клавиш перестало работать, добавьте `/Applications/CtrlWheel.app` заново в разделах доступа и выберите **Retry keyboard hook**. **Launch at startup** открывает настройки объектов входа.

### Windows

Сохраните `CtrlWheel.exe` в удобной папке и дважды нажмите на файл. Значок появится в системном трее. При первом запуске приложение добавит себя в автозагрузку. Отключить её можно в меню **Start with Windows**.

Если Windows сообщает, что не найден `VCRUNTIME140.dll`, установите [Microsoft Visual C++ Redistributable (x64)](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist?view=msvc-170).

### Linux

Для работы нужен сеанс X11. В XWayland сочетание клавиш работает только в приложениях X11. Для меню в трее нужна панель с поддержкой XEmbed. В Ubuntu 24.04 выполните команды в папке загрузки.

```sh
sudo apt install libgtk-3-0t64 libxtst6
tar -xzf CtrlWheel-1.6.1-linux.tar.gz
cd CtrlWheel-1.6.1-linux
./CtrlWheel
```

Оставьте `ctrlwheel.png` рядом с исполняемым файлом. Если готовая сборка несовместима с вашим дистрибутивом, воспользуйтесь инструкцией по сборке ниже.

## Скриншоты

На Mac у всех секторов, центральной кнопки и подсказки одна тема. Например, на тёмном сайте колесо будет тёмным, даже если у браузера светлая панель. На рабочем столе используется тема macOS. Данные в примерах вымышлены.

<p align="center">
  <img src="docs/screenshots/macos-table.png" alt="Светлая тема и предпросмотр таблицы из CSV" width="47%" />
  <img src="docs/screenshots/macos-recent.png" alt="Тёмная тема и выбор второй записи в истории" width="47%" />
</p>

## Конфиденциальность и настройки

CtrlWheel обрабатывает содержимое буфера обмена на компьютере. История хранится в памяти и очищается при выходе. Версия для Mac пропускает данные, помеченные как скрытые или временные. После вставки с изменённым форматированием она восстанавливает прежнее содержимое буфера, если вы ещё не скопировали что-то новое.

Если включён **Match Active Window**, при открытии колеса CtrlWheel запрашивает у macOS миниатюру активного окна размером 48 × 32 пикселя. Приложение определяет, каких участков больше, светлых или тёмных, и сразу освобождает изображение. Оно не сохраняется и не отправляется по сети. Если окно недоступно, используется тема macOS.

| Платформа | Файл настроек |
| --- | --- |
| macOS | `~/Library/Application Support/CtrlWheel/settings.json` |
| Windows | `%APPDATA%\CtrlWheel\settings.json` |
| Linux | `~/.config/CtrlWheel/settings.json` |

## Сборка из исходников

Для всех трёх платформ нужен [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26). У приложений [общая точка входа](main.blood). На Blood написаны обработка сочетаний клавиш, преобразование текста, история, настройки, логика меню и [геометрия колеса](wheel.blood). Ядро также [проверяет изменения буфера](clipboard.blood) на macOS и Windows и [рисует фон и текст колеса](raster.blood) на Windows. Системные адаптеры связывают ядро с [AppKit](mac/), [Win32](windows/) и [GTK 3 с X11](linux/). На Linux о смене владельца буфера сообщает GTK.

После загрузки зависимостей команда `blood --frozen bench` измеряет время подготовки превью, преобразования CSV и формирования HTML и RTF для Windows. [Бенчмарки](bench.blood) используют тестовые данные по 5 000 строк и не читают ваш буфер обмена.

### Сборка для macOS

Понадобятся Mac с Apple Silicon и Xcode Command Line Tools с macOS SDK 26 или новее.

```sh
blood pkg fetch
blood --frozen test --engine native
blood --frozen check
blood --frozen lint
mac/build.sh
dist/CtrlWheel.app/Contents/MacOS/CtrlWheel --smoke-test
mac/dmg.sh
```

Проверка приложения выполняется в графическом сеансе с отдельным тестовым буфером обмена. Для сборки только под текущий процессор используйте `mac/build.sh --dev`. В `CODESIGN_IDENTITY` можно указать существующий сертификат для постоянной локальной подписи.

### Сборка для Windows

Откройте консоль разработчика Visual Studio для x64. Понадобятся Windows SDK и LLVM в PATH.

```powershell
blood pkg fetch
blood --frozen test --engine native
blood --frozen check
blood --frozen lint
blood --frozen build --release -o CtrlWheel.exe
Start-Process .\CtrlWheel.exe -ArgumentList '--smoke-test' -Wait -PassThru
```

### Сборка для Linux

Скрипт собирает адаптер GTK, запускает тесты Blood и создаёт архив приложения в `dist/`.

```sh
sudo apt install build-essential clang pkg-config libgtk-3-dev libxtst-dev
blood pkg fetch
linux/build.sh
dist/CtrlWheel-1.6.1-linux/CtrlWheel --smoke-test
```

[MIT](LICENSE) © 2027 Yury Mikhno
