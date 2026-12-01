[English](README.md) | **Русский**

# dyad-nix

[![CI](https://github.com/MaximRock/dyad-nix/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/MaximRock/dyad-nix/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/MaximRock/dyad-nix?label=release)](https://github.com/MaximRock/dyad-nix/releases/latest)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE)

**Неофициальный Nix-пакет и Home Manager модуль для [Dyad](https://github.com/dyad-sh/dyad) — локального open-source конструктора приложений на базе ИИ.** Dyad работает целиком на вашей машине. Этот flake устанавливает официальную Linux-сборку на NixOS с рабочим git, исправленным ярлыком и автоматическими стабильными обновлениями.

<p align="center">
  <img src="assets/dyad-nixos.png" alt="Dyad на NixOS с демо-приложением" width="860">
</p>

<p align="center"><sub>Интерфейс Dyad с демо-данными. Без реального проекта и аккаунта.</sub></p>

> **Неофициальная упаковка.** Репозиторий не связан с проектом Dyad и не одобрен им. Имя и логотип Dyad используются исключительно для указания происхождения ПО, как разрешено условиями товарного знака FSL-1.1-ALv2; см. [Лицензия](#лицензия).

## Почему этот flake

- **Flake-first:** `packages`, `apps`, `overlay`, `checks` и Home Manager модуль.
- **Работает из `/nix/store`:** официальный `.deb` распаковывается на месте, без материализации в `/opt`.
- **Рабочий git:** встроенный dugite-git не может разрешить свои библиотеки на NixOS, поэтому пакет подменяет его на git из nixpkgs в `resources/git`.
- **Исправленный .desktop:** `Exec=dyad %U` переписывается на абсолютный путь в store.
- **Лицензионная гигиена:** тексты лицензий upstream кладутся в `$out/share/licenses/dyad/`; пакет не задаёт `meta.license`, поэтому пользователям не нужен `allowUnfree`.
- **Автоматические стабильные обновления:** еженедельный workflow собирает новый `.deb` и открывает pull request.

Пакет перепаковывает официальный Linux x86_64 `.deb`. Код Dyad вне `src/pro` — Apache-2.0, `src/pro` — FSL-1.1-ALv2; этот репозиторий лишь перепаковывает официальный релиз.

## Быстрый старт

Добавьте flake input:

```nix
{
  inputs.dyad-nix.url = "github:MaximRock/dyad-nix";
  inputs.dyad-nix.inputs.nixpkgs.follows = "nixpkgs";
}
```

Подключите Home Manager модуль:

```nix
{
  outputs = { nixpkgs, dyad-nix, ... }: {
    homeConfigurations.myuser = nixpkgs.lib.homeManagerConfiguration {
      modules = [
        dyad-nix.homeManagerModules.default
        { programs.dyad.enable = true; }
      ];
    };
  };
}
```

Затем пересоберите:

```sh
home-manager switch
```

Dyad запускает превью сгенерированных приложений через Node.js из окружения пользователя. Добавьте его, если его ещё нет:

```nix
home.packages = [ pkgs.nodejs ];
```

## Опции

| Опция | По умолчанию | Описание |
| --- | --- | --- |
| `programs.dyad.enable` | `false` | Установить Dyad в окружение пользователя. |
| `programs.dyad.package` | собирается из `dyad.nix` | Используемый пакет Dyad. |

## Пакет без Home Manager

```sh
nix run github:MaximRock/dyad-nix
# или
nix build github:MaximRock/dyad-nix
./result/bin/dyad
```

Добавьте `dyad` в `pkgs` через overlay:

```nix
{
  nixpkgs.overlays = [ dyad-nix.overlays.default ];
}
```

## Сборка приложений внутри Dyad

Dyad запускает превью сгенерированных приложений через `npm`/`pnpm` из окружения пользователя. Это требование upstream-приложения, а не пакета: убедитесь, что Node.js доступен в `PATH`, например через `home.packages = [ pkgs.nodejs ]`.

Если вы управляете Node.js через nvm, fnm или volta, запускайте Dyad из shell, где активна нужная версия Node.js, либо установите Node.js через Home Manager/NixOS, чтобы его находил ярлык.

## Как это работает

1. Пакет распаковывает официальный `dyad_<version>_amd64.deb` и устанавливает приложение в `$out`.
2. `autoPatchelfHook` переключает встроенные библиотеки Electron на библиотеки из nixpkgs.
3. Встроенный dugite-git заменяется на git из nixpkgs в `resources/git`, потому что `git-remote-http` из dugite ожидает Debian-специфичные символы curl.
4. `share/applications/dyad.desktop` патчится: `Exec` указывает на абсолютный путь в store.
5. Тексты лицензий upstream и уведомления Chromium устанавливаются в `$out/share/licenses/dyad/`.
6. Home Manager модуль добавляет пакет в `home.packages`; Dyad — однопользовательское десктопное приложение, поэтому системный сервис не нужен.

## Обновления

`dyad.nix` фиксирует официальный `.deb` по версии и SRI-хешу. Еженедельный GitHub Action запускает `scripts/update.sh`, проверяет последний стабильный релиз (пререлизы игнорируются), собирает его и открывает pull request.

Чтобы обновить существующий flake input:

```sh
nix flake update dyad-nix
```

Затем пересоберите систему. Если layout `.deb` изменится, сборка упадёт явно, а не молча соберёт сломанный пакет.

## Совместимость

- Только `x86_64-linux`. Поддержка Linux в Dyad — экспериментальная upstream.
- Проверено на NixOS 26.05.
- Пакет — бинарная перепаковка (`binaryNativeCode`); Electron не пересобирается.
- Home Manager модуль только добавляет `home.packages`; работает и с standalone Home Manager, и с Home Manager внутри NixOS.
- Electron может использовать XWayland или нативный Wayland в зависимости от композитора и флагов. Если окно пустое, см. [Решение проблем](#решение-проблем).

## Решение проблем

**Dyad не запускается или показывает пустое окно.**
Запустите из терминала, чтобы увидеть логи:

```sh
nix run github:MaximRock/dyad-nix
```

На Wayland попробуйте `ELECTRON_OZONE_PLATFORM_HINT=auto dyad` для нативного Wayland или `ELECTRON_OZONE_PLATFORM_HINT=x11 dyad` для XWayland. На системах с проблемами GPU попробуйте `dyad --disable-gpu`. Если не помогло, откройте issue, приложив вывод терминала и `nix-info -m`.

**Превью приложений не работает из-за отсутствия Node.js.**
Установите Node.js (`home.packages = [ pkgs.nodejs ];`) или запускайте Dyad из shell, где `node` и `npm` есть в `PATH`.

**Git-операции внутри Dyad падают.**
Пакет заменяет dugite на git из nixpkgs. Если вы переопределяете `programs.dyad.package`, сохраните подмену `resources/git` из `dyad.nix`; иначе git-интеграция не заработает.

**Инструмент требует `allowUnfree`.**
Пакет намеренно не задаёт `meta.license` и не требует `allowUnfree`. Убедитесь, что используется `dyad` из этого flake, а не другое выражение с тем же именем.

**Сборка падает после обновления upstream.**
Возможно, изменился layout `.deb`. Ошибка намеренная: откройте issue или закрепите предыдущий релиз по хешу коммита.

## По сравнению с ручным `.deb`

| | dyad-nix | Ручной `.deb` |
| --- | --- | --- |
| Установка | Декларативный flake или Home Manager | `dpkg -i` или ручная распаковка |
| Runtime | `/nix/store`, атомарно и с откатом | Системные пути |
| Git | Подмена на git из nixpkgs | Встроенный dugite может не работать на NixOS |
| Ярлык | Патченный абсолютный путь в store | Полагается на `PATH` |
| Обновления | Еженедельный PR и `nix flake update` | Ручная загрузка |
| Лицензии | Устанавливаются в `$out/share/licenses/dyad/` | Debian copyright и встроенные уведомления |

## Лицензия

- Код упаковки и Home Manager модуль — под GPL-3.0 (см. [LICENSE](LICENSE)).
- Код upstream Dyad вне `src/pro` — Apache-2.0; `src/pro` — [FSL-1.1-ALv2](https://github.com/dyad-sh/dyad/blob/main/LICENSE), через два года после каждого релиза переходящая в Apache-2.0. Распространение разрешено для неконкурирующих целей; этот репозиторий лишь перепаковывает официальный `.deb` и поставляет тексты лицензий в `$out/share/licenses/dyad/`.
- Пакет намеренно не задаёт `meta.license`: nixpkgs помечает FSL-1.1-ALv2 как `free = false`, что вынудило бы пользователей включать `allowUnfree` для фактически распространяемого пакета.

---

Если этот flake сэкономил вам время — поставьте звезду репозиторию.
