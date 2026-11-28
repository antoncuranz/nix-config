{ ... }:

{
  imports = [ ../../darwin/home.nix ];

  home.sessionPath = [ "$HOME/.local/bin" ];
  home.shellAliases = {
    vzf = "vim $(fzf --preview 'bat -n --color=always --theme=ansi {}')";
    rebuild = "sudo darwin-rebuild switch --flake '/Users/ant0n/Developer/nix-config#workbook'";
  };
  programs.fish.completions.mcs = ''
    mcs completion fish | source
  '';
  programs.git.settings.user.email = "anton.curanz@stackmeister.com";
}
