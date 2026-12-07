# Что происходит внутри вложенного дисплея: оконный менеджер и сам NX.
#
# NX опознаёт три WM по _NET_WM_NAME (Metacity, KWin, GNOME Shell). На
# раскладку панелей это, как выяснилось, не влияет, но metacity — единственный
# протестированный Siemens вариант. Настройки рамок подобраны замерами.
{ pkgs, nx }:

let
  # Композитор включён, но его тень убрана: без композитора окна мелькают при
  # изменении размера, а тень добавляла к рамке 26 пикселей и разносила
  # раскладку NX. Борт по бокам и снизу — чтобы окно было за что ухватить.
  gtkCss = pkgs.writeText "nx-metacity.css" ''
    decoration, decoration:backdrop {
      margin: 0 @border@px @border@px @border@px;
      box-shadow: none;
      border-radius: 0;
    }
    .titlebar, headerbar,
    .titlebar.default-decoration, headerbar.default-decoration {
      min-height: 0; padding: 0 2px; border-width: 0;
    }
    .titlebar label.title, headerbar label.title {
      font-size: 9px; padding: 0; margin: 0;
    }
    .titlebar button.titlebutton, headerbar button.titlebutton,
    .titlebar button.titlebutton image, headerbar button.titlebutton image {
      min-height: 0; min-width: 0; padding: 0; margin: 0; border-width: 0;
    }
  '';

  settings = pkgs.writeText "nx-metacity-keyfile" ''
    [org/gnome/metacity]
    compositor='xrender'
    placement-mode='center'
  '';

  session = pkgs.writeShellApplication {
    name = "nx-session";
    runtimeInputs = with pkgs; [ coreutils gnused gnugrep xprop xsetroot metacity ];
    text = ''
      export XDG_DATA_DIRS="${pkgs.metacity}/share:${pkgs.gsettings-desktop-schemas}/share''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"

      # NX_FRAME_BORDER — ширина борта, за который окно тянут мышью.
      border="''${NX_FRAME_BORDER:-8}"
      case "$border" in "" | *[!0-9]*) border=8 ;; esac

      # Подменный XDG_CONFIG_HOME на одну команду: настройки увидит только
      # metacity, настоящий dconf не трогаем.
      cfg=$(mktemp -d)
      mkdir -p "$cfg/glib-2.0/settings" "$cfg/gtk-3.0"
      cp ${settings} "$cfg/glib-2.0/settings/keyfile"
      sed "s/@border@/$border/g" ${gtkCss} > "$cfg/gtk-3.0/gtk.css"

      # Корневое окно иначе чёрное с мусором, и оно вспыхивает в щелях между
      # окнами при изменении размеров.
      xsetroot -solid '#b3b3b3' || true

      GSETTINGS_BACKEND=keyfile XDG_CONFIG_HOME="$cfg" metacity &
      wm_pid=$!

      # INT/TERM/HUP наравне с EXIT: по Ctrl-C bash не выполняет EXIT-ловушку,
      # и каталоги остались бы висеть.
      cleanup() {
        kill "$wm_pid" 2>/dev/null || true
        rm -rf "$cfg"
      }
      trap cleanup EXIT INT TERM HUP

      # Ради metacity всё и затевалось, поэтому ждём, пока он объявит себя.
      for _ in $(seq 1 50); do
        xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q '0x' && break
        if ! kill -0 "$wm_pid" 2>/dev/null; then
          echo "nx-session: metacity не поднялся" >&2
          exit 1
        fi
        sleep 0.1
      done

      # Без exec: иначе потеряется ловушка и metacity останется висеть.
      ${nx}/bin/nx "$@"
    '';
  };
in
"${session}/bin/nx-session"
