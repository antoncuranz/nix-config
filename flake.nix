{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/release-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    impermanence.url = "github:nix-community/impermanence";
    
    comin = {
      url = "github:nlewo/comin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvirt = {
      url = "github:AshleyYakeley/NixVirt/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:LnL7/nix-darwin/nix-darwin-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nix-darwin, disko, home-manager, nixvim, ... }@inputs:
  let
    sshKeys = import ./public-keys.nix;
  in {
    # Local packages not (yet) in nixpkgs. Exposed so they can be built on their
    # own and bumped by nix-update (see .github/workflows/update-packages.yml).
    packages.aarch64-darwin = {
      lighter = nixpkgs.legacyPackages.aarch64-darwin.callPackage ./darwin/lighter/package.nix { };
      orca = nixpkgs.legacyPackages.aarch64-darwin.callPackage ./darwin/orca/package.nix { };
      intellij-server = (import nixpkgs { system = "aarch64-darwin"; config.allowUnfree = true; }).callPackage ./darwin/intellij-server/package.nix { };
    };

    nixosConfigurations.serverton = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs sshKeys; };
      modules = [
        ./hosts/serverton
        ./disko/zroot.nix
        ./nixos

        disko.nixosModules.disko
        inputs.comin.nixosModules.comin
        inputs.sops-nix.nixosModules.sops
      ];
    };

    darwinConfigurations.macbook = nix-darwin.lib.darwinSystem {
      specialArgs = { inherit inputs; };
      modules = [
        ./hosts/macbook
        ./darwin

        home-manager.darwinModules.home-manager
        nixvim.nixDarwinModules.nixvim
        inputs.sops-nix.darwinModules.sops
      ];
    };

    darwinConfigurations.workbook = nix-darwin.lib.darwinSystem {
      specialArgs = { inherit inputs; };
      modules = [
        ./hosts/workbook
        ./darwin

        home-manager.darwinModules.home-manager
        nixvim.nixDarwinModules.nixvim
      ];
    };
  };
}
