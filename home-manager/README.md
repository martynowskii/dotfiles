# Home Manager

## Подготовка Ubuntu и macOS

На Ubuntu сначала установи системный Zsh, особенно если для SSH-входа уже выбран
`/usr/bin/zsh`. SSH проверяет этот путь до загрузки настроек Home Manager.

```sh
sudo apt install zsh
```

На чистой Ubuntu или macOS установи Nix. Эта команда ставит версию 2.36.0,
которая используется на рабочем Mac. После установки открой новый терминал.

```sh
curl -fsSL https://releases.nixos.org/nix/nix-2.36.0/install | sh -s -- --daemon
```

## Установка Home Manager

Релиз Home Manager должен совпадать с релизом канала **Nixpkgs**. Для этих
профилей оба канала используют 26.05. У самого пакетного менеджера Nix
отдельная нумерация версий. [Инструкция Home Manager](https://nix-community.github.io/home-manager/installation/standalone.html)

На Ubuntu добавь канал Nixpkgs под своим пользователем:

```sh
nix-channel --add https://channels.nixos.org/nixos-26.05 nixpkgs
nix-channel --update nixpkgs
```

На macOS используй канал для Darwin:

```sh
nix-channel --add https://channels.nixos.org/nixpkgs-26.05-darwin nixpkgs
nix-channel --update nixpkgs
```

Затем установи Home Manager под своим пользователем. На NixOS с системным
каналом 26.05 начни сразу с этого шага.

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
