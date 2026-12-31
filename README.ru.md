# [![CtrlWheel — One shortcut, four ways to paste](assets/banner.svg)](#скачать)

<p align="center">
  <b>Нажмите для обычной вставки. Удерживайте, чтобы выбрать формат или текст из истории.</b><br>
  Версия CtrlWheel для macOS написана на <a href="https://github.com/anomalyco/blood">Blood</a> и использует системные элементы AppKit.<br>
  Всего <b>1,72 МБ</b> для загрузки и <b>2,62 МБ</b> после установки. Одна сборка для Apple Silicon и Intel.
</p>

<p align="center">
  <a href="LICENSE"><img alt="Лицензия MIT" src="https://img.shields.io/badge/license-MIT-555555?style=flat-square"></a>
  <a href="#скачать"><img alt="macOS, Windows и Linux" src="https://img.shields.io/badge/platforms-macOS%20%C2%B7%20Windows%20%C2%B7%20Linux-555555?style=flat-square"></a>
  <a href="https://blood-lang.org/"><img alt="Версия для macOS написана на Blood" src="https://img.shields.io/badge/macOS-Blood-c80035?style=flat-square"></a>
</p>

<p align="center"><a href="README.md" lang="en">English</a> · <b>Русский</b></p>

## Скачать

| Платформа | CtrlWheel 1.4.0 | Размер загрузки |
| --- | --- | ---: |
| macOS 15 и новее · Apple Silicon и Intel | [Универсальный DMG](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.4.0/CtrlWheel-1.4.0.dmg) | 1,72 МБ |
| Windows 10 и 11 · x64 | [CtrlWheel.exe](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.4.0/CtrlWheel.exe) | 75,86 МБ |
| Linux · X11 | [Архив для Linux](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.4.0/CtrlWheel-1.4.0-linux.tar.gz) | 13,38 КБ |

[Что нового в релизе](https://github.com/Duneholy/ctrl_wheel/releases/tag/v1.4.0) · [Контрольные суммы SHA-256](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.4.0/SHA256SUMS.txt)

В сборку для Windows уже входит .NET. В архиве для Linux лежат приложение и скрипт запуска. Пакеты Python скрипт установит отдельно.

## Как пользоваться

Скопируйте несколько строк. Удерживайте **⌘V** на Mac или **Ctrl+V** в Windows и Linux примерно 300 мс. Наведите курсор на **As a list** и отпустите **V**. Каждая строка превратится в пункт списка. Короткое нажатие вставит текст как обычно. **Esc** закроет колесо без вставки.

<p align="center">
  <img src="docs/screenshots/ctrlwheel_gif.gif" alt="Выбор формата вставки в CtrlWheel" width="520" />
</p>

| Сектор | Что вставится |
| --- | --- |
| Plain text | Текст без оформления и активных ссылок. |
| As a list | По одному пункту на каждую непустую строку. CtrlWheel сначала уберёт старые маркеры списка. |
| As a table | Таблица из данных, разделённых табуляцией, запятыми или несколькими пробелами. На Mac и Windows можно вставлять и таблицы Markdown. |
| Recent | Один из десяти последних неповторяющихся фрагментов текста. Самые свежие находятся сверху. Наведите курсор на строку и отпустите V. |

На Mac можно нажать на сектор мышью, пока клавиши зажаты. Кнопка **Paste** в центре вставит содержимое с исходным форматированием. На Windows и Linux отпускание V в центре отменяет вставку.

Нажмите на значок в строке меню или в трее, чтобы выбрать сектора, цвет и прозрачность. На Mac и Windows в пункте **Hold for** можно изменить время удержания клавиш.

## Установка

### macOS

1. Закройте предыдущую версию. Откройте DMG и перетащите **CtrlWheel** в «Программы». Если нужна резервная копия старой версии, воспользуйтесь установщиком **Install CtrlWheel.command**.
2. Запустите **CtrlWheel** из «Программ». В строке меню появится значок с тремя точками. Публичная сборка имеет подпись ad hoc и не проходила нотариальную проверку Apple.
3. Откройте **Системные настройки → Конфиденциальность и безопасность**. Разрешите CtrlWheel доступ в разделах **Управление устройством и доступ к данным** (в некоторых версиях macOS — **Универсальный доступ**) и **Мониторинг ввода**. В меню CtrlWheel выберите **Permissions → Retry keyboard hook**.

Если после обновления сочетание клавиш перестало работать, удалите старые записи из обоих разделов и добавьте `/Applications/CtrlWheel.app` заново. Пункт **Permissions → Launch at startup** открывает настройки объектов входа.

### Windows

Сохраните `CtrlWheel.exe` в удобной папке и дважды нажмите на файл. Значок появится в системном трее. При первом запуске приложение добавит себя в автозагрузку. Отключить её можно в меню **Start with Windows**.

### Linux

Для работы нужен сеанс X11. В XWayland сочетание клавиш сработает только в приложениях, где его получает X11. Для Debian и Ubuntu выполните команды в папке загрузки.

```sh
sudo apt install python3 python3-tk python3-venv xclip
tar -xzf CtrlWheel-1.4.0-linux.tar.gz
cd CtrlWheel-1.4.0-linux
bash linux/run.sh
```

Скрипт создаст виртуальное окружение в `$XDG_CACHE_HOME/CtrlWheel/venv` или `~/.cache/CtrlWheel/venv`.

## Скриншоты

На скриншотах показана предыдущая версия для Mac. В версии 1.4 палитра и ползунок прозрачности используют системные элементы macOS.

<p align="center">
  <img src="docs/screenshots/macos-wheel.png" alt="Выбран режим списка, под колесом виден результат вставки" width="329" />
</p>

<p align="center">
  <img src="docs/screenshots/macos-recent.png" alt="История буфера обмена, свежие фрагменты сверху" width="471" />
</p>

<p align="center">
  <img src="docs/screenshots/macos-color.png" alt="Выбор цвета сектора" width="360" />
  <img src="docs/screenshots/macos-transparency.png" alt="Настройка прозрачности колеса" width="360" />
</p>

## Конфиденциальность и настройки

CtrlWheel обрабатывает содержимое буфера обмена на компьютере. История хранится в памяти и очищается при выходе. Версия для Mac пропускает данные, помеченные как скрытые или временные. После вставки с изменённым форматированием она восстанавливает прежнее содержимое буфера, если вы ещё не скопировали что-то новое.

| Платформа | Файл настроек |
| --- | --- |
| macOS | `~/Library/Application Support/CtrlWheel/settings.json` |
| Windows | `%APPDATA%\CtrlWheel\settings.json` |
| Linux | `~/.config/CtrlWheel/settings.json` |

## Сборка из исходников

**macOS.** На Blood написаны обработка сочетаний клавиш, преобразование текста, история, логика меню и расположение секторов. [Код на Objective-C](mac/) связывает их с AppKit, Core Graphics и буфером обмена. Для сборки нужен Mac с Apple Silicon, [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) и Xcode Command Line Tools с macOS SDK 26 или новее.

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

**Windows.** Версия написана на [C# с WPF](src/CtrlWheel/). В Windows с установленным .NET 10 SDK выполните `dotnet publish src/CtrlWheel/CtrlWheel.csproj -c Release -o dist/windows`.

**Linux.** Версия написана на [Python с Tk](linux/). Установите перечисленные выше зависимости и выполните `bash linux/run.sh` в корневой папке репозитория.

[MIT](LICENSE) © 2026 Yury Mikhno
