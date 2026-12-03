#!/usr/bin/env bash
# shellcheck disable=SC2016
set -euo pipefail

SHELLS=$(cd "$1" && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

STUBS="$T/stubs"
FIXTURES="$T/fixtures"
mkdir -p "$STUBS" "$FIXTURES" "$T/home"

export STUB_LOG="$T/calls.log" FIXTURES
export HOME="$T/home" NO_COLOR=1
export PATH="$STUBS:$PATH"

FAILED=0
CASE=""

stub() {
  local name="$1" body="${2:-}"
  {
    echo "#!$BASH"
    echo "echo \"$name \$*\" >> \"\$STUB_LOG\""
    echo "$body"
  } > "$STUBS/$name"
  chmod +x "$STUBS/$name"
}

run() {
  : > "$STUB_LOG"
  RC=0
  "$BASH" "$@" > "$T/out" 2> "$T/err" || RC=$?
  OUT=$(< "$T/out")
  ERR=$(< "$T/err")
}

t() { CASE="$1"; }
fail() {
  echo "FAIL: $CASE: $1" >&2
  FAILED=1
}
is() { [[ "$1" == "$2" ]] || fail "expected [$2], got [$1]"; }
has() { [[ "$1" == *"$2"* ]] || fail "missing [$2] in [$1]"; }
hasnt() { [[ "$1" != *"$2"* ]] || fail "unexpected [$2]"; }
called() { grep -qxF -- "$1" "$STUB_LOG" || fail "no call [$1], calls: $(< "$STUB_LOG")"; }
uncalled() { ! grep -qE -- "$1" "$STUB_LOG" || fail "unexpected call matching [$1]"; }

stub aws
stub gcloud '[[ "$*" == *print-access-token* ]] && echo ya29.FAKE-GCP-TOKEN
exit "${GCLOUD_RC:-0}"'
stub az '[[ "$*" == *get-access-token* ]] && echo "{\"accessToken\":\"FAKE-AZ-TOKEN\"}"
exit "${AZ_RC:-0}"'
stub kubectl 'case "$*" in
  "config get-contexts -o name") printf "ctx-a\ncluster/demo-k8s\n" ;;
  "config current-context") echo ctx-a ;;
  *"get namespaces"*) printf "namespace/default\nnamespace/team-b\n" ;;
esac
exit "${KUBECTL_RC:-0}"'
stub kubectx 'if [[ $# -eq 0 ]]; then
  printf "${KUBECTX_LIST-ctx-a\nctx-b\n}"
else
  echo "Switched to context \"$1\"."
fi'
stub kubens 'echo "Context \"ctx-b\" modified."
echo "Active namespace is \"$1\"."'
stub stern 'echo "pod-a app line"'
stub fzf 'grep -m1 -E -- "$FZF_PICK" || exit 130'
stub pgcli
stub mycli
stub redis-cli
stub kcat
stub tf 'echo RAN
exit 3'
stub cloud '[[ "$1" == status ]] && cat "$CLOUD_STATUS"
exit "${CLOUD_RC:-0}"'
for scanner in gitleaks trivy semgrep; do
  stub "$scanner" 'out=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --report-path|--output) out="$2"; shift ;;
  esac
  shift
done
[[ "${SCAN_FAIL:-}" == '"$scanner"' ]] && exit 1
cat "$FIXTURES/'"$scanner"'.json" > "$out"'
done

CLOUD="$SHELLS/cloud-auth/cloud.sh"
export AWS_CONFIG_FILE="$T/aws/config" CLOUDSDK_CONFIG="$T/gcloud" AZURE_CONFIG_DIR="$T/azure"
mkdir -p "$T/aws" "$T/gcloud/configurations" "$T/azure"
cat > "$AWS_CONFIG_FILE" <<'EOF'
[default]
region = eu-west-1
[profile dev]
region=us-east-1
sso_session = corp
[profile demo]
region = eu-central-1
[sso-session corp]
sso_region = eu-north-1
EOF
printf '[core]\nproject = demo-project\n' > "$T/gcloud/configurations/config_demo"
echo '{"subscriptions":[{"name":"Sub One","id":"0000"}]}' > "$T/azure/azureProfile.json"

