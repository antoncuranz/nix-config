{ config, lib, pkgs, inputs, ... }:

{
  imports = [
    ./vim
    ./ghostty
    ./dops
    ./orca
    ./aerospace
    ./karabiner
    ./system-defaults.nix
    ./packages.nix
  ];

  nixpkgs.overlays = [ 
    (final: prev: {
      unstable = import inputs.nixpkgs-unstable {
        system = prev.stdenv.hostPlatform.system;
        config.allowUnfree = true;
      };
      # Not in nixpkgs yet; drop this once it is.
      lighter = final.callPackage ./lighter/package.nix { };
      # My fork of Orca; drop this once its changes are in an Orca release.
      orca = final.callPackage ./orca/package.nix { };
      # Not in nixpkgs.
      intellij-server = final.callPackage ./intellij-server/package.nix { };
    })
  ];

  vim.enable = true;
  karabiner.enable = true;
  ghostty.enable = true;
  dops.enable = true;

  aerospace = {
    enable = true;
    devBuild = {
      url = "https://github.com/antoncuranz/nix-config/releases/download/aerospace-dev-9bb23237abad0e2140d8ce009080741d037702ef/AeroSpace-v0.0.0-SNAPSHOT.zip";
      hash = "sha256-gkLG5z6voj5nBTJVZU7y5LmpC7A62EiPZ6IQJTnFaZs=";
    };
  };

  system.primaryUser = "ant0n";
  users.knownUsers = [ "ant0n" ];
  users.users.ant0n = {
    home = "/Users/ant0n";
    uid = 501;
    shell = pkgs.fish;
  };
  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  system.stateVersion = 4;
  nixpkgs.hostPlatform = "aarch64-darwin";
  homebrew.enable = true;

  programs.fish.enable = true;
  nixpkgs.config.allowUnfree = true;
  nix.settings = {
    experimental-features = "nix-command flakes";
    extra-substituters = [ "https://antoncuranz.cachix.org" ];
    extra-trusted-public-keys = [ "antoncuranz.cachix.org-1:x5CEEQw2qfTLTKzuyvmW8D5DAd5RHtQ1EJvm1uDUTK4=" ];
  };

  # system.activationScripts.postUserActivation.text = ''
  #   # Following line should allow us to avoid a logout/login cycle
  #   /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
  #   launchctl stop com.apple.Dock.agent
  #   launchctl start com.apple.Dock.agent
  # '';
}
