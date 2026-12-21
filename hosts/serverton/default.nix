{ config, lib, pkgs, inputs, ... }:

{
  imports = [
    ./users.nix
    ./firewall.nix
    ./packages.nix
    ./misc.nix
    ./networking.nix
    ./secrets.nix
  ];

  # modules
  kubernetes.enable = true;
  kubernetes.nodeIp = "192.168.1.2";
  kubernetes.iscsi.enable = true;
  power.enable = true;

  backup = {
    enable = true;
    sanoid.datasets = [
      "zroot/home"
      "zroot/persist"
      "zroot/k8s"
      # "zroot/mediarr"
      "nvme/Backup"
      "nvme/Samba"
    ];
    hdd-replication.enable = true; # https://github.com/openzfs/zfs/issues/11688, but "If you only do raw encrypted zfs sends, the problem does not occur.", so maybe like this? https://github.com/jimsalterjrs/sanoid/issues/614#issuecomment-774776134
    restic.enable = true;
  };

  boot.remote-unlock.enable = true;
  samba.enable = true;
  impermanence.enable = true;
  virtualization.enable = true;
  agentAccess.enable = true;

  forgejoRunner = {
    enable = true;
    uuid = "0d85843f-5273-473e-9489-3e682b60b032";
    capacity = 6;
    stateDirectories = [ "vyos-lts" "vyos-rolling" ];
    container = {
      enable = true;
      labels = [
        "podman:docker://docker.gitea.com/runner-images:ubuntu-26.04"
        "podman-kvm:docker://docker.gitea.com/runner-images:ubuntu-26.04"
      ];
      # TAP networking for the lab. Both container labels share these options;
      # the tun module is loaded on the host, NET_RAW allows AF_PACKET frames,
      # and forwarding is disabled so a lab router cannot use the container
      # uplink.
      options = "--device /dev/kvm --device /dev/net/tun --cap-add NET_ADMIN --cap-add NET_RAW --sysctl net.ipv4.ip_forward=0";
      mountStateDirectories = true;
      mountDockerSocket = true;
    };
  };

  services.comin = {
    enable = true;
    exporter.listen_address = "127.0.0.1";
    remotes = [{
      name = "origin";
      url = "https://github.com/antoncuranz/nix-config.git";
      branches.main.name = "main";
      branches.testing.name = "";
      poller.period = 600;
    }];
  };
  systemd.services.comin.unitConfig.RequiresMountsFor = "/var/lib/comin";

  nix.settings = {
    extra-substituters = [ "https://antoncuranz.cachix.org" ];
    extra-trusted-public-keys = [ "antoncuranz.cachix.org-1:x5CEEQw2qfTLTKzuyvmW8D5DAd5RHtQ1EJvm1uDUTK4=" ];
  };

  # hardware
  boot.initrd.availableKernelModules = [ "xhci_pci" "ahci" "nvme" "usbhid" "usb_storage" "sd_mod" ];
  # Use the latest kernel available in the pinned nixpkgs release, with
  # OpenZFS 2.4 for compatibility with the newest kernel series.
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.zfs.package = pkgs.zfs_2_4;

  boot.kernelModules = [ "kvm-intel" "r8125" ];
  boot.blacklistedKernelModules = [ "r8169" ];
  boot.extraModulePackages = [
    config.boot.kernelPackages.r8125
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  # enable AMT serial console
  systemd.services."serial-getty@ttyS1" = {
    wantedBy = [ "multi-user.target" ];

    serviceConfig.ExecStart = [
      ""
      "${pkgs.util-linux}/bin/agetty 115200 ttyS1 vt100"
    ];
  };

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "23.11"; # Did you read the comment?
}
