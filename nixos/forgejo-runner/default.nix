{ config, lib, pkgs, utils, ... }:

# Host executor: jobs run unisolated on this machine (beyond the systemd
# sandbox). Only register the runner for repositories with trusted writers.

let
  cfg = config.forgejoRunner;
  instance = "default";
  unit = "forgejo-runner-${utils.escapeSystemdPath instance}";
in
{
  options.forgejoRunner = {
    enable = lib.mkEnableOption "a Forgejo Actions runner (host executor)";

    url = lib.mkOption {
      type = lib.types.str;
      default = "https://git.cura.nz/";
    };

    uuid = lib.mkOption {
      type = lib.types.str;
    };

    label = lib.mkOption {
      type = lib.types.str;
      default = "nix";
    };

    capacity = lib.mkOption {
      type = lib.types.ints.positive;
      default = 1;
    };

    stateDirectories = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Extra persistent, job-writable directories under /var/lib.";
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets."forgejo-runner/token" = { };

    services.forgejo-runner.instances.${instance} = {
      enable = true;
      settings = {
        runner = {
          labels = [ "${cfg.label}:host" ];
          inherit (cfg) capacity;
          timeout = "3h";
        };
        server.connections.default = {
          inherit (cfg) url uuid;
        };
      };
      secrets.server.connections.default.token_url = config.sops.secrets."forgejo-runner/token".path;
      hostPackages = with pkgs; [
        bash
        coreutils
        curl
        gawk
        gnused
        gnugrep
        gitMinimal
        gnumake
        nodejs
        config.nix.package
      ];
    };

    systemd.services.${unit}.serviceConfig = {
      StateDirectory = lib.mkForce ([ "forgejo-runner/${instance}" ] ++ cfg.stateDirectories);
      SupplementaryGroups = [ "kvm" ];
    };

    # DynamicUser state lives in /var/lib/private, which systemd requires to be
    # 0700; impermanence would create it 0755 if only subdirectories were persisted.
    environment.persistence."/persist".directories = lib.mkIf config.impermanence.enable [
      { directory = "/var/lib/private"; mode = "0700"; }
    ];
  };
}
