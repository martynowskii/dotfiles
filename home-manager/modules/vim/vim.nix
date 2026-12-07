{ config, ... }:

{
  home.file.".vim/vimrc".source =
    config.lib.file.mkOutOfStoreSymlink (toString ./vimrc.vim);
}
