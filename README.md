[Русский](README.ru.md) | **English**

# dyad-nix

[![CI](https://github.com/MaximRock/dyad-nix/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/MaximRock/dyad-nix/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/MaximRock/dyad-nix?label=release)](https://github.com/MaximRock/dyad-nix/releases/latest)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE)

Unofficial [Dyad](https://github.com/dyad-sh/dyad) package and Home Manager
module for NixOS. Dyad is a local, open-source AI app builder that runs
entirely on your machine.

**Unofficial project.** This repository is not affiliated with, endorsed by or
sponsored by the Dyad project. The name Dyad and its logo are used solely to
identify the upstream software, as permitted by the FSL-1.1-ALv2 trademarks
clause.

## Why this flake

- **Flake-first:** `packages`, `apps`, `overlay`, `checks` and a Home Manager
  module.
- **Runs from `/nix/store`:** the official `.deb` is unpacked in place, no
  `/opt` materialisation.
- **Working git:** the bundled dugite git cannot resolve its libraries on
  NixOS, so the package substitutes the nixpkgs git under
  `resources/git`.
- **Patched desktop entry:** `Exec=dyad %U` is rewritten to the absolute
  store path.
- **License hygiene:** upstream license texts are shipped in
  `$out/share/licenses/dyad/`; the package does not set `meta.license`, so
  users do not need `allowUnfree`.
- **Automated stable updates:** a weekly workflow builds the new `.deb` and
  opens a pull request.

The package repacks the official Linux x86_64 `.deb`. Dyad's code outside
`src/pro` is Apache-2.0, `src/pro` is FSL-1.1-ALv2; this repository only
repackages the official release.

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
 overlays = [ dyad-nix.overlays.default ];
```

## Building apps inside Dyad

Dyad previews generated apps by running `npm`/`pnpm` from your user
environment. This is a requirement of the upstream app, not of this package:
make sure Node.js is available in your `PATH`, for example
`home.packages = [ pkgs.nodejs ]`.

## Compatibility

- `x86_64-linux` only. Linux support in Dyad is experimental upstream.
- Tested on NixOS 26.05.
- The package is a binary repack (`binaryNativeCode`); no rebuild of Electron
  happens.

## Updates

`dyad.nix` pins the official `.deb` by version and SRI hash. A weekly GitHub
Action runs `scripts/update.sh`, checks the latest stable release (prereleases
are ignored), builds it and opens a pull request.

To update an existing flake input:

```sh
nix flake update dyad-nix
```

Then rebuild. If the upstream `.deb` layout changes, the build fails instead of
silently producing a broken package.

## License

- The packaging code and the Home Manager module are licensed under GPL-3.0
  (see [LICENSE](LICENSE)).
- The upstream Dyad code outside `src/pro` is Apache-2.0; `src/pro` is
  [FSL-1.1-ALv2](https://github.com/dyad-sh/dyad/blob/main/LICENSE), which
  becomes Apache-2.0 two years after each release. Redistribution is permitted
  for non-competing purposes; this repository only repackages the official
  `.deb` and ships the license texts in `$out/share/licenses/dyad/`.
- The package deliberately omits `meta.license`: nixpkgs marks FSL-1.1-ALv2 as
  `free = false`, which would force users to enable `allowUnfree` for an
  actually redistributable package.

---

If this flake saved you time, consider starring the repository.
