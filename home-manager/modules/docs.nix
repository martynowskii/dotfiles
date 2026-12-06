# Чтение документов: zaread рендерит их в PDF силами LibreOffice и
# открывает в zathura.
{ pkgs, ... }:

{
  # zaread собирается в apps/, здесь только подключение — как у pa9 и
  # siemens-nx. Чем открывать .docx по двойному щелчку, решает mime.nix:
  # это свойство машины, а не программы.
  home.packages = with pkgs; [
    (callPackage ../../apps/zaread { })
    libreoffice-still  # им zaread и конвертирует; заодно доступен сам
    antiword           # .doc  -> текст
    pandoc             # .docx -> plain/markdown/latex
    zathura            # pdf, ps, djvu, epub, cbz + картинки
  ];
}
