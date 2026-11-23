#!/usr/bin/env bash
set -euo pipefail

# === Colors ===
C_K8S=$'\033[35m'
C_RESET=$'\033[0m'
C_BOLD=$'\033[1m'
C_DIM=$'\033[2m'

# === Logic ===

k_switch() {
  local context
  context=$(kubectx | fzf --ansi --header="Select Context" --reverse --border=rounded) || return 0

  local namespaces
  namespaces=$(kubectl --context "$context" get namespaces -o name)

  local namespace
  namespace=$(sed 's/^namespace\///' <<<"$namespaces" | fzf --ansi --header="Select Namespace" --reverse --border=rounded) || return 0

  kubectx "$context"
  kubens "$namespace"

  printf '\n%s ❯ Context: %s | Namespace: %s%s\n' "$C_K8S" "$context" "$namespace" "$C_RESET"
  printf 'Starting stern for all pods in %s...\n' "$namespace"

  stern . -n "$namespace"
}

cmd_help() {
  cat <<EOF

  ${C_BOLD}☸️  k8s-power${C_RESET} ${C_DIM}- SRE orchestration shell${C_RESET}

  ${C_DIM}COMMANDS${C_RESET}
    ${C_BOLD}k-switch${C_RESET}        pick a context and namespace, then tail its pods
    ${C_BOLD}k-switch help${C_RESET}   show this help

  ${C_DIM}TOOLS${C_RESET}
    kubectl, kubectx, kubens, helm, k9s, stern

EOF
}

case "${1:-}" in
  "")              k_switch ;;
  help|-h|--help)  cmd_help ;;
  *)               echo "Unknown: $1. Try 'k-switch help'" >&2; exit 1 ;;
esac
