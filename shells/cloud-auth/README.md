# Cloud Auth Shell

Multi-cloud & Kubernetes profile manager. Discovers existing profiles from native CLI configs automatically.

## Quick Start

```bash
# With direnv (recommended, preserves your shell, autosuggestions, etc.)
echo 'use flake "github:lov3g00d/seashells#cloud-auth"' > .envrc
direnv allow

# Or directly
nix develop 'github:lov3g00d/seashells#cloud-auth'

# Or only the helper
nix run 'github:lov3g00d/seashells#cloud' -- ls
```

Then:

```bash
activation=$(cloud) && eval "$activation"   # fzf picker, activates the selected profile
cloud ls                                    # list all discovered profiles
cloud help                                  # full help
```

## Commands

```bash
# Activate
activation=$(cloud) && eval "$activation"               # pick any profile (fzf)
activation=$(cloud use dev) && eval "$activation"       # activate by name
activation=$(cloud use aws:dev) && eval "$activation"   # activate with explicit provider

# Info
cloud ls              # list all profiles
cloud current         # show active
cloud status          # cloud auth validity, cluster reachability
cloud refresh         # re-auth active sessions
```

Assign first, then `eval`: a bare `eval "$(cloud ...)"` returns success even when `cloud` fails.

## How It Works

Reads directly from native CLI config files, so there is no separate config to maintain:

| Provider | Source | Activation |
|----------|--------|------------|
| AWS | `~/.aws/config` (`[default]` and `[profile ...]` sections) | `aws sso login` if the session expired, exports `AWS_PROFILE` and the profile's `AWS_REGION` |
| GCP | `~/.config/gcloud/configurations/config_*` | `gcloud auth login` if the session expired, exports `CLOUDSDK_ACTIVE_CONFIG_NAME` and the configuration's `CLOUDSDK_CORE_PROJECT` |
| Azure | `~/.azure/azureProfile.json` | `az login` if no token can be obtained for the subscription, `az account set`, exports `AZURE_SUBSCRIPTION` |
| K8s | `kubectl config get-contexts` | `kubectl config use-context` |

`AWS_CONFIG_FILE`, `CLOUDSDK_CONFIG` and `AZURE_CONFIG_DIR` move the sources the same way they do for the CLIs.

The AWS and GCP selection lives in the exported variables, so it only affects the shell that runs the `eval`. Azure and Kubernetes have no per-shell switch, so `az account set` and `kubectl config use-context` change the default for every shell. `AZURE_SUBSCRIPTION` is not read by `az`, it tells `cloud current` and `cloud status` which subscription is active.

`cloud` signs in the gcloud CLI only. Application Default Credentials are separate, so Terraform and the Google SDKs need `gcloud auth application-default login` when they should use them. The gcloud credential store is shared by every configuration and shell.

`cloud status` reports `[ok]` or `[expired]` for the cloud sessions. For Kubernetes it only probes the API server with a short timeout and reports `[reachable]` or `[unreachable]`, which says nothing about what you are allowed to do there.

Configure profiles using native CLIs as usual (`aws configure sso`, `gcloud init`, `az login`), and `cloud` discovers them automatically.

## Tools Included

- AWS: `awscli2`
- GCP: `google-cloud-sdk`
- Azure: `azure-cli`
- IaC: `terraform`
- K8s: `kubectl`, `kubectx`, `kubens`, `helm`, `k9s`, `stern`
- Utils: `jq`, `fzf`, `curl`, `git`, `starship`
