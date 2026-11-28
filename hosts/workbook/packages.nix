{ config, lib, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    glab
    jira-cli-go
    jdk25
    pnpm
    editorconfig-checker
    yamllint
    hadolint
    ansible-lint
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
