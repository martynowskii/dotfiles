# Офисный пакет и инструменты для чтения документов.
{ pkgs, ... }:

{
  # zaread подключает свой конвертер LibreOffice в apps/zaread.
  # Приложения по умолчанию задаёт mime.nix.
  home.packages = with pkgs; [
    (callPackage ../../apps/zaread { })
    onlyoffice-desktopeditors
    antiword           # .doc  -> текст
    pandoc             # .docx -> plain/markdown/latex
    zathura            # pdf, ps, djvu, epub, cbz + картинки
  ];
}
