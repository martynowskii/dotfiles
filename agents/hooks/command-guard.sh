#!/usr/bin/env bash
# Codex PreToolUse hook. Exit 2 reports a blocking error to Codex.
set -u
for program in jq git grep cat; do
  command -v "$program" >/dev/null || { echo "Missing hook dependency: $program" >&2; exit 2; }
done

payload=$(cat)
cmd=$(printf '%s' "$payload" | jq -r '.tool_input.command // ""')
cwd=$(printf '%s' "$payload" | jq -r '.cwd // "."')

if [ -z "$cmd" ]; then
  exit 0
fi

deny() {
  jq -n --arg r "$1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $r
    }
  }'
  exit 0
}

# Reject literal sudo invocations before checking their arguments.
sudo_command='(^|[;&|(`])[[:space:]]*((command|exec|env|!|then|do)[[:space:]]+|[[:alpha:]_][[:alnum:]_]*=[^[:space:];&|]+[[:space:]]+)*([^[:space:];&|()]*/)?sudo([[:space:];&|()]|$)'
if printf '%s\n' "$cmd" | grep -Eq "$sudo_command"; then
  deny "Команда sudo отклонена. Для согласованной операции используй polkit: pkexec --disable-internal-agent /абсолютный/путь/к/программе [аргументы]. Пароль вводится в системном диалоге."
fi

# Additional credential names beyond the filesystem rules in config.toml.
credential_paths=(
  'id_(ecdsa|dsa)'
  '\.credentials\.json'
  '\.authinfo'
  '(secret|Secret|Secrets)\.(ya?ml|json|nix|toml|env)'
  '\.(pfx|jks|keystore)([[:space:]"'"'"']|$)'
  'age-key|keys\.txt'
)

for p in "${credential_paths[@]}"; do
  if printf '%s' "$cmd" | grep -Eq "$p"; then
    deny "Команда обращается к файлу с учётными данными (шаблон: ${p}). Чтение и копирование ключей, токенов и .env запрещено политикой агента. Если нужен сам факт наличия файла — спроси пользователя."
  fi
done

# --- 2. environment dumps -------------------------------------------------
env_dumps=(
  '(^|[;&|`][[:space:]]*)printenv([[:space:]]|$)'
  '(^|[;&|`][[:space:]]*)env([[:space:]]*$|[[:space:]]*[|>])'
  '(^|[;&|`][[:space:]]*)export[[:space:]]+-p([[:space:]]|$)'
  '\$\{?[A-Za-z_]*(TOKEN|SECRET|PASSWORD|PASSWD|API_?KEY|CREDENTIAL)'
)

for p in "${env_dumps[@]}"; do
  if printf '%s' "$cmd" | grep -Eq "$p"; then
    deny "Команда выгружает окружение или подставляет переменную с секретом (шаблон: ${p}). Значения токенов не должны попадать в контекст модели."
  fi
done

# --- 3. self-modification of the permission policy ------------------------
# The policy sources in this checkout can be writable.
policy_paths='agent/(config\.toml|AGENTS\.md|rules/|hooks/)|\.claude/(settings\.json|hooks/)|modules/claude(-settings)?\.nix'
mutating='(^|[[:space:]])(sed[[:space:]]+-i|tee|truncate|install|chmod|chown|ln|cp|mv|rm|dd|patch)([[:space:]]|$)|>>?[[:space:]]*[^|&[:space:]]'

if printf '%s' "$cmd" | grep -Eq "$policy_paths" &&
  printf '%s' "$cmd" | grep -Eq "$mutating"; then
  deny "Команда пытается изменить исходники или установленные файлы политики агента. Агент не правит правила, которые его ограничивают: опиши нужное изменение пользователю словами, он применит его сам. Чтение этих файлов не запрещено."
fi

# --- 4. credentials in a staged commit -----------------------------------
if printf '%s' "$cmd" | grep -Eq '(^|[;&|`][[:space:]]*)git[[:space:]]+([^;&|]*[[:space:]])?commit([[:space:]]|$)'; then
  staged=$(git -C "$cwd" diff --cached 2>/dev/null || true)
  if [ -n "$staged" ]; then
    leak_patterns=(
      '-----BEGIN [A-Z ]*PRIVATE KEY-----'
      'gh[pousr]_[A-Za-z0-9]{30,}'
      'sk-ant-[A-Za-z0-9_-]{20,}'
      'AKIA[0-9A-Z]{16}'
      'xox[abprs]-[A-Za-z0-9-]{10,}'
      'eyJ[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{15,}\.'
      '(api_?key|secret|token|password)[[:space:]]*[=:][[:space:]]*"'"'"'?[A-Za-z0-9/+_-]{20,}'
    )
    for p in "${leak_patterns[@]}"; do
      if printf '%s' "$staged" | grep -Eiq "^\+.*${p}"; then
        deny "В staged-диффе найдено похожее на живой секрет (шаблон: ${p}). Коммит остановлен: dotfiles уходит на публичный GitHub, утёкший оттуда токен уже не убрать. Убери значение из индекса и вынеси его в файл вне репозитория."
      fi
    done
  fi
fi

exit 0
