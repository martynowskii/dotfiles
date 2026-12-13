# Codex

`config.toml` задаёт модель, интерфейс и права песочницы. `agents/AGENTS.md` содержит глобальные инструкции, а `AGENTS.md` в корне репозитория — правила проекта. Правила команд для запуска вне песочницы лежат в `rules/default.rules`, а `hooks.json` подключает Bash-хук `hooks/command-guard.sh`.

## Запуск без Nix

Для проверки из корня репозитория:

```sh
(
  export CODEX_HOME="$(mktemp -d)"
  cp -R agents/. "$CODEX_HOME/" && codex
)
```

Для хука нужны Bash, jq, Git, grep и coreutils. При первом запуске проверь его через `/hooks`.

По умолчанию Codex использует `~/.codex/`. Там же хранятся данные входа, история, сессии и базы. Держи этот каталог вне Git.

## Home Manager

При каждом `home-manager switch` всё содержимое `agents/` копируется в `~/.codex/`. Одноимённые файлы заменяются целиком, включая `config.toml`. Постоянные изменения вноси в `agents/`. История, сессии и другие файлы, которых нет в источнике, остаются на месте.

Пока модуль Home Manager берёт конфиг из `../../agents` относительно `home-manager/modules/codex.nix`. План для общей конфигурации Home Manager, Neovim, zsh, tmux и приложений — передавать путь через `extraSpecialArgs.agentsConfigDir`: каталог `agents/` из dotfiles на `my-laptop` и `my-vm`, локальный каталог рабочего конфига на `work-laptop` и `work-vm`. Конфигурация NixOS выбирается отдельно.
