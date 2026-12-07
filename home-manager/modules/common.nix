{ config, lib, pkgs, ... }:

{
  imports = [
    ./nvim.nix
    ./vim/vim.nix
    ./yazi.nix
    ./zsh/zsh.nix
  ];

  home.username = lib.mkDefault (builtins.getEnv "USER");
  home.homeDirectory = lib.mkDefault (builtins.getEnv "HOME");

  programs.home-manager.enable = true;

  programs.tmux = {
    enable = true;
    keyMode = "vi";
    escapeTime = 10;
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    PAGER = "less -R";
  };

  home.sessionPath = [
    "$HOME/.local/bin"
    "$HOME/bin"
  ];

  home.packages = with pkgs; [
    bat
    ripgrep
    tree
    unzip
  ];
}
