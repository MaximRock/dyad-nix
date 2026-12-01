[Русский](README.ru.md) | **English**

# dyad-nix

[![CI](https://github.com/MaximRock/dyad-nix/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/MaximRock/dyad-nix/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/MaximRock/dyad-nix?label=release)](https://github.com/MaximRock/dyad-nix/releases/latest)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE)

**Unofficial Nix package and Home Manager module for [Dyad](https://github.com/dyad-sh/dyad), the local open-source AI app builder.** Dyad runs entirely on your machine. This flake installs the official Linux build on NixOS with a working git, a patched desktop entry, and automated stable updates.

<p align="center">
  <img src="assets/dyad-nixos.png" alt="Dyad running on NixOS with a demo app" width="860">
</p>

<p align="center"><sub>Dyad UI with demo data. No real project or account.</sub></p>

> **Unofficial packaging.** This repository is not affiliated with, endorsed by or sponsored by the Dyad project. The Dyad name and logo are used solely to identify the upstream software, as permitted by the FSL-1.1-ALv2 trademarks clause; see [License](#license).

## Why this flake

- **Flake-first:** `packages`, `apps`, `overlay`, `checks` and a Home Manager module.
- **Runs from `/nix/store`:** the official `.deb` is unpacked in place; no `/opt` materialisation.
- **Working git:** the bundled dugite git cannot resolve its libraries on NixOS, so the package substitutes the nixpkgs git under `resources/git`.
- **Patched desktop entry:** `Exec=dyad %U` is rewritten to the absolute store path.
- **License hygiene:** upstream license texts are shipped in `$out/share/licenses/dyad/`; the package does not set `meta.license`, so users do not need `allowUnfree`.
- **Automated stable updates:** a weekly workflow builds the new `.deb` and opens a pull request.

The package repacks the official Linux x86_64 `.deb`. Dyad's code outside `src/pro` is Apache-2.0; `src/pro` is FSL-1.1-ALv2. This repository only repackages the official release.

## Quick start

Add the flake input:

```nix
{
  inputs.dyad-nix.url = "github:MaximRock/dyad-nix";
  inputs.dyad-nix.inputs.nixpkgs.follows = "nixpkgs";
}
```

Use the Home Manager module:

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

Then rebuild:

```sh
home-manager switch
```

Dyad previews generated apps with Node.js from your user environment. Add it if you do not already have it:

```nix
home.packages = [ pkgs.nodejs ];
```

## Options

| Option | Default | Description |
| --- | --- | --- |
| `programs.dyad.enable` | `false` | Install Dyad into the user environment. |
| `programs.dyad.package` | built from `dyad.nix` | Dyad package to use. |

## Package without Home Manager

```sh
nix run github:MaximRock/dyad-nix
# or
nix build github:MaximRock/dyad-nix
./result/bin/dyad
```

Use the overlay to put `dyad` into `pkgs`:

```nix
{
  nixpkgs.overlays = [ dyad-nix.overlays.default ];
}
```

## Building apps inside Dyad

Dyad previews generated apps by running `npm`/`pnpm` from your user environment. This is a requirement of the upstream app, not of this package: make sure Node.js is available in your `PATH`, for example with `home.packages = [ pkgs.nodejs ]`.

If you manage Node.js with nvm, fnm or volta, launch Dyad from a shell where that Node.js is active, or install Node.js through Home Manager/NixOS so the desktop launcher can find it.

## How it works

1. The package unpacks the official `dyad_<version>_amd64.deb` and installs the application under `$out`.
2. `autoPatchelfHook` rewires the bundled Electron libraries to nixpkgs libraries.
3. The bundled dugite git is replaced with nixpkgs git under `resources/git`, because dugite's `git-remote-http` expects Debian-specific curl symbols.
4. `share/applications/dyad.desktop` is patched so `Exec` points to the absolute store path.
5. Upstream license texts and the Chromium notices are installed in `$out/share/licenses/dyad/`.
6. The Home Manager module installs the package into `home.packages`; Dyad is a single-user desktop app, so there is no system service.

## Updates

`dyad.nix` pins the official `.deb` by version and SRI hash. A weekly GitHub Action runs `scripts/update.sh`, checks the latest stable release (prereleases are ignored), builds it and opens a pull request.

To update an existing flake input:

```sh
nix flake update dyad-nix
```

Then rebuild. If the upstream `.deb` layout changes, the build fails instead of silently producing a broken package.

## Compatibility

- `x86_64-linux` only. Linux support in Dyad is experimental upstream.
- Tested on NixOS 26.05.
- The package is a binary repack (`binaryNativeCode`); Electron is not rebuilt.
- The Home Manager module only adds `home.packages`; it works with standalone Home Manager and NixOS-integrated Home Manager.
- Electron may use XWayland or native Wayland depending on your compositor and flags. If the window is blank, see [Troubleshooting](#troubleshooting).

## Troubleshooting

**Dyad does not start or shows a blank window.**
Run it from a terminal to see logs:

```sh
nix run github:MaximRock/dyad-nix
```

On Wayland, try `ELECTRON_OZONE_PLATFORM_HINT=auto dyad` for native Wayland or `ELECTRON_OZONE_PLATFORM_HINT=x11 dyad` for XWayland. On systems with GPU driver issues, try `dyad --disable-gpu`. If it still fails, open an issue with the terminal output and `nix-info -m`.

**App previews fail because Node.js is missing.**
Install Node.js (`home.packages = [ pkgs.nodejs ];`) or launch Dyad from a shell where `node` and `npm` are on `PATH`.

**Git operations fail inside Dyad.**
The package replaces dugite with nixpkgs git. If you override `programs.dyad.package`, keep the `resources/git` substitution from `dyad.nix`; otherwise git integration will not work.

**A tool asks for `allowUnfree`.**
The package intentionally omits `meta.license` and does not require `allowUnfree`. Make sure you are using this flake's `dyad` package and not another expression with the same name.

**The build fails after an upstream update.**
The `.deb` layout may have changed. The error is intentional: open an issue or pin the previous release by commit hash.

## Compared with a manual `.deb`

| | dyad-nix | Manual `.deb` |
| --- | --- | --- |
| Installation | Declarative flake or Home Manager | `dpkg -i` or manual unpack |
| Runtime | `/nix/store`, atomic and rollbackable | System paths |
| Git | nixpkgs git substitution | Bundled dugite may fail on NixOS |
| Desktop entry | Patched absolute store path | Relies on `PATH` |
| Updates | Weekly PR and `nix flake update` | Manual download |
| Licenses | Installed under `$out/share/licenses/dyad/` | Debian copyright and bundled notices |

## License

- The packaging code and the Home Manager module are licensed under GPL-3.0 (see [LICENSE](LICENSE)).
- The upstream Dyad code outside `src/pro` is Apache-2.0; `src/pro` is [FSL-1.1-ALv2](https://github.com/dyad-sh/dyad/blob/main/LICENSE), which becomes Apache-2.0 two years after each release. Redistribution is permitted for non-competing purposes; this repository only repackages the official `.deb` and ships the license texts in `$out/share/licenses/dyad/`.
- The package deliberately omits `meta.license`: nixpkgs marks FSL-1.1-ALv2 as `free = false`, which would force users to enable `allowUnfree` for an actually redistributable package.

---

If this flake saved you time, consider starring the repository.
