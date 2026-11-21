**English** | [Русский](README.md)

# dyad-nix

[![CI](https://github.com/MaximRock/dyad-nix/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/MaximRock/dyad-nix/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/MaximRock/dyad-nix?label=release)](https://github.com/MaximRock/dyad-nix/releases/latest)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE)

Неофициальный пакет [Dyad](https://github.com/dyad-sh/dyad) и Home Manager
модуль для NixOS. Dyad — локальный open-source конструктор приложений на базе
ИИ, работающий целиком на вашей машине.

**Неофициальный проект.** Этот репозиторий не связан с проектом Dyad и не
одобрен им. Имя Dyad и логотип используются исключительно для указания
происхождения ПО, как разрешено условиями товарного знака FSL-1.1-ALv2.

## Почему этот flake

- **Flake-first:** `packages`, `apps`, `overlay`, `checks` и Home Manager
  модуль.
- **Работает из `/nix/store`:** официальный `.deb` распаковывается на месте,
  без материализации в `/opt`.
- **Рабочий git:** встроенный dugite-git не может разрешить свои библиотеки на
  NixOS, поэтому пакет подменяет его на git из nixpkgs в `resources/git`.
- **Исправленный .desktop:** `Exec=dyad %U` переписывается на абсолютный путь
  в store.
- **Лицензионная гигиена:** тексты лицензий upstream кладутся в
  `$out/share/licenses/dyad/`; пакет не задаёт `meta.license`, поэтому
  пользователям не нужен `allowUnfree`.
- **Автоматические обновления:** еженедельный workflow собирает новый `.deb`
  и открывает pull request.

Пакет перепаковывает официальный Linux x86_64 `.deb`. Код Dyad вне `src/pro` —
Apache-2.0, `src/pro` — FSL-1.1-ALv2; этот репозиторий лишь перепаковывает
официальный релиз.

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

С помощью overlay можно добавить `dyad` в `pkgs`:

```nix
 overlays = [ dyad-nix.overlays.default ];
```

## Сборка приложений внутри Dyad

Dyad запускает сгенерированные приложения через `npm`/`pnpm` из окружения
пользователя. Это требование самого upstream-приложения, а не пакета:
убедитесь, что Node.js доступен в `PATH`, например
`home.packages = [ pkgs.nodejs ]`.

## Совместимость

- Только `x86_64-linux`. Поддержка Linux в Dyad — экспериментальная.
- Проверено на NixOS 26.05.
- Пакет — бинарная перепаковка (`binaryNativeCode`), Electron не пересобирается.

## Обновления

`dyad.nix` фиксирует официальный `.deb` по версии и SRI-хешу. Еженедельный
GitHub Action запускает `scripts/update.sh`, проверяет последний стабильный
релиз (пререлизы игнорируются), собирает его и открывает pull request.

Чтобы обновить существующий flake input:

```sh
nix flake update dyad-nix
```

Затем пересоберите систему. Если layout `.deb` изменится, сборка упадёт явно,
а не молча соберёт сломанный пакет.

## Лицензия

- Код упаковки и Home Manager модуль — под GPL-3.0 (см. [LICENSE](LICENSE)).
- Код upstream Dyad вне `src/pro` — Apache-2.0; `src/pro` —
  [FSL-1.1-ALv2](https://github.com/dyad-sh/dyad/blob/main/LICENSE), через два
  года после каждого релиза переходящая в Apache-2.0. Распространение разрешено
  для неконкурирующих целей; этот репозиторий лишь перепаковывает официальный
  `.deb` и поставляет тексты лицензий в `$out/share/licenses/dyad/`.
- Пакет намеренно не задаёт `meta.license`: nixpkgs помечает FSL-1.1-ALv2 как
  `free = false`, что вынудило бы пользователей включать `allowUnfree` для
  фактически распространяемого пакета.

---

Если этот flake сэкономил вам время — поставьте звезду репозиторию.
