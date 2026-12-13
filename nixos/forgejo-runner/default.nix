{ config, lib, pkgs, utils, ... }:

# Forgejo Actions runner for trusted repositories. The host label runs jobs
# without isolation (beyond the systemd sandbox); container labels run in
# Podman containers. Register only repositories with trusted writers.

let
  cfg = config.forgejoRunner;
  instance = "default";
  unit = "forgejo-runner-${utils.escapeSystemdPath instance}";
in
{
  options.forgejoRunner = {
    enable = lib.mkEnableOption "a Forgejo Actions runner";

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

    container = {
      enable = lib.mkEnableOption "container jobs for this runner";

      labels = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        example = [ "podman-kvm:docker://ghcr.io/astral-sh/uv:python3.14-trixie-slim" ];
        description = "Container labels to advertise as `<name>:docker://<image>`.";
      };

      options = lib.mkOption {
        type = lib.types.str;
        default = "";
        example = "--device /dev/kvm";
        description = "Extra options passed to every job container.";
      };

      validVolumes = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Additional host paths that workflows may bind into containers.";
      };

      mountStateDirectories = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Bind each stateDirectories entry into job containers.";
      };

      mountDockerSocket = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Mount the Docker-compatible socket into job containers at /var/run/docker.sock.";
      };

      dockerHost = lib.mkOption {
        type = lib.types.str;
        default = "unix:///run/podman/podman.sock";
        description = "Docker-compatible socket for the runner connection and optional job-container mount.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets."forgejo-runner/token" = { };

    services.forgejo-runner.instances.${instance} = {
      enable = true;
      settings = {
        runner = {
          labels = [ "${cfg.label}:host" ] ++ lib.optionals cfg.container.enable cfg.container.labels;
          inherit (cfg) capacity;
          timeout = "3h";
        };
        container = lib.mkIf cfg.container.enable {
          docker_host =
            if cfg.container.mountDockerSocket then cfg.container.dockerHost else "-";
          options = lib.concatStringsSep "\n" (
            lib.optionals cfg.container.mountStateDirectories
              (map (d: "--volume /var/lib/${d}:/var/lib/${d}") cfg.stateDirectories)
            ++ lib.optional (cfg.container.options != "") cfg.container.options
          );
          valid_volumes =
            lib.optionals cfg.container.mountStateDirectories
              (map (d: "/var/lib/${d}") cfg.stateDirectories)
            ++ cfg.container.validVolumes;
          privileged = false;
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

    systemd.services.${unit} = {
      # Forgejo runs in Kubernetes and can take longer to start than the host.
      # Wait quietly before starting the runner, including on later restarts.
      preStart = lib.mkBefore ''
        until ${pkgs.curl}/bin/curl --silent --fail --max-time 5 ${lib.escapeShellArg "${lib.removeSuffix "/" cfg.url}/api/healthz"} \
          | ${pkgs.jq}/bin/jq -e '.status == "pass"' >/dev/null 2>&1; do
          ${pkgs.coreutils}/bin/sleep 10
        done
      '';
      serviceConfig = {
        TimeoutStartSec = "infinity";
        StateDirectory = lib.mkForce ([ "forgejo-runner/${instance}" ] ++ cfg.stateDirectories);
        SupplementaryGroups = [ "kvm" ];
      };
      environment.DOCKER_HOST =
        lib.mkIf cfg.container.enable cfg.container.dockerHost;
    };

    virtualisation.podman.enable = lib.mkIf cfg.container.enable (lib.mkDefault true);

    environment.persistence."/cache".directories =
      lib.mkIf (cfg.container.enable && config.impermanence.enable) [
        "/var/lib/containers"
      ];

    # DynamicUser state lives in /var/lib/private, which systemd requires to be
    # 0700; impermanence would create it 0755 if only subdirectories were persisted.
    environment.persistence."/persist".directories = lib.mkIf config.impermanence.enable [
      { directory = "/var/lib/private"; mode = "0700"; }
    ];
  };
}
