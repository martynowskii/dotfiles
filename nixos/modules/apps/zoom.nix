# Zoom для видеозвонков, из nixpkgs.
{ ... }:

{
  nixpkgs.config.allowUnfree = true;

  programs.zoom-us.enable = true;
}
