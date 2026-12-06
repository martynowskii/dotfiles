{ ... }:

let
  nixpkgsUnstable = import (builtins.fetchTarball
    "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.xz"
  ) {};
in
{
  home.packages = [
    nixpkgsUnstable.codex
  ];
}
