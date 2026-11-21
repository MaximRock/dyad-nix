# Home Manager module for Dyad — local, open-source AI app builder.
#
# Dyad is a single-user desktop application, so it is installed into the
# user environment (`home.packages`) rather than system-wide.
{ config, lib, pkgs, ... }:

let cfg = config.programs.dyad;
in {
  options.programs.dyad = {
    enable = lib.mkEnableOption "Dyad, the local open-source AI app builder";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./dyad.nix { };
      defaultText = lib.literalExpression "pkgs.callPackage ./dyad.nix { }";
      description = "Dyad package to use.";
    };
  };

  config = lib.mkIf cfg.enable { home.packages = [ cfg.package ]; };
}
