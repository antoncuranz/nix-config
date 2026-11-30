{ config, lib, pkgs, ... }:

let
  cfg = config.aerospace;
  release = pkgs.unstable.aerospace;
  package = if cfg.devBuild == null then release else release.overrideAttrs (old: {
    version = "0.0.0-SNAPSHOT";
    src = pkgs.fetchurl {
      inherit (cfg.devBuild) url hash;
    };
    nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.unzip ];
    # Keep the ad-hoc signatures produced by the upstream release build.
    dontFixup = true;
    passthru = removeAttrs (old.passthru or { }) [ "updateScript" ];
  });
in
{
  options.aerospace = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable AeroSpace and manage its configuration.";
    };
    devBuild = lib.mkOption {
      default = null;
      description = "Install a pinned AeroSpace development build ZIP.";
      type = lib.types.nullOr (lib.types.submodule {
        options = {
          url = lib.mkOption {
            type = lib.types.str;
            description = "Download URL for the development ZIP.";
          };
          hash = lib.mkOption {
            type = lib.types.str;
            description = "SHA-256 hash of the ZIP file.";
          };
        };
      });
    };
  };

  config = lib.mkIf cfg.enable {
    home-manager.users."${config.system.primaryUser}".xdg.configFile."aerospace/aerospace.toml".source = ./aerospace.toml;

    environment.systemPackages = [
      package
      pkgs.jankyborders
    ];
  };
}
