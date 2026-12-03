#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

AWS_CONFIG="${AWS_CONFIG_FILE:-$HOME/.aws/config}"
GCP_CONFIG_DIR="${CLOUDSDK_CONFIG:-$HOME/.config/gcloud}/configurations"
AZURE_PROFILE="${AZURE_CONFIG_DIR:-$HOME/.azure}/azureProfile.json"

C_AWS=$'\033[33m'
C_GCP=$'\033[34m'
C_AZURE=$'\033[36m'
C_K8S=$'\033[35m'
C_RESET=$'\033[0m'
C_BOLD=$'\033[1m'
C_DIM=$'\033[2m'
if [[ -n "${NO_COLOR:-}" ]]; then
  C_AWS="" C_GCP="" C_AZURE="" C_K8S="" C_RESET="" C_BOLD="" C_DIM=""
fi

get_aws_value() {
  local profile="$1" key="$2"
  awk -v profile="$profile" -v key="$key" '
    /^\[/ { found = ($0 == "[profile " profile "]" || (profile == "default" && $0 == "[default]")); next }
    found && index($0, "=") {
      k = $0; sub(/[[:space:]]*=.*$/, "", k)
      if (k != key) next
      v = $0; sub(/^[^=]*=[[:space:]]*/, "", v); sub(/[[:space:]]+$/, "", v)
      print v; exit
    }
  ' "$AWS_CONFIG" 2>/dev/null
}

discover_aws() {
  [[ -f "$AWS_CONFIG" ]] || return 0
  awk '
    /^\[default\]/ { print "aws:default" }
    /^\[profile / { sub(/^\[profile +/, ""); sub(/\].*$/, ""); print "aws:" $0 }
  ' "$AWS_CONFIG" 2>/dev/null
}

discover_gcp() {
  local f
  for f in "$GCP_CONFIG_DIR"/config_*; do
    [[ -f "$f" ]] || continue
    echo "gcp:${f##*/config_}"
  done
}

discover_azure() {
  [[ -f "$AZURE_PROFILE" ]] || return 0
  jq -r '.subscriptions[].name // empty | "azure:" + .' "$AZURE_PROFILE" 2>/dev/null
}

discover_k8s() {
  kubectl config get-contexts -o name 2>/dev/null | sed 's/^/k8s:/'
}

discover_all() {
  discover_aws || true
  discover_gcp || true
  discover_azure || true
  discover_k8s || true
}

profile_details() {
  local entry="$1"
  local provider="${entry%%:*}"
  local name="${entry#*:}"

  case "$provider" in
    aws)
      echo "  aws ❯ $name"
      echo ""
      awk -v profile="$name" '
        /^\[/ { found = ($0 == "[profile " profile "]" || (profile == "default" && $0 == "[default]")); next }
        found && NF { print "  " $0 }
      ' "$AWS_CONFIG" 2>/dev/null
      ;;
    gcp)
      echo "  gcp ❯ $name"
      echo ""
      local cfg="$GCP_CONFIG_DIR/config_$name"
      [[ -f "$cfg" ]] && sed 's/^/  /' "$cfg" 2>/dev/null
      ;;
    azure)
      echo "  azure ❯ $name"
      echo ""
      jq -r --arg name "$name" '.subscriptions[] | select(.name == $name) | to_entries[] | "  \(.key): \(.value)"' "$AZURE_PROFILE" 2>/dev/null
      ;;
    k8s)
      echo "  k8s ❯ ${name##*/}"
      echo ""
      echo "  $name"
      echo ""
      kubectl config get-contexts "$name" 2>/dev/null | sed 's/^/  /'
      ;;
  esac
}

login_aws() {
  local name="$1"
  aws sts get-caller-identity --profile "$name" &>/dev/null || aws sso login --profile "$name" >&2
}

login_gcp() {
  local name="$1"
  gcloud auth print-access-token --configuration "$name" &>/dev/null || gcloud auth login --configuration "$name" >&2
}

login_azure() {
  local name="$1"
  az account get-access-token --subscription "$name" &>/dev/null || az login >&2
  az account set --subscription "$name" >&2
}