t "cloud ls lists every provider"
run "$CLOUD" ls
is "$RC" 0
is "$OUT" "=== AWS ===
  default
  dev
  demo

=== GCP ===
  demo

=== Azure ===
  Sub One

=== Kubernetes ===
  ctx-a
  demo-k8s"

t "cloud ls survives a default-only AWS config and a malformed Azure profile"
printf '[default]\nregion = eu-west-1\n' > "$T/aws/default-only"
echo '{broken' > "$T/azure-bad.json"
mkdir -p "$T/azure-bad" && cp "$T/azure-bad.json" "$T/azure-bad/azureProfile.json"
AWS_CONFIG_FILE="$T/aws/default-only" AZURE_CONFIG_DIR="$T/azure-bad" run "$CLOUD" ls
is "$RC" 0
has "$OUT" "  default"
has "$OUT" "=== GCP ==="
has "$OUT" "=== Kubernetes ==="

t "cloud use prints only exports on stdout"
run "$CLOUD" use dev
is "$RC" 0
is "$OUT" "export AWS_PROFILE=dev
export AWS_REGION=us-east-1"
called "aws sts get-caller-identity --profile dev"

t "cloud use gcp scopes gcloud to the configuration"
run "$CLOUD" use gcp:demo
is "$RC" 0
is "$OUT" "export CLOUDSDK_ACTIVE_CONFIG_NAME=demo
export CLOUDSDK_CORE_PROJECT=demo-project"
called "gcloud auth print-access-token --configuration demo"
uncalled "configurations activate"
hasnt "$OUT$ERR" "FAKE-GCP-TOKEN"

t "cloud use gcp logs in to the configuration when the token is expired"
GCLOUD_RC=1 run "$CLOUD" use gcp:demo
called "gcloud auth login --configuration demo"
uncalled "update-adc"

t "cloud use refuses an unknown gcp configuration without calling gcloud"
run "$CLOUD" use gcp:missing
is "$RC" 1
uncalled "^gcloud"

t "cloud use azure checks a token for the named subscription"
run "$CLOUD" use "azure:Sub One"
is "$RC" 0
is "$OUT" 'export AZURE_SUBSCRIPTION=Sub\ One'
called "az account get-access-token --subscription Sub One"
called "az account set --subscription Sub One"
uncalled "^az account show"
hasnt "$OUT$ERR" "FAKE-AZ-TOKEN"

t "cloud use k8s switches context and prints nothing to eval"
run "$CLOUD" use demo-k8s
is "$RC" 0
is "$OUT" ""
called "kubectl config use-context cluster/demo-k8s"

t "cloud use rejects ambiguous and unknown names"
run "$CLOUD" use demo
is "$RC" 1
has "$ERR" "Ambiguous name 'demo'"
run "$CLOUD" use nope
is "$RC" 1
has "$ERR" "Profile not found: nope"
run "$CLOUD" use 'de.'
is "$RC" 1

t "cloud picker activates the selected entry"
FZF_PICK=$'\taws:dev$' run "$CLOUD"
is "$RC" 0
has "$OUT" "export AWS_PROFILE=dev"

t "cloud status names every target and hides tokens"
AWS_PROFILE=dev CLOUDSDK_ACTIVE_CONFIG_NAME=demo AZURE_SUBSCRIPTION="Sub One" run "$CLOUD" status
is "$RC" 0
is "$OUT" "=== Cloud ===
  aws  dev [ok]
  gcp  demo [ok]
  azure  Sub One [ok]
=== Kubernetes ===
  k8s  ctx-a [reachable]"
called "aws sts get-caller-identity --profile dev"
called "gcloud auth print-access-token --configuration demo"
called "az account get-access-token --subscription Sub One"
called "kubectl version --request-timeout=5s"
hasnt "$OUT$ERR" "FAKE-GCP-TOKEN"
hasnt "$OUT$ERR" "FAKE-AZ-TOKEN"

t "cloud status reports expired sessions"
AZURE_SUBSCRIPTION="Sub One" AZ_RC=1 run "$CLOUD" status
has "$OUT" "  azure  Sub One [expired]"
CLOUDSDK_ACTIVE_CONFIG_NAME=demo GCLOUD_RC=1 run "$CLOUD" status
has "$OUT" "  gcp  demo [expired]"
KUBECTL_RC=1 run "$CLOUD" status
has "$OUT" "  k8s  ctx-a [unreachable]"

