# Модель ЭВМ (CompModel) — учебная программа под Windows, идёт через wine.
#
# Пакет и сама программа лежат в репозитории univer, как и ПА9. Если каталога
# нет, пересборка системы упадёт на импорте — тогда просто убрать модуль из
# apps/default.nix.
{ pkgs, ... }:

let
  compmodelDir = /home/arthr/Documents/univer/evm;
  compmodel = pkgs.callPackage (compmodelDir + "/default.nix") { };
in
{
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = [ compmodel ];
}
