#!/usr/bin/env bash
set -euo pipefail

C_DATA=$'\033[34m'
C_RESET=$'\033[0m'
C_BOLD=$'\033[1m'
C_DIM=$'\033[2m'
if [[ -n "${NO_COLOR:-}" ]]; then
  C_DATA="" C_RESET="" C_BOLD="" C_DIM=""
fi

CONFIG="${CONNECT_DB_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/seashells/connect-db.conf}"

require_config() {
  [[ -f "$CONFIG" ]] && return 0
  printf 'No config at %s\n' "$CONFIG" >&2
  printf 'Add one alias per line: <alias> <url>\n' >&2
  printf 'Example: local-pg postgresql://postgres@localhost:5432/postgres\n' >&2
  return 1
}

list_aliases() {
  awk '!/^[[:space:]]*(#|$)/ { print $1 }' "$CONFIG"
}

lookup_alias() {
  awk -v want="$1" '!/^[[:space:]]*(#|$)/ && $1 == want { print $2; exit }' "$CONFIG"
}

connect_db() {
  require_config

  local alias="${1:-}"
  if [[ -z "$alias" ]]; then
    alias=$(list_aliases | fzf --header="Select Data Source" --reverse --border=rounded) || return 0
  else
    shift
  fi

  local url
  url=$(lookup_alias "$alias")

  if [[ -z "$url" ]]; then
    printf 'Alias "%s" not found in %s\n' "$alias" "$CONFIG" >&2
    printf 'Available aliases: %s\n' "$(list_aliases | paste -sd ' ' -)" >&2
    return 1
  fi

  case "$url" in
    postgres://*|postgresql://*)
      printf '%s ❯ Connecting to Postgres...%s\n' "$C_DATA" "$C_RESET" >&2
      pgcli "$url" "$@"
      ;;
    mysql://*)
      printf '%s ❯ Connecting to MySQL...%s\n' "$C_DATA" "$C_RESET" >&2
      mycli "$url" "$@"
      ;;
    redis://*|rediss://*)
      printf '%s ❯ Connecting to Redis...%s\n' "$C_DATA" "$C_RESET" >&2
      redis-cli -u "$url" "$@"
      ;;
    kafka://*)
      printf '%s ❯ Connecting to Kafka...%s\n' "$C_DATA" "$C_RESET" >&2
      if [[ $# -gt 0 ]]; then
        kcat -b "${url#kafka://}" "$@"
      else
        kcat -b "${url#kafka://}" -L
      fi
      ;;
    *)
      printf 'Unsupported URL scheme for alias "%s" in %s\n' "$alias" "$CONFIG" >&2
      return 1
      ;;
  esac
}

cmd_help() {
  cat <<EOF

  ${C_BOLD}🗄️  data-debug${C_RESET} ${C_DIM}- data plane interaction shell${C_RESET}

  ${C_DIM}COMMANDS${C_RESET}
    ${C_BOLD}connect-db${C_RESET}                  pick an alias (fzf)
    ${C_BOLD}connect-db <alias> [args]${C_RESET}   connect, extra args go to the client
    ${C_BOLD}connect-db help${C_RESET}             show this help

  ${C_DIM}CONFIG${C_RESET}
    $CONFIG
    one alias per line: <alias> <url>

  ${C_DIM}SCHEMES${C_RESET}
    postgres://, postgresql://   pgcli
    mysql://                     mycli
    redis://, rediss://          redis-cli
    kafka://host:port            kcat, lists metadata unless args are given

  ${C_DIM}TOOLS${C_RESET}
    pgcli, mycli, kcat, redis-cli

EOF
}

case "${1:-}" in
  help|-h|--help)  cmd_help ;;
  *)               connect_db "$@" ;;
esac
