{ pkgs, ... }:

let
  showmethekey = pkgs.showmethekey.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../patches/showmethekey-unicode.patch ];
  });
  schemaDir = "${showmethekey}/share/gsettings-schemas/showmethekey-${showmethekey.version}/glib-2.0/schemas";

  syncLayout = pkgs.writeShellApplication {
    name = "showmethekey-niri-layout";
    runtimeInputs = [ pkgs.glib pkgs.jq ];
    text = ''
      niri msg --json event-stream |
        jq --null-input --raw-output --unbuffered '
          foreach inputs as $event (null;
            if $event.KeyboardLayoutsChanged then
              $event.KeyboardLayoutsChanged.keyboard_layouts
            elif $event.KeyboardLayoutSwitched and . != null then
              .current_idx = $event.KeyboardLayoutSwitched.idx
            else
              .
            end;
            select($event.KeyboardLayoutsChanged or $event.KeyboardLayoutSwitched)
            | .names[.current_idx] // empty
          )
        ' |
        while IFS= read -r name; do
          case "$name" in
            'English (US)') layout=us ;;
            Russian) layout=ru ;;
            *) continue ;;
          esac

          gsettings --schemadir ${schemaDir} reset one.alynx.showmethekey variant
          gsettings --schemadir ${schemaDir} set one.alynx.showmethekey layout "$layout"
        done
    '';
  };
in
{
  home.packages = [ showmethekey ];

  systemd.user.services.showmethekey-niri-layout = {
    Unit = {
      Description = "Sync Show Me The Key with the Niri keyboard layout";
      After = [ "niri.service" ];
      PartOf = [ "niri.service" ];
    };
    Service = {
      ExecStart = "${syncLayout}/bin/showmethekey-niri-layout";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "niri.service" ];
  };
}
