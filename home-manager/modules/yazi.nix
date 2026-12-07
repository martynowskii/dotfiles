{ lib, pkgs, ... }:

{
  # Шаблон yazi в noctalia должен оставаться выключенным: он правит theme.toml
  # через sed -i и заменил бы симлинк из стора обычным файлом
  programs.yazi = {
    enable = true;

    # Цвета — встроенные в yazi. Ниже только то, что гасит скругления:
    # по умолчанию во всех этих ключах U+E0B6/U+E0B4
    theme = {
      indicator.padding = {
        open = "";
        close = "";
      };

      status = {
        sep_left = {
          open = "";
          close = "";
        };
        sep_right = {
          open = "";
          close = "";
        };
      };

      tabs = {
        sep_inner = {
          open = "";
          close = "";
        };
        sep_outer = {
          open = "";
          close = "";
        };
      };
    };

    # Работает через udisksctl — services.udisks2 в nixos/modules/components.nix
    plugins.mount = lib.mkIf pkgs.stdenv.hostPlatform.isLinux pkgs.yaziPlugins.mount;

    keymap.mgr.prepend_keymap = lib.optionals pkgs.stdenv.hostPlatform.isLinux [
      {
        on = "M";
        run = "plugin mount";
        desc = "Диски";
      }
    ];

    settings = {
      opener = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        open = [
          {
            run = "${pkgs.xdg-utils}/bin/xdg-open %s1";
            desc = "Open";
            orphan = true;
            for = "linux";
          }
        ];
        edit = [
          {
            run = ''
              if [ -n "$WAYLAND_DISPLAY" ]; then
                exec ${pkgs.foot}/bin/footclient nvim -- %s
              fi
              exec alacritty -e nvim -- %s
            '';
            desc = "Neovim";
            orphan = true;
            for = "linux";
          }
        ];
      };

      # file принимает часть zip за «Microsoft OOXML» (octet-stream), и правила
      # по mime их пропускают — поэтому ещё и по расширению
      plugin.prepend_previewers = [
        { url = "*.zip"; run = "archive"; }
      ];
      open.prepend_rules = [
        { url = "*.zip"; use = [ "extract" "reveal" ]; }
      ];
    };

    enableZshIntegration = false;
  };
}
