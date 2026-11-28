{ config, lib, pkgs, inputs, ... }:

{
  imports = [
    ./packages.nix
  ];

  sops.defaultSopsFile = ../../secrets/secrets.enc.json;
  sops.defaultSopsFormat = "json";
  sops.age.keyFile = "/Users/ant0n/.config/sops/age/keys.txt";
  sops.secrets.opAccount.owner = "ant0n";
  home-manager.extraSpecialArgs = { inherit inputs; opAccountPath = config.sops.secrets.opAccount.path; };
  home-manager.users.ant0n = import ./home.nix;
  home-manager.backupFileExtension = "backup";

}
