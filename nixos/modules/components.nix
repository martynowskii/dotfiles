{ pkgs, ... }:

{
  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    git
    fastfetch
    ffmpeg
    file
    jq
    libimobiledevice
    wget
    wl-clipboard

    linux-enable-ir-emitter
    pciutils
    usbutils
    v4l-utils

    # Needed for appicons in noctalia
    tela-icon-theme
    kora-icon-theme
    papirus-icon-theme
    adwaita-icon-theme  # fallback
    hicolor-icon-theme  # required
    nwg-look            # theme switcher
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  programs = {
    # Чтобы zsh был доступен как login shell
    zsh.enable = true;
    zsh.shellAliases.nrs = "sudo nixos-rebuild switch";

    # Нужен для всех пользователей
    vim.enable = true;
  };

  # For "talking" with iphone
  services.usbmuxd.enable = true;

  # Монтирование без sudo, нужен плагину mount в yazi
  services.udisks2.enable = true;

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Разблокировка по лицу (howdy + ИК-подсветка) — ./face-unlock.nix
}
