{ pkgs, ... }:

let
  dotfiles = toString ../../.;
in
{
  imports = [
    ../modules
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

  programs.obs-studio.enable = true;

  programs.chromium = {
    enable = true;
    commandLineArgs = [
      "--ozone-platform=wayland"
    ];
    extensions = [ { id = "ddkjiahejlhfcafbddmgiahcphecmpfh"; } ];
  };

  home.packages = with pkgs; [
    imv
    kdePackages.kdenlive
    mpv
    _7zz
    gcc
    gnumake
    python314
    telegram-desktop
    vim-full
  ];
}
