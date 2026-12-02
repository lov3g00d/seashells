# Sec Audit Shell

Security scanners plus a wrapper that runs them over a path and writes one summary.

## Quick Start

```bash
# With direnv
echo 'use flake "github:lov3g00d/seashells#sec-audit"' > .envrc
direnv allow

# Or directly
nix develop 'github:lov3g00d/seashells#sec-audit'

# Or only the helper
nix run 'github:lov3g00d/seashells#quick-scan' -- ./service
```

Then:

```bash
quick-scan             # scan the current directory
quick-scan ./service   # scan a path
quick-scan help        # full help
```

## How It Works

`quick-scan` runs three scanners and writes `scan_summary.md` to the current directory:

| Scanner | Command | Reported |
|---------|---------|----------|
| Gitleaks | `gitleaks dir` | Secrets in the files under the path (git history is not scanned) |
| Trivy | `trivy fs` | Critical vulnerabilities in dependencies |
| Semgrep | `semgrep scan` | Static analysis findings |

Each section lists a count and the location of every finding. Secret values are never written to the summary. A scanner that produces no report is marked as failed instead of being counted as clean.

Trivy downloads its vulnerability database on the first run and reuses the cached copy. Semgrep fetches its default ruleset from semgrep.dev on every run, so without network access its section is marked as failed.

## Tools Included

- Scanners: `trivy`, `semgrep`, `gitleaks`, `zap` (Linux only)
- Utils: `jq`, `fzf`, `curl`, `git`, `starship`
