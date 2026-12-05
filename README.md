# Dock widget for Pock — enhanced

> **EN:** Enhanced Dock widget for [Pock](https://pock.app): hide chosen apps from the Touch Bar dock by bundle id (defaults to Google Chrome), real unread badges from the macOS Dock via the Accessibility API, and a long-press context menu (Quit / Force Quit / Show all windows). Derived from [pock/dock-widget](https://github.com/pock/dock-widget) by Pierluigi Galdi — upstream has no LICENSE file, so all upstream credits remain (see [Attribution](#атрибуция)). Badges & App Expose require the Accessibility permission for Pock.

Расширенная версия штатного Dock-виджета [Pock](https://pock.app) — производная работа от [pock/dock-widget](https://github.com/pock/dock-widget).

## Что добавлено относительно апстрима

- **Скрытие приложений по bundle id** — по умолчанию из виджета скрыт Google Chrome (`com.google.Chrome`). Ключ: `excludedBundleIdentifiers` домена `com.pigigaldi.pock.Dock`; менять можно на лету (`defaults write` подхватывается без перезапуска Pock);
- **Бейджи непрочитанных** — настоящие цифры-бейджи берутся из настоящего Dock через Accessibility API. Ключ: `showBadgeValue`; цифра рисуется красным;
- **Программное меню долгого нажатия** — Quit / Force Quit (красным) / Show all windows для выбранного приложения;
- **rebuild-install.sh** — пересборка и установка одной командой: меняется только `Contents/MacOS/Dock` в уже установленном бандле, остальное остаётся нетронутым.

## Требуется разрешение

Бейджи непрочитанных и кнопка **Show all windows** читают данные через Accessibility API (системный доступ). Для Pock должно быть включено разрешение: **Системные настройки → Конфиденциальность и безопасность → Универсальный доступ → Pock (вкл)**. Без него бейджи не отображаются и «Show all windows» не работает (остальное меню — работает). Если Pock переподписывался/обновлялся — выключите и включите переключатель заново.

## Как выглядит

Оффскрин-рендер виджет-вью в масштабе 2× (иконки — системные приложения, имена нейтральные; в живом Pock кнопки меню цветные).

| Полоса с бейджем | Меню долгого нажатия |
|---|---|
| ![Полоса Dock с бейджем Telegram](docs/screenshots/dock-badge.png) | ![Меню долгого нажатия](docs/screenshots/dock-menu.png) |

## Установка

### Из исходников

Требования: macOS с Touch Bar, установленный [Pock](https://pock.app) 0.9+ (его бандл `Dock.pock` даёт рантайм-фреймворки), Xcode Command Line Tools и git.

```bash
./rebuild-install.sh
```

При первом запуске скрипт скачивает исходники [PockKit](https://github.com/pock/pockkit) и [TinyConstraints](https://github.com/roberthein/TinyConstraints) (оба MIT) и собирает из них модули импорта, затем собирает бинарник `Dock` и заменяет им `Contents/MacOS/Dock` в установленном бандле. Только компиляция без установки: `NO_INSTALL=1 ./rebuild-install.sh`.

### Настройки

```bash
# какие приложения скрыть (bundle id, массив)
defaults write com.pigigaldi.pock.Dock excludedBundleIdentifiers -array com.google.Chrome

# бейджи непрочитанных (по умолчанию включены)
defaults write com.pigigaldi.pock.Dock showBadgeValue -bool true
```

## Атрибуция

- Апстрим: [pock/dock-widget](https://github.com/pock/dock-widget) — Dock widget for Pock, © Pierluigi Galdi. У апстрима **нет файла LICENSE**; эта публикация — производная работа, все права оригинального автора сохраняются.
- [Pock](https://github.com/pock/pock) и [PockKit](https://github.com/pock/pockkit) — © Pierluigi Galdi, MIT.
- [TinyConstraints](https://github.com/roberthein/TinyConstraints) — © Robert-Hein Hooijmans, MIT.
