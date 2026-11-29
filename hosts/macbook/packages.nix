{ config, lib, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    unstable.talosctl
    unstable.virt-manager
    android-tools
    scrcpy
  ];

  homebrew = {
    masApps = {
      "1Password for Safari" = 1569813296;
      "The Unarchiver" = 425424353;
      "WireGuard" = 1451685025;
    };
  };
}
