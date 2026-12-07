# The Siemens NX desktop entry runs nx inside a rootful Xwayland session.
{ lib, pkgs, nx, session }:

let
  # NX просит шрифты интерфейса жёсткими XLFD вида -adobe-helvetica-…; без
  # этих каталогов Motif молча сваливается на "fixed".
  fontPath = lib.concatStringsSep "," [
    "${pkgs.font-adobe-75dpi}/share/fonts/X11/75dpi"
    "${pkgs.font-adobe-100dpi}/share/fonts/X11/100dpi"
    "${pkgs.font-misc-misc}/share/fonts/X11/misc"
  ];

  # Задаёт display, runtime, authfile, server_pid и ставит ловушку уборки.
  # Свой cookie вместо -ac: -ac открыл бы сервер любому локальному процессу.
  startDisplay = ''
    display=""
    for n in $(seq 10 40); do
      if [ ! -e "/tmp/.X11-unix/X$n" ] && [ ! -e "/tmp/.X$n-lock" ]; then
        display="$n"
        break
      fi
    done
    if [ -z "$display" ]; then
      echo "nx: свободного дисплея в диапазоне 10-40 нет" >&2
      exit 1
    fi

    runtime=$(mktemp -d)
    authfile="$runtime/Xauthority"
    xauth -q -f "$authfile" add ":$display" MIT-MAGIC-COOKIE-1 "$(mcookie)"

    server_pid=""
    cleanup() {
      [ -n "$server_pid" ] && kill "$server_pid" 2>/dev/null
      rm -rf "$runtime"
    }
    trap cleanup EXIT INT TERM HUP
  '';

  # Читает server_pid и display, заданные выше.
  waitForDisplay = server: ''
    for _ in $(seq 1 100); do
      if ! kill -0 "$server_pid" 2>/dev/null; then
        echo "nx: ${server} завершился, не подняв :$display" >&2
        exit 1
      fi
      [ -e "/tmp/.X11-unix/X$display" ] && break
      sleep 0.1
    done
    if [ ! -e "/tmp/.X11-unix/X$display" ]; then
      echo "nx: ${server} не поднял :$display за 10 секунд" >&2
      exit 1
    fi
  '';

  # Логический размер выхода определяет масштаб вложенного дисплея.
  outputSize = ''
    out=$(niri msg --json focused-output 2>/dev/null || true)
    logical=$(printf '%s' "$out" | jq -r '.logical | "\(.width)x\(.height)"' 2>/dev/null || true)
    case "$logical" in
      [0-9]*x[0-9]*) ;;
      *) logical=1645x1028
         echo "nx: niri не ответил, беру размер выхода $logical" >&2 ;;
    esac
  '';

  # Выключает полный экран не только на 0, но и на привычные false/no/off.
  fullscreenFlag = flag: ''
    case "''${NX_FULLSCREEN:-1}" in
      0 | no | false | off) fullscreen=() ;;
      *) fullscreen=(${flag}) ;;
    esac
  '';
in
pkgs.writeShellApplication {
  name = "nx";
  runtimeInputs = with pkgs; [ xwayland xauth util-linux coreutils jq ];
  text = ''
    # NX_NESTED=0 — запуск в хозяйском X-сервере, без прослойки.
    if [ "''${NX_NESTED:-1}" = 0 ]; then
      exec ${nx}/bin/nx "$@"
    fi

    ${outputSize}

    # Меньше логического размера — крупнее и мыльнее, больше — мельче и чётче.
    : "''${NX_GEOMETRY:=$logical}"

    # -fullscreen не спорит с -geometry: размер X-экрана остаётся наш.
    ${fullscreenFlag "-fullscreen"}

    ${startDisplay}

    Xwayland ":$display" \
      -auth "$authfile" \
      -geometry "$NX_GEOMETRY" \
      -fp "${fontPath}" \
      "''${fullscreen[@]}" &
    server_pid=$!

    ${waitForDisplay "Xwayland"}

    DISPLAY=":$display" XAUTHORITY="$authfile" ${session} "$@"
  '';
}
