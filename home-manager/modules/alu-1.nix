{ lib, pkgs, ... }:

let
  evmDir = /home/arthr/Documents/univer/evm;
  exe = evmDir + "/alu-1.exe";
  manual = builtins.path {
    path = evmDir + "/Методичка - модели АЛУ.pdf";
    name = "alu-1-manual.pdf";
  };

  # Общий сценарий запуска CompModel с именем exe и настройками для АЛУ.
  launcher = pkgs.writeText "alu-1-launcher.sh" (builtins.replaceStrings
    [ "CompModel.exe" "COMPMODEL_" "compmodel" ]
    [ "alu-1.exe" "ALU_1_" "alu-1" ]
    (builtins.readFile (evmDir + "/compmodel.sh")));

  launcherPath = lib.makeBinPath (with pkgs; [
    wineWow64Packages.stable
    xwayland
    xauth
    util-linux
    jq
    gawk
    coreutils
    diffutils
  ]);

  alu = pkgs.stdenvNoCC.mkDerivation {
    name = "alu-1";
    dontUnpack = true;
    nativeBuildInputs = [ pkgs.copyDesktopItems ];

    desktopItems = [
      (pkgs.makeDesktopItem {
        name = "alu-1";
        desktopName = "Модель АЛУ";
        exec = "alu-1";
        icon = "applications-education";
        categories = [ "Education" ];
        terminal = false;
      })
    ];

    installPhase = ''
      runHook preInstall
      install -Dm644 ${exe} "$out/share/alu-1/alu-1.exe"
      install -Dm644 ${manual} "$out/share/doc/alu-1/Методичка - модели АЛУ.pdf"
      mkdir -p "$out/bin"
      substitute ${launcher} "$out/bin/alu-1" \
        --subst-var-by path "${launcherPath}" \
        --subst-var-by app "$out/share/alu-1"
      chmod +x "$out/bin/alu-1"
      runHook postInstall
    '';
  };
in
{
  home.packages = [ alu ];
}
