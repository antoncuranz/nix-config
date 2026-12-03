{ config, lib, pkgs, inputs, ... }:

{
  imports = [
    ./packages.nix
  ];

  orca.defaultTuiAgent = "claude";

  home-manager.users."ant0n" = import ./home.nix;

  ids.gids.nixbld = 350;
}
