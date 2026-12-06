{ pkgs, ... }:

let
  twm = pkgs.tab-window-manager.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ./twm-utf8-titles.patch
      ./twm-alacritty-focus.patch
      ./twm-fit-windows.patch
      ./twm-keyboard-menus.patch
    ];
  });

  alacritty = pkgs.alacritty.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./alacritty-x11-ime.patch ];
  });

  configureDisplays = pkgs.writeShellApplication {
    name = "twm-configure-displays";
    runtimeInputs = with pkgs; [ coreutils gnugrep xrandr ];
    text = ''
      read_display_state() {
        lid=open
        if [[ -r /proc/acpi/button/lid/LID0/state ]]; then
          read -r _ lid < /proc/acpi/button/lid/LID0/state || lid=open
        fi

        external=disconnected
        for connector in /sys/class/drm/card*-DP-1/status; do
          if [[ -r "$connector" ]] && read -r status < "$connector" && [[ "$status" == connected ]]; then
            external=connected
            break
          fi
        done
      }

      configure_layout() {
        local layout
        layout=$(xrandr --query) || return 1
        if [[ "$external" == connected ]]; then
          grep -q '^DP-1 connected' <<< "$layout" || return 1
          if [[ "$lid" == closed ]]; then
            xrandr --output eDP-1 --off --output DP-1 --auto --primary --pos 0x0
            return
          fi
        fi
        grep -q '^eDP-1 connected' <<< "$layout" || return 1

        # 2880x1800 при 150% соответствует области 1920x1200.
        local laptop_width=1920
        local -a args=(--output eDP-1 --auto --primary --pos 0x0 --scale-from "''${laptop_width}x1200")
        if [[ "$external" == connected ]]; then
          args+=(--output DP-1 --auto --pos "''${laptop_width}x0")
        elif grep -q '^DP-1 ' <<< "$layout"; then
          args+=(--output DP-1 --off)
        fi
        xrandr "''${args[@]}"
      }

      read_display_state
      if [[ "''${1:-}" != --watch ]]; then
        configure_layout
        exit
      fi

      previous=
      while true; do
        state="$lid $external"
        if [[ "$state" != "$previous" ]] && configure_layout; then
          previous=$state
        fi
        sleep 2
        read_display_state
      done
    '';
  };

  terminal = pkgs.writeShellScript "twm-alacritty" ''
    export WINIT_X11_SCALE_FACTOR=1.0
    export XMODIFIERS=@im=local
    exec ${alacritty}/bin/alacritty --option font.size=9.0 "$@"
  '';
  browser = pkgs.writeShellScript "twm-chromium" ''
    exec chromium --ozone-platform=x11 "$@"
  '';

  screenshot = pkgs.writeShellScript "twm-screenshot" ''
    directory="$HOME/Pictures/Screenshots"
    ${pkgs.coreutils}/bin/mkdir -p "$directory" || exit 1
    exec ${pkgs.scrot}/bin/scrot "$directory/twm-%Y%m%d-%H%M%S.png"
  '';

  openFile = pkgs.writeShellApplication {
    name = "twm-open-file";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      selection=$(mktemp)
      trap 'rm -f -- "$selection"' EXIT
      ${terminal} --title "Choose a file" -e yazi --chooser-file "$selection"

      file=
      IFS= read -r file < "$selection" || [[ -n "$file" ]] || exit 0
      "$@" "$file"
    '';
  };

  wallpapers = pkgs.writeShellApplication {
    name = "twm-wallpapers";
    runtimeInputs = with pkgs; [ coreutils feh findutils ];
    text = ''
      directory="$HOME/Pictures/Wallpapers"
      delay_pid=
      stop() {
        if [[ -n "$delay_pid" ]]; then
          kill "$delay_pid" 2>/dev/null || true
        fi
        exit 0
      }
      trap stop HUP INT TERM

      wait_for_next_wallpaper() {
        sleep 900 &
        delay_pid=$!
        wait "$delay_pid"
        delay_pid=
      }

      while [[ -d "$directory" ]]; do
        mapfile -d "" -t images < <(
          find "$directory" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) -print0 |
            shuf -z
        )
        if (( ''${#images[@]} == 0 )); then
          wait_for_next_wallpaper
          continue
        fi

        for image in "''${images[@]}"; do
          # Один файл feh применяет к каждому монитору.
          feh --bg-fill --no-fehbg -- "$image" || true
          wait_for_next_wallpaper
        done
      done
    '';
  };

  # XFontSet в UTF-8-локали подбирает шрифты по набору символов.
  font = "-misc-fixed-medium-r-normal--14-130-75-75-c-70-*-*";
  titleFont = "-misc-fixed-bold-r-normal--14-130-75-75-c-70-*-*,${font}";
  twmConfig = pkgs.runCommand "twmrc" { } ''
    cat > "$out" <<'EOF'
    UsePPosition "non-zero"
    DontMoveOff

    TitleFont "${titleFont}"
    MenuFont "${font}"
    ResizeFont "${font}"
    IconFont "${font}"
    IconManagerFont "${font}"

    Color {
      BorderColor "#414752"
      DefaultBackground "#171a20"
      DefaultForeground "#e2e6ed"
      TitleBackground "#242830"
      TitleForeground "#eef0f5"
      MenuBackground "#1d2026"
      MenuForeground "#e6eaf0"
      MenuBorderColor "#414752"
      MenuTitleBackground "#2e343f"
      MenuTitleForeground "#eef0f5"
      IconBackground "#242830"
      IconForeground "#e2e6ed"
      IconBorderColor "#414752"
      IconManagerBackground "#1d2026"
      IconManagerForeground "#e6eaf0"
    }
    EOF

    sed -E -e '/^Color$/,/^}/d' \
      -e '/^(Title|Menu|Resize|Icon|IconManager)Font[[:space:]]/d' \
      -e '/^Button1 = : title : f.function "move-or-raise"$/d' \
      -e '/^"Xterm"[[:space:]]/c\"Applications" f.menu "Applications"' \
      ${twm}/share/X11/twm/system.twmrc >> "$out"
    cat >> "$out" <<'EOF'

    Function "move-or-focus" { f.move f.deltastop f.raise f.unfocus f.focus }
    Button1 = : title : f.function "move-or-focus"
    Button3 = : root : f.menu "TwmWindows"
    "Tab" = m : all : f.menu "TwmWindows"
    "t" = mod4 : all : f.exec "exec ${terminal} &"
    "space" = control : all : f.menu "Applications"
    "Print" = : all : f.exec "exec ${screenshot} &"

    menu "Applications" {
      "Applications" f.title
      "Alacritty" f.exec "exec ${terminal} &"
      "Chromium" f.exec "exec ${browser} &"
      "Telegram" f.exec "exec Telegram &"
      "Siemens NX" f.exec "exec env NX_NESTED=0 nx &"
      "Communication and downloads" f.menu "NetworkApps"
      "Engineering" f.menu "EngineeringApps"
      "LibreOffice" f.menu "OfficeApps"
      "Files and editors" f.menu "FileApps"
      "Media" f.menu "MediaApps"
      "Utilities" f.menu "UtilityApps"
    }

    menu "NetworkApps" {
      "Zoom" f.exec "exec zoom &"
      "qBittorrent" f.exec "exec qbittorrent &"
      "rTorrent" f.exec "exec ${terminal} -e rtorrent &"
    }

    menu "EngineeringApps" {
      "CompModel" f.exec "exec compmodel &"
      "PA9" f.exec "exec pa9 &"
    }

    menu "OfficeApps" {
      "LibreOffice" f.exec "exec libreoffice &"
      "Writer" f.exec "exec libreoffice --writer &"
      "Calc" f.exec "exec libreoffice --calc &"
      "Impress" f.exec "exec libreoffice --impress &"
      "Draw" f.exec "exec libreoffice --draw &"
      "Base" f.exec "exec libreoffice --base &"
      "Math" f.exec "exec libreoffice --math &"
    }

    menu "FileApps" {
      "Yazi" f.exec "exec ${terminal} -e yazi &"
      "Neovim" f.exec "exec ${terminal} -e nvim &"
      "Vim" f.exec "exec ${terminal} -e vim &"
      "GVim" f.exec "exec gvim -f &"
      "Zathura" f.exec "exec ${openFile}/bin/twm-open-file zathura &"
      "zaread" f.exec "exec ${openFile}/bin/twm-open-file zaread &"
      "Doc reader" f.exec "exec ${openFile}/bin/twm-open-file ${terminal} -e doc-reader &"
    }

    menu "MediaApps" {
      "imv" f.exec "exec ${openFile}/bin/twm-open-file imv-x11 &"
      "mpv" f.exec "exec ${openFile}/bin/twm-open-file mpv &"
    }

    menu "UtilityApps" {
      "Codex" f.exec "exec ${terminal} -e codex &"
      "GTK Settings" f.exec "exec nwg-look &"
      "IBus Preferences" f.exec "exec ibus-setup &"
      "Color Profile Viewer" f.exec "exec gcm-viewer &"
      "Rygel Preferences" f.exec "exec rygel-preferences &"
      "Camera controls" f.exec "exec qv4l2 &"
      "Video capture" f.exec "exec qvidcap &"
      "Howdy" f.exec "exec howdy-gtk &"
      "NixOS Manual" f.exec "exec nixos-help &"
    }
    EOF
  '';
in
{
  services.xserver = {
    enable = true;
    excludePackages = [ pkgs.xterm ];
    displayManager.startx.enable = true;

    windowManager.session = [
      {
        name = "twm";
        start = ''
          ${configureDisplays}/bin/twm-configure-displays || true
          ${pkgs.xsetroot}/bin/xsetroot -solid '#171a20' || true
          env -u WAYLAND_DISPLAY -u LC_ALL LC_CTYPE=en_US.UTF-8 \
            QT_QPA_PLATFORM=xcb GDK_BACKEND=x11 BROWSER="${browser}" \
            ${twm}/bin/twm -f "${twmConfig}" &
          waitPID=$!

          ${configureDisplays}/bin/twm-configure-displays --watch &
          displaysPID=$!
          ${wallpapers}/bin/twm-wallpapers &
          wallpaperPID=$!
          trap 'kill "$displaysPID" "$wallpaperPID" 2>/dev/null || true' EXIT
        '';
      }
    ];
  };

  services.libinput = {
    enable = true;
    touchpad.naturalScrolling = true;
  };

  environment.systemPackages = [
    alacritty
    twm
  ];
}
