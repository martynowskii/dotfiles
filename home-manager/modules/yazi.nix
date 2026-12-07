{ config, lib, pkgs, ... }:

let
  linux = pkgs.stdenv.hostPlatform.isLinux;
  terminalOpener = desc: command: if !linux || !config.programs.foot.server.enable then {
    inherit desc;
    run = command;
    block = true;
  } else {
    inherit desc;
    run = ''
      if [ -n "$WAYLAND_DISPLAY" ]; then
        exec ${pkgs.foot}/bin/footclient ${command}
      fi
      exec alacritty -e ${command}
    '';
    orphan = true;
    for = "linux";
  };

  markdownBrowser = pkgs.writeShellScript "markdown-in-chromium" ''
    set -eu
    source_file=$(realpath -s -- "$1")
    preview=$(mktemp --suffix=.html)
    cd /
    if ! ${pkgs.pandoc}/bin/pandoc --from=markdown+rebase_relative_paths \
      --standalone --mathml --metadata "pagetitle=$(basename -- "$source_file")" \
      --output="$preview" -- "$source_file"; then
      rm -f -- "$preview"
      exit 1
    fi
    exec chromium "$preview"
  '';
in
{
  home.packages = [ pkgs.glow ];

  # Шаблон yazi в noctalia должен оставаться выключенным: он правит theme.toml
  # через sed -i и заменил бы симлинк из стора обычным файлом
  programs.yazi = {
    enable = true;

    initLua = ''
      -- Show the modification time between the built-in size and filename.
      Status:children_add(function(self)
        local hovered = self._current.hovered
        if not hovered or not hovered.cha.mtime then
          return ""
        end
        return os.date(" %Y-%m-%d %H:%M ", math.floor(hovered.cha.mtime))
      end, 2500, Status.LEFT)
    '';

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
    plugins.mount = lib.mkIf linux pkgs.yaziPlugins.mount;
    plugins.piper = pkgs.yaziPlugins.piper;

    keymap.mgr.prepend_keymap = [
      {
        on = "q";
        run = "close";
        desc = "Закрыть текущую вкладку или выйти из Yazi";
      }
      {
        on = "<C-c>";
        run = "quit";
        desc = "Выйти из Yazi";
      }
    ] ++ lib.optionals linux [
      {
        on = "M";
        run = "plugin mount";
        desc = "Диски";
      }
    ];

    settings = {
      mgr = {
        ratio = [ 1 2 3 ];
        sort_by = "mtime";
        sort_reverse = true;
        linemode = "mtime";
      };

      opener = {
        open = lib.mkIf linux [
          {
            run = "${pkgs.xdg-utils}/bin/xdg-open %s1";
            desc = "Open";
            orphan = true;
            for = "linux";
          }
        ];
        edit = [ (terminalOpener "Neovim" "nvim -- %s") ];
        markdown = [
          (terminalOpener "Vim" "vim -- %s")
          (terminalOpener "Glow" "${pkgs.glow}/bin/glow -p -- %s1")
        ] ++ lib.optionals linux [
          { desc = "Zathura (PDF)"; run = "zaread %s1"; orphan = true; }
          { desc = "ONLYOFFICE"; run = "onlyoffice-desktopeditors %s"; orphan = true; }
          { desc = "Chromium (HTML)"; run = "${markdownBrowser} %s1"; orphan = true; }
        ];
      };

      # file принимает часть zip за «Microsoft OOXML» (octet-stream), и правила
      # по mime их пропускают — поэтому ещё и по расширению
      plugin.prepend_previewers = [
        { url = "*.zip"; run = "archive"; }
        {
          url = "*.{md,markdown}";
          run = ''piper -- CLICOLOR_FORCE=1 ${pkgs.glow}/bin/glow -w "$w" -s dark -- "$1"'';
        }
      ];
      open.prepend_rules = [
        { url = "*.{md,markdown}"; use = [ "edit" "markdown" "reveal" ]; }
        { url = "*.zip"; use = [ "extract" "reveal" ]; }
      ];
    };

    enableZshIntegration = false;
  };
}
