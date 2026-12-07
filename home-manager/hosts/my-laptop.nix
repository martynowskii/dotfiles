{ lib, pkgs, ... }:

{
  imports = [
    ../modules/alu-1.nix
    ../modules/codex.nix
    ../modules/docs.nix
    ../modules/foot.nix
    ../modules/mime.nix
    ../modules/niri/niri.nix
    ../modules/common.nix
    ../modules/portals.nix
    ../modules/torrent.nix
  ];

  home.username = "arthr";
  home.homeDirectory = "/home/arthr";
  home.stateVersion = "26.05";

  home.sessionVariables = {
    HM_CONFIG = toString ./my-laptop.nix;
    DOTFILES_ARCADIA_GITSIGNS = "/home/martynovsky/arcadia/contrib/tier1/gitsigns.arc.nvim";
  };

  programs.obs-studio.enable = true;

  programs.chromium = {
    enable = true;
    commandLineArgs = [
      "--ozone-platform=wayland"
    ];
    extensions = [ { id = "ddkjiahejlhfcafbddmgiahcphecmpfh"; } ];
  };

  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "anydesk";

  home.packages = with pkgs; [
    anydesk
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