use_profile() {
  local entry="$1"
  local provider name

  if [[ "$entry" == *:* ]]; then
    provider="${entry%%:*}"
    name="${entry#*:}"
  else
    local matches
    matches=$(discover_all | awk -v want="$entry" '
      {
        name = substr($0, index($0, ":") + 1)
        short = name
        if ($0 ~ /^k8s:/) sub(/.*\//, "", short)
        if (name == want || short == want) print
      }
    ')
    local count
    count=$(echo "$matches" | grep -c . || true)

    if [[ "$count" -eq 0 ]]; then
      echo "Profile not found: $entry" >&2
      return 1
    elif [[ "$count" -gt 1 ]]; then
      echo "Ambiguous name '$entry', matches:" >&2
      echo "$matches" >&2
      echo "Use provider:name format (e.g. ${matches%%$'\n'*})" >&2
      return 1
    fi

    provider="${matches%%:*}"
    name="${matches#*:}"
  fi

  local safe_name
  printf -v safe_name '%q' "$name"

  local label
  label=$(label_for "$provider")

  case "$provider" in
    aws)
      login_aws "$name"
      echo "export AWS_PROFILE=$safe_name"
      local region
      region=$(get_aws_value "$name" "region" || true)
      [[ -n "$region" ]] && printf 'export AWS_REGION=%q\n' "$region"
      printf '  %s ❯ %s' "$label" "$name" >&2
      [[ -n "$region" ]] && printf ' (%s)' "$region" >&2
      echo "" >&2
      ;;
    gcp)
      if [[ ! -f "$GCP_CONFIG_DIR/config_$name" ]]; then
        echo "Profile not found: $entry" >&2
        return 1
      fi
      login_gcp "$name"
      echo "export CLOUDSDK_ACTIVE_CONFIG_NAME=$safe_name"
      local project
      project=$(awk -F= '/^project/ { gsub(/^ +| +$/, "", $2); print $2; exit }' \
        "$GCP_CONFIG_DIR/config_$name" 2>/dev/null || true)
      [[ -n "$project" ]] && printf 'export CLOUDSDK_CORE_PROJECT=%q\n' "$project"
      printf '  %s ❯ %s' "$label" "$name" >&2
      [[ -n "$project" ]] && printf ' (%s)' "$project" >&2
      echo "" >&2
      ;;
    azure)
      login_azure "$name"
      echo "export AZURE_SUBSCRIPTION=$safe_name"
      printf '  %s ❯ %s\n' "$label" "$name" >&2
      ;;
    k8s)
      kubectl config use-context "$name" >/dev/null
      printf '  %s ❯ %s\n' "$label" "${name##*/}" >&2
      ;;
    *)
      echo "Unknown provider: $provider" >&2
      return 1
      ;;
  esac
}

label_for() {
  case "$1" in
    aws)   printf '%s' "${C_AWS}aws${C_RESET}" ;;
    gcp)   printf '%s' "${C_GCP}gcp${C_RESET}" ;;
    azure) printf '%s' "${C_AZURE}azure${C_RESET}" ;;
    k8s)   printf '%s' "${C_K8S}k8s${C_RESET}" ;;
  esac
}

short_name() {
  local provider="$1" name="$2"
  case "$provider" in
    k8s) echo "${name##*/}" ;;
    *)   echo "$name" ;;
  esac
}

cmd_list() {
  local last_provider=""
  discover_all | while read -r entry; do
    local provider="${entry%%:*}"
    local name="${entry#*:}"
    if [[ "$provider" != "$last_provider" ]]; then
      [[ -n "$last_provider" ]] && echo ""
      case "$provider" in
        aws)   echo "${C_AWS}=== AWS ===${C_RESET}" ;;
        gcp)   echo "${C_GCP}=== GCP ===${C_RESET}" ;;
        azure) echo "${C_AZURE}=== Azure ===${C_RESET}" ;;
        k8s)   echo "${C_K8S}=== Kubernetes ===${C_RESET}" ;;
      esac
      last_provider="$provider"
    fi
    echo "  $(short_name "$provider" "$name")"
  done
}

cmd_current() {
  local out=""
  [[ -n "${AWS_PROFILE:-}" ]] && out+="${C_AWS}aws${C_RESET}:$AWS_PROFILE  "
  [[ -n "${CLOUDSDK_ACTIVE_CONFIG_NAME:-}" ]] && out+="${C_GCP}gcp${C_RESET}:$CLOUDSDK_ACTIVE_CONFIG_NAME  "
  [[ -n "${AZURE_SUBSCRIPTION:-}" ]] && out+="${C_AZURE}azure${C_RESET}:$AZURE_SUBSCRIPTION  "
  local k8s
  k8s=$(kubectl config current-context 2>/dev/null || true)
  [[ -n "$k8s" ]] && out+="${C_K8S}k8s${C_RESET}:${k8s##*/}"
  echo "${out:-none}"
}