t "documented activation form keeps a failed cloud call"
RC=0
(activation=$(KUBECTL_RC=1 "$BASH" "$CLOUD" use k8s:ctx-a 2> /dev/null) && eval "$activation") || RC=$?
is "$RC" 1
RC=0
(eval "$(KUBECTL_RC=1 "$BASH" "$CLOUD" use k8s:ctx-a 2> /dev/null)") || RC=$?
is "$RC" 0
is "$(activation=$("$BASH" "$CLOUD" use dev 2> /dev/null) && eval "$activation" && echo "$AWS_PROFILE $AWS_REGION")" "dev us-east-1"

t "cloud help documents the activation form"
run "$CLOUD" help
has "$OUT" 'activation=$(cloud use <name>) && eval "$activation"'
hasnt "$OUT" 'eval "$('
has "$OUT" "[reachable]"

t "cloud refresh scopes gcloud to the configuration"
CLOUDSDK_ACTIVE_CONFIG_NAME=demo run "$CLOUD" refresh
is "$RC" 0
called "gcloud auth login --configuration demo"
uncalled "update-adc"

IAC="$SHELLS/iac-engine/iac-verify.sh"
export CLOUD_STATUS="$T/status"
status() { printf '%s\n' "=== Cloud ===" "$@" > "$CLOUD_STATUS"; }

t "iac-verify runs the command with a cloud identity"
status "  aws  dev [ok]" "=== Kubernetes ===" "  none"
run "$IAC" tf plan -out x
is "$RC" 3
is "$OUT" "RAN"
called "cloud status"
called "tf plan -out x"

t "iac-verify refuses a reachable cluster without a cloud identity"
status "=== Kubernetes ===" "  k8s  ctx-a [reachable]"
run "$IAC" tf plan
is "$RC" 1
is "$OUT" ""
uncalled "^tf"
has "$ERR" 'activation=$(cloud use <profile>) && eval "$activation"'
hasnt "$ERR" 'eval "$('

t "iac-verify refuses an expired identity"
status "  aws  dev [expired]" "=== Kubernetes ===" "  none"
run "$IAC" tf plan
is "$RC" 1
uncalled "^tf"

t "iac-verify refuses when cloud status fails"
status "  aws  dev [ok]" "=== Kubernetes ===" "  none"
CLOUD_RC=1 run "$IAC" tf plan
is "$RC" 1
uncalled "^tf"

t "iac-verify needs [ok] at the end of the line"
status "  aws  [ok] [expired]" "=== Kubernetes ===" "  none"
run "$IAC" tf plan
is "$RC" 1
uncalled "^tf"

t "iac-verify prints usage without a command"
run "$IAC"
is "$RC" 1
has "$ERR" "Usage: iac-verify"
uncalled "^cloud"

KSWITCH="$SHELLS/k8s-power/k-switch.sh"

t "k-switch reads namespaces and tails pods in the picked context"
FZF_PICK='^(ctx-b|team-b)$' run "$KSWITCH"
is "$RC" 0
is "$OUT" "pod-a app line"
has "$ERR" 'Switched to context "ctx-b".'
has "$ERR" 'Active namespace is "team-b".'
called "kubectl --context ctx-b get namespaces -o name"
called "kubectx ctx-b"
called "kubens team-b"
called "stern . --context ctx-b -n team-b"

t "k-switch leaves the kubeconfig alone when the picker is cancelled"
FZF_PICK='^no-match$' run "$KSWITCH"
is "$RC" 0
uncalled "^kubectx ."
uncalled "^(kubens|stern)"

t "k-switch fails without contexts"
KUBECTX_LIST="" run "$KSWITCH"
is "$RC" 1
has "$ERR" "No contexts found"

