# K8s Power Shell

Kubernetes toolbox with an interactive context and namespace switcher.

## Quick Start

```bash
# With direnv
echo 'use flake "github:lov3g00d/seashells?dir=shells/k8s-power"' > .envrc
direnv allow

# Or directly
nix develop 'github:lov3g00d/seashells?dir=shells/k8s-power'
```

Then:

```bash
k-switch           # pick a context, then a namespace, then tail its pods
k-switch help      # full help
```

## How It Works

`k-switch` lists contexts with `kubectx`, reads the namespaces of the context you picked, switches to both with `kubectx` and `kubens`, and starts `stern . -n <namespace>`. The switch is written to your kubeconfig, so it outlives the shell. Cancelling either picker leaves the kubeconfig untouched.

## Tools Included

- K8s: `kubectl`, `kubectx`, `kubens`, `helm`, `k9s`, `stern`
- Utils: `jq`, `fzf`
