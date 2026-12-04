{ lib, pkgs, ... }:

let
  dotfiles = toString ../../.;
in
{
  imports = [
    ../modules/common.nix
    ../modules/foot.nix
    ../modules/niri.nix
  ];

  home.username = "arthr";
  home.homeDirectory = "/home/arthr";
  home.stateVersion = "26.05";

  home.sessionVariables = {
    HM_CONFIG = toString ./personal-laptop.nix;
    DOTFILES_ARCADIA_GITSIGNS = "/home/martynovsky/arcadia/contrib/tier1/gitsigns.arc.nvim";
  };

  programs.zsh.shellAliases.nrs = "sudo nixos-rebuild switch";
  programs.zsh.initContent = ''
    source "${dotfiles}/zsh/yandex.zsh"

    if [ -S "$HOME/.ssh/ssh_auth_sock" ]; then
      export SSH_AUTH_SOCK="$HOME/.ssh/ssh_auth_sock"
    fi
  '';

  programs.chromium = {
    enable = true;
    commandLineArgs = [
      "--ozone-platform=wayland"
    ];
  };

  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [
      "claude-code"
    ];

  home.packages = with pkgs; [
    claude-code
    gcc
    gnumake
    python314
    telegram-desktop
    vim-full
  ];
}
