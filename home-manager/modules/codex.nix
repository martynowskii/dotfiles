{ config, lib, pkgs, ... }:

let
  unstable = import (builtins.fetchTarball
    "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.xz"
  ) {};
in
{
  home.packages = [ unstable.codex pkgs.bash pkgs.jq pkgs.git pkgs.gnugrep pkgs.coreutils ]
    ++ lib.optional pkgs.stdenv.hostPlatform.isLinux pkgs.bubblewrap;

  home.activation.codexConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${lib.getExe pkgs.rsync} -rlpc --chmod=u=rwX,go= \
      ${../../agents}/ "${config.home.homeDirectory}/.codex/"
  '';
}
