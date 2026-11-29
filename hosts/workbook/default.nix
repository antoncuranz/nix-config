{ config, lib, pkgs, inputs, ... }:

{
  imports = [
    ./packages.nix
  ];

  home-manager.users."ant0n" = import ./home.nix;

  ids.gids.nixbld = 350;
}
