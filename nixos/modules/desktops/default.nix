{ config, lib, pkgs, ... }:

{
  imports = [
    ./gnome.nix
    ./twm.nix
  ];

  programs.niri.enable = true;
  environment.systemPackages = [ pkgs.xwayland-satellite ];

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    QT_QPA_PLATFORM = "wayland;xcb";
    # gtk3 заставляет Qt рисовать свой GTK-диалог мимо портала,
    # из-за чего telegram не звал termfilechooser.
    QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
  };

  services.greetd = {
    enable = true;
    settings.default_session = {
      command = lib.concatStringsSep " " [
        "${pkgs.tuigreet}/bin/tuigreet --time --cmd niri-session"
        "--sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
        "--xsessions ${config.services.displayManager.sessionData.desktops}/share/xsessions"
      ];
      user = "greeter";
    };
  };
}
