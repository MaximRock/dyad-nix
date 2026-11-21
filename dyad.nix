# Dyad — local, open-source AI app builder.
# Unofficial wrapper over the official .deb release from dyad-sh/dyad
# (Electron app; not on npm — the `dyad` name is taken there).
#
# License hygiene (FSL-1.1-ALv2 Redistribution clause):
# `meta.license` is intentionally NOT set — `lib.licenses.fsl11Asl20` in
# nixpkgs has `free = false`, which would force users to enable
# `allowUnfree` for a package that is actually redistributable. The
# upstream license texts are installed into $out/share/licenses/dyad/
# instead, and the situation is documented in README.
{ lib, stdenv, fetchurl, dpkg, autoPatchelfHook, git, alsa-lib, at-spi2-atk
, at-spi2-core, atk, cairo, cups, dbus, expat, glib, gtk3, libdrm, libgbm
, libsecret, libx11, libxcb, libxcomposite, libxdamage, libxext, libxfixes
, libxkbcommon, libxrandr, mesa, nspr, nss, pango, systemd, }:

let
  version = "1.23.0";
  # Root LICENSE: upstream license statement + full FSL-1.1-ALv2 text.
  fslLicense = fetchurl {
    url = "https://raw.githubusercontent.com/dyad-sh/dyad/v${version}/LICENSE";
    hash = "sha256-6xlPm3CSDyMyPi+ZMzD5LRdeNh/RHvtSZib3H5vo+LI=";
  };
  apacheLicense = fetchurl {
    url = "https://www.apache.org/licenses/LICENSE-2.0.txt";
    hash = "sha256-z8d0m5b2O9McPEK1xHG/dWgUBT6EfBDz6wA0F7xSPTA=";
  };

in stdenv.mkDerivation {
  pname = "dyad";
  inherit version;

  src = fetchurl {
    url =
      "https://github.com/dyad-sh/dyad/releases/download/v${version}/dyad_${version}_amd64.deb";
    hash = "sha256-5OcAHaEBNXLPPH3KqPi5bU2nNCQCamQfWYyGkQXBZzg=";
  };

  nativeBuildInputs = [ dpkg autoPatchelfHook ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libdrm
    libgbm
    libsecret
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    mesa
    nspr
    nss
    pango
    systemd
  ];

  # No configure/Makefile in the archive — unpack and lay out files only.
  dontConfigure = true;
  dontBuild = true;

  unpackPhase = ''
    runHook preUnpack
    # --no-same-permissions: the sandbox must not set the setuid bit on
    # chrome-sandbox (Electron uses the userns sandbox anyway).
    dpkg-deb --fsys-tarfile $src | tar -x --no-same-permissions --no-same-owner
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    cp -r usr/* $out/
    # Debian packaging artifacts. $out/share/doc/dyad/copyright is kept:
    # removing $out/share/doc entirely would drop the Debian copyright
    # notice required for redistribution.
    rm -rf $out/share/lintian

    # The bundled .desktop file references `dyad` from PATH —
    # rewrite it to an absolute path.
    substituteInPlace $out/share/applications/dyad.desktop \
      --replace-fail 'Exec=dyad %U' "Exec=$out/bin/dyad %U"

    # The bundled dugite git is unusable: its git-remote-http needs
    # Debian-specific CURL_GNUTLS_3 symbols that nixpkgs curl does not
    # provide (nixpkgs only exports CURL_GNUTLS_4). Replace the bundled
    # git with the one from nixpkgs — dugite looks it up at
    # resources/git.
    rm -rf $out/lib/dyad/resources/git
    mkdir -p $out/lib/dyad/resources/git
    ln -s ${lib.getBin git}/bin $out/lib/dyad/resources/git/bin
    ln -s ${git}/libexec $out/lib/dyad/resources/git/libexec
    ln -s ${git}/share $out/lib/dyad/resources/git/share

    # License texts: keep LICENSES.chromium.html from the app bundle and
    # install the upstream license texts next to the Debian copyright.
    mkdir -p $out/share/licenses/dyad
    cp $out/lib/dyad/LICENSES.chromium.html $out/share/licenses/dyad/
    cp ${fslLicense} $out/share/licenses/dyad/LICENSE
    cp ${apacheLicense} $out/share/licenses/dyad/Apache-2.0.txt

    runHook postInstall
  '';

  meta = {
    description = "Local, open-source AI app builder";
    homepage = "https://dyad.sh";
    # Code outside src/pro is Apache-2.0; src/pro is FSL-1.1-ALv2
    # (redistributable, non-free flag in nixpkgs would force allowUnfree,
    # so the license attribute is deliberately omitted).
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    maintainers = [ ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "dyad";
  };
}
