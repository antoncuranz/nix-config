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
      "nvme/Backup"
      "nvme/Samba"
    ];
    hdd-replication.enable = true;
    restic.enable = true;
  };

  boot.remote-unlock.enable = true;
  samba.enable = true;
  impermanence.enable = true;
  virtualization.enable = true;
  agentAccess.enable = true;

  forgejoRunner = {
    enable = true;
    uuid = "9232506b-3aa4-4eab-8256-e7b66756972d";
    stateDirectories = [ "vyos-lts" ];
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

  boot.initrd.availableKernelModules = [ "xhci_pci" "ahci" "nvme" "usbhid" "usb_storage" "sd_mod" ];
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.zfs.package = pkgs.zfs_2_4;

  boot.kernelModules = [ "kvm-intel" "r8125" ];
  boot.blacklistedKernelModules = [ "r8169" ];
  boot.extraModulePackages = [
    config.boot.kernelPackages.r8125
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  systemd.services."serial-getty@ttyS1" = {
    wantedBy = [ "multi-user.target" ];

    serviceConfig.ExecStart = [
      ""
      "${pkgs.util-linux}/bin/agetty 115200 ttyS1 vt100"
    ];
  };

  system.stateVersion = "23.11";
}
