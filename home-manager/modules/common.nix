{ config, lib, pkgs, ... }:

let
  dotfiles = toString ../../.;
in
{
  imports = [
    ./nvim.nix
    ./sh-tools.nix
    ./zsh.nix
  ];

  home.username = lib.mkDefault (builtins.getEnv "USER");
  home.homeDirectory = lib.mkDefault (builtins.getEnv "HOME");

  programs.home-manager.enable = true;

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    PAGER = "less -R";
  };

  home.sessionPath = [
    "$HOME/.local/bin"
    "$HOME/bin"
  ];

  home.file.".vim/vimrc".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/vim/vimrc.vim";

  home.packages = with pkgs; [
    bat
    tree
    unzip
  ];
}
