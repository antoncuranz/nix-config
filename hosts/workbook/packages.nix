{ config, lib, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    glab
    sshuttle
    unstable.k6
  ];

  homebrew = {
    casks = [
      "obsidian"
      "scroll-reverser"
    ];
  };
}