cmd_status() {
  echo "=== Cloud ==="
  if [[ -n "${AWS_PROFILE:-}" ]]; then
    echo -n "  ${C_AWS}aws${C_RESET}  $AWS_PROFILE "
    aws sts get-caller-identity --profile "$AWS_PROFILE" &>/dev/null && echo "[ok]" || echo "[expired]"
  fi
  if [[ -n "${CLOUDSDK_ACTIVE_CONFIG_NAME:-}" ]]; then
    echo -n "  ${C_GCP}gcp${C_RESET}  $CLOUDSDK_ACTIVE_CONFIG_NAME "
    gcloud auth print-access-token --configuration "$CLOUDSDK_ACTIVE_CONFIG_NAME" &>/dev/null && echo "[ok]" || echo "[expired]"
  fi
  if [[ -n "${AZURE_SUBSCRIPTION:-}" ]]; then
    echo -n "  ${C_AZURE}azure${C_RESET}  $AZURE_SUBSCRIPTION "
    az account get-access-token --subscription "$AZURE_SUBSCRIPTION" &>/dev/null && echo "[ok]" || echo "[expired]"
  fi
  echo "=== Kubernetes ==="
  local k8s
  k8s=$(kubectl config current-context 2>/dev/null || true)
  if [[ -n "$k8s" ]]; then
    echo -n "  ${C_K8S}k8s${C_RESET}  ${k8s##*/} "
    kubectl version --request-timeout=5s &>/dev/null && echo "[reachable]" || echo "[unreachable]"
  else
    echo "  none"
  fi
}

cmd_refresh() {
  [[ -n "${AWS_PROFILE:-}" ]] && { echo "Refreshing AWS..." >&2; aws sso login --profile "$AWS_PROFILE" >&2; }
  [[ -n "${CLOUDSDK_ACTIVE_CONFIG_NAME:-}" ]] && { echo "Refreshing GCP..." >&2; gcloud auth login --configuration "$CLOUDSDK_ACTIVE_CONFIG_NAME" >&2; }
  [[ -n "${AZURE_SUBSCRIPTION:-}" ]] && { echo "Refreshing Azure..." >&2; az login >&2; }
  echo "Done" >&2
}

cmd_pick() {
  local profiles
  profiles=$(discover_all)

  if [[ -z "$profiles" ]]; then
    echo "No profiles found. Configure cloud CLIs first:" >&2
    echo "  aws configure sso --profile <name>" >&2
    echo "  gcloud init --configuration <name>" >&2
    echo "  az login" >&2
    return 1
  fi

  local items
  items=$(echo "$profiles" | while read -r entry; do
    local provider="${entry%%:*}"
    local name="${entry#*:}"
    local display
    display=$(short_name "$provider" "$name")
    local label
    label=$(label_for "$provider")
    printf '%s  %s\t%s\n' "$label" "$display" "$entry"
  done)

  local selected
  selected=$(echo "$items" | fzf --ansi \
    --header=cloud-auth \
    --height=60% --reverse --border=rounded \
    --delimiter=$'\t' --with-nth=1 \
    --preview="$0 _detail {2}" \
    --preview-window=right:40%:wrap) || return 0

  use_profile "${selected#*$'\t'}"
}

cmd_help() {
  cat <<EOF

  ${C_BOLD}☁️  cloud-auth${C_RESET} ${C_DIM}- multi-cloud & kubernetes profile manager${C_RESET}

  Discovers profiles from native CLI configs automatically.

  ${C_DIM}ACTIVATE${C_RESET}
    ${C_BOLD}activation=\$(cloud) && eval "\$activation"${C_RESET}
        pick any profile (fzf)
    ${C_BOLD}activation=\$(cloud use <name>) && eval "\$activation"${C_RESET}
        activate profile
    ${C_BOLD}activation=\$(cloud use aws:dev) && eval "\$activation"${C_RESET}
        activate with provider prefix

  ${C_DIM}INFO${C_RESET}
    ${C_BOLD}cloud ls${C_RESET}                       list all profiles
    ${C_BOLD}cloud current${C_RESET}                  active profiles
    ${C_BOLD}cloud status${C_RESET}                   cloud auth [ok], cluster [reachable]
    ${C_BOLD}cloud refresh${C_RESET}                  re-auth active sessions
    ${C_BOLD}cloud help${C_RESET}                     show this help

  ${C_DIM}SOURCES${C_RESET}
    ${C_AWS}aws${C_RESET}     $AWS_CONFIG
    ${C_GCP}gcp${C_RESET}     $GCP_CONFIG_DIR/
    ${C_AZURE}azure${C_RESET}   $AZURE_PROFILE
    ${C_K8S}k8s${C_RESET}     kubectl config get-contexts

EOF
}

case "${1:-}" in
  "")              cmd_pick ;;
  ls|list)         cmd_list ;;
  use|u)           shift; if [[ -z "${1:-}" ]]; then cmd_pick; else use_profile "$1"; fi ;;
  current|c)       cmd_current ;;
  status|s)        cmd_status ;;
  refresh|r)       cmd_refresh ;;
  help|-h|--help)  cmd_help ;;
  _detail)         shift; [[ -n "${1:-}" ]] && profile_details "$1" ;;
  *)               echo "Unknown: $1. Try 'cloud help'" >&2; exit 1 ;;
esac