SCAN="$SHELLS/sec-audit/quick-scan.sh"
mkdir -p "$T/work/src"
cd "$T/work"
echo keep > .trivy.json
cat > "$FIXTURES/gitleaks.json" <<'EOF'
[{"File":"app.py","StartLine":3,"RuleID":"aws-access-token","Secret":"FAKE-SECRET-VALUE","Match":"key = FAKE-SECRET-VALUE"}]
EOF
cat > "$FIXTURES/trivy.json" <<'EOF'
{"Results":[{"Target":"requirements.txt","Vulnerabilities":[
  {"VulnerabilityID":"CVE-0000-0001","PkgName":"a","InstalledVersion":"1.0","Severity":"CRITICAL"},
  {"VulnerabilityID":"CVE-0000-0002","PkgName":"b","InstalledVersion":"2.0","Severity":"HIGH"},
  {"VulnerabilityID":"CVE-0000-0003","PkgName":"c","InstalledVersion":"3.0","Severity":"CRITICAL"}]}]}
EOF
cat > "$FIXTURES/semgrep.json" <<'EOF'
{"results":[{"path":"app.py","start":{"line":1},"check_id":"rule.one"},{"path":"b.py","start":{"line":9},"check_id":"rule.two"}]}
EOF

t "quick-scan summarises every scanner without the secret value"
run "$SCAN" src
is "$RC" 0
is "$OUT" ""
SUMMARY=$(< scan_summary.md)
has "$SUMMARY" "- Target: src"
has "$SUMMARY" "- Potential leaks: 1"
has "$SUMMARY" "  - app.py:3 aws-access-token"
has "$SUMMARY" "- Critical vulnerabilities: 2"
has "$SUMMARY" "  - CVE-0000-0003 c 3.0 (requirements.txt)"
has "$SUMMARY" "- Total findings: 2"
has "$SUMMARY" "  - b.py:9 rule.two"
hasnt "$SUMMARY" "FAKE-SECRET-VALUE"
hasnt "$SUMMARY" "CVE-0000-0002"
is "$(< .trivy.json)" "keep"
has "$(< "$STUB_LOG")" "gitleaks dir src "
has "$(< "$STUB_LOG")" "trivy fs "
has "$(< "$STUB_LOG")" "semgrep scan "

t "quick-scan marks a scanner without a report as failed"
SCAN_FAIL=trivy run "$SCAN" src
is "$RC" 0
SUMMARY=$(< scan_summary.md)
has "$SUMMARY" "- Scan failed, no report produced."
has "$SUMMARY" "- Potential leaks: 1"
hasnt "$SUMMARY" "Critical vulnerabilities"

t "quick-scan rejects a missing path"
run "$SCAN" missing
is "$RC" 1
uncalled "."

DB="$SHELLS/data-debug/connect-db.sh"
export CONNECT_DB_CONFIG="$T/db.conf"
cat > "$CONNECT_DB_CONFIG" <<'EOF'
# local sources
pg     postgresql://app@localhost:5432/app
mq     kafka://localhost:9092
legacy mongodb://admin:FAKE-DB-PASSWORD@db.example.invalid/app
EOF

t "connect-db passes extra arguments to the client"
run "$DB" pg --version
is "$RC" 0
called "pgcli postgresql://app@localhost:5432/app --version"

t "connect-db lists Kafka metadata unless arguments are given"
run "$DB" mq
called "kcat -b localhost:9092 -L"
run "$DB" mq -C -t orders
called "kcat -b localhost:9092 -C -t orders"

t "connect-db picks an alias with fzf"
FZF_PICK='^pg$' run "$DB"
called "pgcli postgresql://app@localhost:5432/app"

t "connect-db reports an unknown alias"
run "$DB" nope
is "$RC" 1
has "$ERR" "Available aliases: pg mq legacy"

t "connect-db rejects an unsupported scheme without printing the URL"
run "$DB" legacy
is "$RC" 1
has "$ERR" "legacy"
hasnt "$OUT$ERR" "FAKE-DB-PASSWORD"
hasnt "$OUT$ERR" "db.example.invalid"
uncalled "."

t "connect-db needs a config file"
CONNECT_DB_CONFIG="$T/none.conf" run "$DB" pg
is "$RC" 1
has "$ERR" "No config at"

for helper in "$CLOUD" "$IAC" "$KSWITCH" "$SCAN" "$DB"; do
  t "$(basename "$helper") help"
  run "$helper" help
  is "$RC" 0
  has "$OUT" "help"
  hasnt "$OUT" 'eval "$('
  uncalled "."
done

exit "$FAILED"
