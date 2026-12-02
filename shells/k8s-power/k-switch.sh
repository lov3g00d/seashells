#!/usr/bin/env bash
set -euo pipefail

C_K8S=$'\033[35m'
C_RESET=$'\033[0m'
C_BOLD=$'\033[1m'
C_DIM=$'\033[2m'
if [[ -n "${NO_COLOR:-}" ]]; then
  C_K8S="" C_RESET="" C_BOLD="" C_DIM=""
fi

k_switch() {
  local contexts
  contexts=$(kubectx)

  if [[ -z "$contexts" ]]; then
    printf 'No contexts found in kubeconfig\n' >&2
    return 1
  fi

  local context
  context=$(fzf --ansi --header="Select Context" --reverse --border=rounded <<<"$contexts") || return 0

  local namespaces
  namespaces=$(kubectl --context "$context" get namespaces -o name)

  local namespace
  namespace=$(sed 's/^namespace\///' <<<"$namespaces" | fzf --ansi --header="Select Namespace" --reverse --border=rounded) || return 0

  kubectx "$context" >&2
  kubens "$namespace" >&2

  printf '\n%s ❯ Context: %s | Namespace: %s%s\n' "$C_K8S" "$context" "$namespace" "$C_RESET" >&2
  printf 'Starting stern for all pods in %s...\n' "$namespace" >&2

  stern . --context "$context" -n "$namespace"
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
