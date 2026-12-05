{ config, lib, pkgs, utils, ... }:

# Forgejo Actions runner with a `host` executor label: jobs run directly on
# this machine (no containers), share its /nix/store and can use /dev/kvm.
# Used by the vyos-lts pipeline (`runs-on: nix`).
#
# There is no isolation between jobs and the host beyond the service's
# systemd sandbox (DynamicUser, read-only system, no root): only register the
# runner for repositories whose writers are trusted.
#
# Registration: Forgejo → repository/organization settings → Actions →
# Runners → "Create new runner". Put the UUID into `forgejoRunner.uuid` and the
# token into the sops secret `forgejo-runner/token`.

let
  cfg = config.forgejoRunner;
  instance = "default";
  # The upstream module escapes the instance name in the unit name.
  unit = "forgejo-runner-${utils.escapeSystemdPath instance}";
in
{
  options.forgejoRunner = {
    enable = lib.mkEnableOption "a Forgejo Actions runner (host executor)";

    url = lib.mkOption {
      type = lib.types.str;
      default = "https://git.cura.nz/";
      description = "Base URL of the Forgejo instance.";
    };

    uuid = lib.mkOption {
      type = lib.types.str;
      description = "UUID of the registered runner (not secret; the token is).";
    };

    label = lib.mkOption {
      type = lib.types.str;
      default = "nix";
      description = "`runs-on` label served by this runner.";
    };

    capacity = lib.mkOption {
      type = lib.types.ints.positive;
      default = 1;
      description = "Number of concurrent jobs.";
    };

    stateDirectories = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "vyos-lts" ];
      description = ''
        Extra directories under /var/lib that jobs can write to and that
        survive between jobs (the service is otherwise read-only outside its
        own state directory).
      '';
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
      # Outside of `nix develop`: what actions/checkout (git, node) and
      # Makefiles that re-exec into a flake devShell (make, nix) need.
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

    # DynamicUser state lives in /var/lib/private/<dir>; systemd requires that
    # directory to be mode 0700, so persist it as a whole rather than per
    # service (impermanence would create the parent with 0755).
    environment.persistence."/persist".directories = lib.mkIf config.impermanence.enable [
      { directory = "/var/lib/private"; mode = "0700"; }
    ];
  };
}
