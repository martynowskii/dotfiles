{ config, lib, pkgs, ... }:

let
  irCamera = config.machine.irCamera;
  emptyInput = pkgs.runCommandCC "pam-empty-input" { buildInputs = [ pkgs.pam ]; } ''
    mkdir -p "$out/lib/security"
    $CC -shared -fPIC -Wl,-z,defs -o "$out/lib/security/pam_empty_input.so" ${./pam-empty-input.c} -lpam
  '';
  unixOrder = config.security.pam.services.login.rules.auth.unix.order;
in
{
  # Без эмиттера ИК-сенсор отдаёт ровно нули. Его настройку нужно один раз
  # подобрать руками: sudo linux-enable-ir-emitter -d /dev/<node> configure
  services.linux-enable-ir-emitter = {
    enable = true;
    device = irCamera.node;
  };

  services.howdy = {
    enable = true;

    # Дефолт модуля — "required": лицо становится обязательным сразу для всех
    # PAM-сервисов, то есть в тёмной комнате это лок-аут.
    control = "sufficient";

    settings.video = {
      device_path = irCamera.path;
      frame_width = irCamera.width;
      frame_height = irCamera.height;

      # У ИК-камеры лицо снято на почти чёрном фоне, и дефолтные 60% режут
      # годные кадры: замеренные медиана 39%, максимум 65%.
      dark_threshold = 80;
    };
  };

  # Логин-кейринг gnome-keyring расшифровывается паролем, который кладёт в PAM
  # pam_unix. Пустить на экран входа лицо — значит оставить кейринг закрытым.
  security.pam.services.greetd.howdy.enable = false;

  security.pam.services.login = {
    allowNullPassword = lib.mkForce false;
    rules.auth = {
      empty-input = {
        order = unixOrder + 5;
        control = "requisite";
        modulePath = "${emptyInput}/lib/security/pam_empty_input.so";
      };
      howdy.order = unixOrder + 10;
    };
  };
  security.pam.services.polkit-1.howdy.enable = false;
}
