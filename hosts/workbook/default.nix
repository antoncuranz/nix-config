{ config, lib, pkgs, inputs, ... }:

{
  imports = [
    ./packages.nix
  ];

  aerospace.devBuild = {
    url = "https://github.com/antoncuranz/nix-config/releases/download/aerospace-dev-9bb23237abad0e2140d8ce009080741d037702ef/AeroSpace-v0.0.0-SNAPSHOT.zip";
    hash = "sha256-gkLG5z6voj5nBTJVZU7y5LmpC7A62EiPZ6IQJTnFaZs=";
  };

  orca.defaultTuiAgent = "claude";

  home-manager.users."ant0n" = import ./home.nix;

  ids.gids.nixbld = 350;
}
