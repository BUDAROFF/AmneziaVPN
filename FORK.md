# AmneziaVPN — сборка BUDAROFF

Форк официального клиента [AmneziaVPN](https://github.com/amnezia-vpn/amnezia-client) для тех, кто держит **собственные серверы** и работает по протоколу **AmneziaWG 3.1**. Здесь сделано то, о чём пользователи давно просят в issues и чатах: подключаться и переключаться в один клик, править раздельное туннелирование без отключения VPN, по-настоящему блокировать интернет без VPN и видеть состояние соединения и скорость прямо в окне.

Основа — официальный код `dev` на коммите `4f0fa34` (версия 5.1.1.11). Протокол, установка серверов по SSH, шифрование и хранение ключей не тронуты: изменён только интерфейс клиента, логика подключения и сборка. Проверено на macOS (Apple Silicon).

*English summary: a fork of the official AmneziaVPN client for self-hosted AmneziaWG servers. It adds a toggle-per-server home screen, one-click server switching, live split-tunneling updates without disconnecting, a real strict kill switch that blocks traffic when the VPN is turned off manually, a kill switch toggle on the home screen, and a status bar with a connection "traffic light" and live up/down speed. Build fixes allow an unsigned local macOS build.*

---

## Что изменено

### 1. Главный экран — список серверов с переключателями

Вместо большой круглой кнопки и выдвижной шторки — обычный список ваших серверов, как в OpenVPN Connect:

- у каждого сервера в строке **ползунок подключения** и **шестерёнка настроек**;
- нажатие на саму строку ничего не делает — случайно подключиться или переключиться нельзя;
- под именем сервера видно состояние («Подключение…», «Подключено») и версию протокола;
- убраны рекламный баннер, выбор протоколов Premium и лишние экраны.

### 2. Переключение сервера одним действием

Раньше: «Отключить» → выбрать другой сервер → «Подключить». Официальный клиент вообще запрещал менять сервер при активном соединении.

Теперь: включаете ползунок у другого сервера — клиент сам отключается от текущего и подключается к выбранному.

### 3. Раздельное туннелирование без отключения VPN

Раньше страница раздельного туннелирования блокировалась при активном соединении: чтобы добавить IP или сайт, нужно было отключить VPN, внести изменение и подключиться снова.

Теперь список можно менять при включённом VPN. После добавления, удаления адреса или смены режима туннель за секунду сам переподключается с новым списком. Несколько быстрых правок подряд объединяются в одно переподключение.

### 4. Настоящий строгий Kill Switch

В официальном клиенте строгий режим (Strict KillSwitch) есть в коде, но скрыт из интерфейса. Доступен только мягкий режим: он блокирует интернет при обрыве соединения, но **снимает блокировку, если выключить VPN вручную**.

Теперь Kill Switch всегда строгий:

- при включённом Kill Switch интернет работает **только через VPN**;
- ручное отключение VPN, перезапуск приложения или перезагрузка компьютера блокировку не снимают;
- пропускается только трафик к вашему серверу при подключении и DNS-серверы из раздела «Исключения для DNS»;
- выключили Kill Switch — интернет сразу вернулся.

Исправлена и рассинхронизация: системная служба хранит режим в своих настройках и раньше могла остаться в мягком режиме. Теперь каждое подключение с включённым Kill Switch само переводит службу в строгий режим.

### 5. Kill Switch на главном экране

Переключатель Kill Switch вынесен на главный экран. Его можно менять и при активном VPN — настройка применится, соединение переподключится само.

### 6. Строка состояния внизу всех экранов

- **Светофор:** 🔴 нет соединения, 🟡 подключение или отключение, 🔵 подключено.
- **Скорость в реальном времени:** `↓ 12.4 Мбит/с  ↑ 850 Кбит/с`. Единицы подбираются сами — бит/с, Кбит/с, Мбит/с, Гбит/с.

Для этого клиент теперь раз в секунду запрашивает у службы счётчики трафика AmneziaWG — официальный клиент для этого протокола их вообще не опрашивал.

### 7. Сборка на macOS без сертификата Apple

Официальные скрипты рассчитаны на подпись сертификатом разработчика. Без него упаковка падала, а собранное приложение macOS убивала при запуске (`Code Signature Invalid`). Теперь:

- без сертификата всё подписывается локальной подписью (`codesign --sign -`);
- упаковщик `pkgbuild` не получает пустой параметр подписи.

---

## Сборка на macOS

Нужны Xcode, Homebrew и около 10 ГБ места. Версии те же, что в официальном CI.

```bash
# Xcode как активный набор инструментов
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -license accept

# Инструменты
brew install cmake ninja python
python3 -m venv ~/AWG-Client/.venv
source ~/AWG-Client/.venv/bin/activate
pip install "aqtinstall==3.3.0" "conan==2.28.0"
conan profile detect --force

# Qt 6.10.1
aqt install-qt mac desktop 6.10.1 clang_64 \
  -m qtremoteobjects qt5compat qtshadertools qthttpserver qtwebsockets \
  -O ~/Qt

# Исходники (обязательно с подмодулями)
git clone --recurse-submodules -b awg-macos https://github.com/BUDAROFF/amnezia-client.git
cd amnezia-client

# Сборка
export SDKROOT=$(xcrun --sdk macosx --show-sdk-path)
export CMAKE_POLICY_VERSION_MINIMUM=3.5
QT_INSTALL_DIR=$HOME deploy/build.sh -f --generator Ninja --installer productbuild
open deploy/build/AmneziaVPN_*.pkg
```

Первая сборка идёт 30–60 минут: Conan компилирует зависимости. Повторные — 10–20 минут.

**Частые ошибки:**

| Ошибка | Причина и решение |
|---|---|
| `xcodebuild requires Xcode, but active developer directory … is a command line tools instance` | Выполните `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` |
| `ld: tapi error … unknown architecture arm64e.x1` | Смешались SDK командной строки и Xcode. Выполните `export SDKROOT=$(xcrun --sdk macosx --show-sdk-path)` и пересоберите с `-f` |
| `Compatibility with CMake < 3.5 has been removed` | Выполните `export CMAKE_POLICY_VERSION_MINIMUM=3.5` |
| `… does not contain a CMakeLists.txt file` (SortFilterProxyModel, qtkeychain) | Не скачаны подмодули: `git submodule update --init --recursive` |
| macOS не даёт открыть `.pkg` | «Системные настройки → Конфиденциальность и безопасность → Всё равно открыть» |

**После установки** один раз выключите и включите Kill Switch при отключённом VPN.

## Важно

- Приложение ставится **поверх официальной Amnezia** (то же имя и идентификатор), ваши серверы и ключи сохраняются. Установка официальной версии, наоборот, заменит эту.
- Пока Kill Switch включён, а VPN выключен, ваши серверы недоступны и по SSH. Управляйте ими при включённом VPN или с выключенным Kill Switch.
- Если сервер добавлен по доменному имени, при включённой блокировке его адрес может не определиться — добавьте свой DNS в «Исключения для DNS» или укажите сервер по IP.

## Обновление до новых версий Amnezia

```bash
git remote add upstream https://github.com/amnezia-vpn/amnezia-client.git
git fetch upstream
git rebase upstream/dev
git submodule update --init --recursive
```

Если разработчики меняли те же файлы, git покажет конфликты — их нужно разрешить вручную.

## Лицензия

GPL-3.0, как и у оригинала. Все права на AmneziaVPN принадлежат его авторам; этот форк не связан с командой Amnezia.
