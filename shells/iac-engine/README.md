# IaC Engine Shell

Infrastructure provisioning tools behind a cloud identity check.

## Quick Start

```bash
# With direnv
echo 'use flake "github:lov3g00d/seashells#iac-engine"' > .envrc
direnv allow

# Or directly
nix develop 'github:lov3g00d/seashells#iac-engine'

# Or only the helper
nix run 'github:lov3g00d/seashells#iac-verify' -- help
```

Then:

```bash
activation=$(cloud use dev) && eval "$activation"   # activate a cloud profile
iac-verify terraform plan                           # run only if the identity is valid
iac-verify help                                     # full help
```

## How It Works

`iac-verify <command> [args]` runs `cloud status` and executes the command only when AWS, GCP or Azure reports `[ok]`. It refuses when `cloud status` itself fails. A reachable Kubernetes cluster does not count as a cloud identity. Its own messages go to stderr, so the wrapped command's stdout stays clean for pipes.

The `cloud` helper is the one from [cloud-auth](../cloud-auth).

Run on its own through `nix run`, the wrapper brings only `cloud`: the command you pass must already be on your `PATH`. The dev shell provides Terraform, Terragrunt and Ansible, so use it for provisioning.

## Tools Included

- IaC: `terraform`, `terragrunt`, `ansible`
- Auth: `cloud`
- Utils: `jq`, `fzf`, `curl`, `git`, `starship`
