# Home Manager

Для NixOS 26.05 или Nix с каналом nixpkgs 26.05 выполни команды под своим пользователем. На macOS и Ubuntu сначала установи Nix. [Инструкция Home Manager](https://home-manager.dev/manual/unstable/installation/standalone.html)

```sh
nix-channel --add https://github.com/nix-community/home-manager/archive/release-26.05.tar.gz home-manager
nix-channel --update home-manager
nix-shell '<home-manager>' -A install
```

## Профили

| Машина | Профиль |
| --- | --- |
| Личный ноутбук с NixOS | [my-laptop](hosts/my-laptop.nix) |
| Личная VM | [my-vm](hosts/my-vm.nix) |
| Рабочий Mac | [work-laptop](hosts/work-laptop.nix) |
| Рабочая Ubuntu-VM | [work-vm](hosts/work-vm.nix) |

У профилей общий набор утилит и настроек в `modules/common.nix`.
Новые профили по умолчанию берут имя пользователя и домашний каталог из
`USER` и `HOME`. Запускай Home Manager под своим пользователем.
Если Home Manager уже использовался на новой машине, перенеси в её профиль
текущее значение `home.stateVersion`.

## Первое применение

Клонируй репозиторий по SSH и перейди в каталог Home Manager.

```sh
git clone git@github.com:martynowskii/dotfiles.git ~/Documents/dotfiles
cd ~/Documents/dotfiles/home-manager
```

Команда ниже применяет профиль личного ноутбука. Для другой машины подставь
нужное имя из каталога `hosts/`. Если Home Manager сообщит о конфликте с существующим файлом,
сохрани этот файл перед повторным запуском.

```sh
home-manager -f ./hosts/my-laptop.nix switch
```

Открой новый сеанс Zsh. Профиль задаёт `HM_CONFIG`, поэтому затем достаточно
выполнить `hms` из любого каталога. Для обновления сначала выполни `git pull`
в репозитории. `hms` собирает и применяет конфигурацию за один запуск.

Конфиги Neovim, Vim и Niri ссылаются на файлы в клоне. Если переместишь клон,
повтори первое применение из нового каталога.

## Как добавить файл конфигурации

Например, чтобы установить `~/.config/myapp/config.toml`, положи исходный файл в
`modules/myapp/config.toml`. Рядом создай модуль `myapp.nix`
со следующим содержимым.

```nix
{
  xdg.configFile."myapp/config.toml".source = ./config.toml;
}
```

Добавь путь к модулю в существующий список `imports` в зависимости от того, где нужен файл.

- **Для одной машины** добавь `../modules/myapp/myapp.nix` в `hosts/<профиль>.nix`.
- **Для всех машин** добавь `./myapp/myapp.nix` в `modules/common.nix`.

Примени изменения командой `hms`.
