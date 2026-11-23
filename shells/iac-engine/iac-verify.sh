#!/usr/bin/env bash
set -euo pipefail

# === Colors ===
C_IAC=$'\033[32m'
C_RESET=$'\033[0m'
C_BOLD=$'\033[1m'
C_DIM=$'\033[2m'

# === Logic ===

has_cloud_identity() {
  local status
  status=$(cloud status)
  awk '
    /^=== Kubernetes ===/ { exit }
    /\[ok\]/ { ok = 1 }
    END { exit !ok }
  ' <<<"$status"
}

iac_verify() {
  if [[ $# -eq 0 ]]; then
    printf 'Usage: iac-verify <command> [args...]\n' >&2
    printf 'Example: iac-verify terraform plan\n' >&2
    return 1
  fi

  if ! has_cloud_identity; then
    printf '\n%s ❯ No active cloud identity found.%s\n' "$C_BOLD" "$C_RESET" >&2
    printf 'Please authenticate first:\n' >&2
    printf '  eval "%s"\n\n' "\$(cloud use <profile>)" >&2
    return 1
  fi

  printf '%s ❯ Identity verified. Executing: %s%s\n' "$C_IAC" "$*" "$C_RESET" >&2
  "$@"
}

cmd_help() {
  cat <<EOF

  ${C_BOLD}🏗️  iac-engine${C_RESET} ${C_DIM}- safe provisioning wrapper${C_RESET}

  ${C_DIM}COMMANDS${C_RESET}
    ${C_BOLD}iac-verify <cmd> [args]${C_RESET}   run a command after the identity check
    ${C_BOLD}iac-verify help${C_RESET}           show this help

  ${C_DIM}IDENTITY${C_RESET}
    Passes when ${C_BOLD}cloud status${C_RESET} reports [ok] for AWS, GCP or Azure.
    Activate one with ${C_BOLD}eval "\$(cloud use <name>)"${C_RESET}.

  ${C_DIM}TOOLS${C_RESET}
    terraform, terragrunt, ansible, cloud

EOF
}

case "${1:-}" in
  help|-h|--help)  cmd_help ;;
  *)               iac_verify "$@" ;;
esac
