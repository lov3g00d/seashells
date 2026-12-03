#!/usr/bin/env bash
set -euo pipefail

C_SEC=$'\033[31m'
C_RESET=$'\033[0m'
C_BOLD=$'\033[1m'
C_DIM=$'\033[2m'
if [[ -n "${NO_COLOR:-}" ]]; then
  C_SEC="" C_RESET="" C_BOLD="" C_DIM=""
fi

summarize() {
  local label="$1" file="$2" count_filter="$3" list_filter="$4"
  local count
  if ! count=$(jq "$count_filter" "$file" 2>/dev/null); then
    echo "- Scan failed, no report produced."
    return
  fi
  echo "- $label: $count"
  jq -r "$list_filter" "$file"
}

quick_scan() {
  local target="$1"
  local report="scan_summary.md"

  if [[ ! -e "$target" ]]; then
    printf 'No such path: %s\n' "$target" >&2
    return 1
  fi

  SCAN_TMP=$(mktemp -d)
  trap 'rm -rf "$SCAN_TMP"' EXIT

  printf 'Starting quick-scan on %s...\n' "$target" >&2

  printf 'Scanning for secrets (gitleaks)...\n' >&2
  gitleaks dir "$target" --no-banner --exit-code 0 --report-format json --report-path "$SCAN_TMP/gitleaks.json" || true

  printf 'Scanning for vulnerabilities (trivy)...\n' >&2
  trivy fs --format json --output "$SCAN_TMP/trivy.json" "$target" || true

  printf 'Scanning for code smells (semgrep)...\n' >&2
  semgrep scan --json --output "$SCAN_TMP/semgrep.json" "$target" || true

  printf 'Synthesizing results into %s...\n' "$report" >&2

  {
    echo "# Security Scan Summary"
    echo ""
    echo "- Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "- Target: $target"
    echo ""

    echo "## Secrets (Gitleaks)"
    echo ""
    summarize "Potential leaks" "$SCAN_TMP/gitleaks.json" \
      'length' \
      '.[] | "  - \(.File):\(.StartLine) \(.RuleID)"'
    echo ""

    echo "## Vulnerabilities (Trivy)"
    echo ""
    summarize "Critical vulnerabilities" "$SCAN_TMP/trivy.json" \
      '[.Results[]?.Vulnerabilities[]? | select(.Severity == "CRITICAL")] | length' \
      '.Results[]? | {t: .Target, v: (.Vulnerabilities[]? | select(.Severity == "CRITICAL"))} | "  - \(.v.VulnerabilityID) \(.v.PkgName) \(.v.InstalledVersion) (\(.t))"'
    echo ""

    echo "## Static Analysis (Semgrep)"
    echo ""
    summarize "Total findings" "$SCAN_TMP/semgrep.json" \
      '.results | length' \
      '.results[] | "  - \(.path):\(.start.line) \(.check_id)"'
  } > "$report"

  printf '\n%s ❯ Scan complete. See %s%s\n' "$C_SEC" "$report" "$C_RESET" >&2
}

cmd_help() {
  cat <<EOF

  ${C_BOLD}🛡️  sec-audit${C_RESET} ${C_DIM}- security scanning toolkit${C_RESET}

  ${C_DIM}COMMANDS${C_RESET}
    ${C_BOLD}quick-scan [path]${C_RESET}   scan a path (default: .) and write scan_summary.md
    ${C_BOLD}quick-scan help${C_RESET}     show this help

  ${C_DIM}SCANNERS${C_RESET}
    gitleaks   secrets in the files under the path
    trivy      critical vulnerabilities in dependencies
    semgrep    static analysis findings

  ${C_DIM}TOOLS${C_RESET}
    trivy, semgrep, gitleaks, zap (Linux only)

EOF
}

case "${1:-}" in
  help|-h|--help)  cmd_help ;;
  *)               quick_scan "${1:-.}" ;;
esac
