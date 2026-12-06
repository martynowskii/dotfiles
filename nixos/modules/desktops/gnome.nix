{ pkgs, ... }:

let
  mediaKeys = "org/gnome/settings-daemon/plugins/media-keys";
  terminalShortcut = "${mediaKeys}/custom-keybindings/foot";
in
{
  services.desktopManager.gnome.enable = true;
  services.gnome.core-apps.enable = false;

  # GNOME запускает IBus сам. Общий XDG-автозапуск с --xim вызывает предупреждение в Niri.
  systemd.user.services."app-ibus\\x2ddaemon@autostart" = {
    overrideStrategy = "asDropin";
    serviceConfig.ExecCondition = ''${pkgs.systemd}/lib/systemd/systemd-xdg-autostart-condition "" niri'';
  };

  environment.systemPackages = [ pkgs.xdg-terminal-exec ];
  environment.etc."xdg/gnome-xdg-terminals.list".text = ''
    /execarg_default:foot.desktop:--
    foot.desktop
  '';

  programs.dconf.profiles.user.databases = [
    {
      settings = {
        "org/gnome/shell/keybindings" = {
          toggle-application-view = [ "<Super>a" "<Control>space" ];
          toggle-overview = [ "<Super>Tab" ];
        };
        "org/gnome/desktop/wm/keybindings" = {
          close = [ "<Alt>F4" "<Super>w" ];
          switch-applications = [ "<Alt>Tab" ];
        };
        "${mediaKeys}".custom-keybindings = [ "/${terminalShortcut}/" ];
        "${terminalShortcut}" = {
          name = "Foot";
          command = "${pkgs.foot}/bin/foot";
          binding = "<Super>t";
        };
      };
    }
  ];
}
