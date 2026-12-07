{ config, lib, pkgs, ... }:

{
  programs.zsh = {
    enable = true;
    autocd = true;
    dotDir = "${config.home.homeDirectory}/.config/zsh";

    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    oh-my-zsh = {
      enable = true;
      theme = "";                    # тему рисует p10k
      plugins = [
        "git"
        # "sudo"                       # ESC ESC — префикс sudo к последней команде
        # "extract"                    # x archive.tar.gz — любой формат
        "colored-man-pages"
      ] ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ "command-not-found" ];
    };

    history = {
      path = "${config.xdg.dataHome}/zsh/history";
      size = 10000;
      ignoreDups = true;
    };

    shellAliases.open = lib.mkIf pkgs.stdenv.hostPlatform.isLinux "xdg-open";
    shellAliases.hms = ''
      HOME_MANAGER_BACKUP_EXT=backup HOME_MANAGER_BACKUP_OVERWRITE=1 home-manager -f "''${HM_CONFIG:?HM_CONFIG is unset. Open a new Zsh session.}" switch
    '';

    plugins = [
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
    ];

    initContent = lib.mkMerge [
      (lib.mkBefore ''
        if [[ -r "${config.xdg.cacheHome}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
          source "${config.xdg.cacheHome}/p10k-instant-prompt-''${(%):-%n}.zsh"
        fi
      '')
      ''

        ulimit -Sn 10240
        HISTFILE="${config.xdg.dataHome}/zsh/history"

        if [[ ! -S ''${SSH_AUTH_SOCK:-} && -S "$HOME/.ssh/ssh_auth_sock" ]]; then
          export SSH_AUTH_SOCK="$HOME/.ssh/ssh_auth_sock"
        fi

        source "${toString ./p10k.zsh}"

        source "${toString ./keybindings.zsh}"
      ''
    ];
  };
}
