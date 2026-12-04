{
  imports = [ ../modules/common.nix ];

  home.stateVersion = "26.05";

  home.sessionVariables = {
    HM_CONFIG = toString ./personal-vm.nix;
    DOTFILES_NVIM_OSC52 = "1";
  };
}
