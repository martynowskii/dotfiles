{ lib, ... }:

{
  imports = [ ../modules/common.nix ];

  home.stateVersion = "26.05";
  home.sessionPath = lib.mkBefore [ "$HOME/tools" ];

  programs.zsh.initContent = lib.mkMerge [
    (lib.mkBefore ''
      if [[ -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
        source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
      fi
    '')
    (lib.mkAfter ''
      typeset -U path
      path=("$HOME/tools" "''${path[@]}")
    '')
  ];

  home.sessionVariables = {
    HM_CONFIG = toString ./work-laptop.nix;
  };
}
