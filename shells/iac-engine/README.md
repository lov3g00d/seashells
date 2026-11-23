# IaC Engine Shell

Infrastructure provisioning tools behind a cloud identity check.

## Quick Start

```bash
# With direnv
echo 'use flake "github:lov3g00d/seashells?dir=shells/iac-engine"' > .envrc
direnv allow

# Or directly
nix develop 'github:lov3g00d/seashells?dir=shells/iac-engine'
```

Then:

```bash
eval "$(cloud use dev)"        # activate a cloud profile
iac-verify terraform plan      # run only if the identity is valid
iac-verify help                # full help
```

## How It Works

`iac-verify <command> [args]` runs `cloud status` and executes the command only when AWS, GCP or Azure reports `[ok]`. A reachable Kubernetes cluster does not count as a cloud identity. Its own messages go to stderr, so the wrapped command's stdout stays clean for pipes.

The `cloud` helper is the one from [cloud-auth](../cloud-auth).

## Tools Included

- IaC: `terraform`, `terragrunt`, `ansible`
- Auth: `cloud`
- Utils: `jq`, `fzf`
