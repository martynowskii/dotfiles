# zaread — открывает документ в zathura, отрендерив его в PDF и положив
# результат в ~/.cache/zaread. https://github.com/paoloap/zaread
#
# В nixpkgs его нет, поэтому собираем здесь.
{ lib
, stdenvNoCC
, fetchFromGitHub
, makeWrapper
, writeShellScriptBin
, zathura
, libreoffice-still
, file
, coreutils
, md2pdf
, typst
, calibre
}:

let
  # soffice на каждый запуск жалуется на отсутствующую Java, OpenCL и свой
  # одноразовый профиль, хотя конвертация удаётся. Выбрасываем именно эти
  # строки, а не весь вывод: по коду возврата судить нельзя — на
  # несуществующем файле soffice тоже отдаёт ноль, так что «молчать при
  # успехе» означало бы проглотить и настоящую ошибку.
  quietSoffice = writeShellScriptBin "soffice" ''
    ${libreoffice-still}/bin/soffice "$@" 2>&1 \
      | grep -vE '^(warn|info):|^javaldx:|^convert .* using filter : ' >&2
    exit "''${PIPESTATUS[0]}"
  '';
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "zaread";
  version = "1.5.0";

  src = fetchFromGitHub {
    owner = "paoloap";
    repo = "zaread";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Q6Fs9WNr/xm1t0rhWtxriO9ifEcUTdMCBNpgLMvJCDE=";
  };

  nativeBuildInputs = [ makeWrapper ];
  patches = [ ./markdown.patch ];

  # Первая цель в Makefile — install с DEST=/usr, так что безцелевой make
  # из стандартной сборки лезет мимо store.
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    make install DEST=$out
    # quietSoffice раньше LibreOffice: command -v soffice должен найти обёртку.
    wrapProgram $out/bin/zaread --prefix PATH : ${lib.makeBinPath [
      quietSoffice zathura libreoffice-still file coreutils md2pdf typst calibre
    ]}
    runHook postInstall
  '';

  meta = {
    description = "Лёгкий просмотрщик документов поверх zathura";
    homepage = "https://github.com/paoloap/zaread";
    license = lib.licenses.gpl3Only;
    mainProgram = "zaread";
    platforms = lib.platforms.unix;
  };
})
