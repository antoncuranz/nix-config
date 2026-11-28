{ config, lib, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    # _1password-gui
    go-critic
    unstable.talosctl
    npm-check-updates
    unstable.virt-manager
    android-tools
    scrcpy
  ];

  homebrew = {
    # casks = [
    #   "obsidian"
    #   "telegram"
    #   "signal"
    #   "timemachineeditor"
    #   "scroll-reverser"
    # ];

     masApps = {
       "1Password for Safari" = 1569813296;
       "The Unarchiver" = 425424353;
       "WireGuard" = 1451685025;
    };
  };
}
