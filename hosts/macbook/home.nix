{ lib, opAccountPath, ... }:

{
  imports = [ ../../darwin/home.nix ];

  home.shellAliases = {
    rebuild = "sudo darwin-rebuild switch --flake '/Users/ant0n/Developer/nix-config#macbook'";
    update = "nix flake update --flake '/Users/ant0n/Developer/nix-config'";
    "virt-manager-serverton" = "GSETTINGS_BACKEND=keyfile virt-manager --no-fork -c qemu+ssh://192.168.1.2/system";
  };
  programs.fish.shellInit = lib.mkBefore ''
    if test -r ${opAccountPath}
      set -gx OP_ACCOUNT (cat ${opAccountPath})
    end
  '';
  programs.git = {
    lfs.enable = true;
    settings.user.email = "anton@curanz.de";
  };
}
