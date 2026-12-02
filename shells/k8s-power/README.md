# K8s Power Shell

Kubernetes toolbox with an interactive context and namespace switcher.

## Quick Start

```bash
# With direnv
echo 'use flake "github:lov3g00d/seashells#k8s-power"' > .envrc
direnv allow

# Or directly
nix develop 'github:lov3g00d/seashells#k8s-power'

# Or only the helper
nix run 'github:lov3g00d/seashells#k-switch'
```

Then:

```bash
k-switch           # pick a context, then a namespace, then tail its pods
k-switch help      # full help
```

## How It Works

`k-switch` lists contexts with `kubectx`, reads the namespaces of the context you picked, switches to both with `kubectx` and `kubens`, and starts `stern . --context <context> -n <namespace>`. The switch is written to your kubeconfig, so it outlives the shell. Cancelling either picker leaves the kubeconfig untouched. Its own messages and the `kubectx` and `kubens` confirmations go to stderr, so stdout carries only the stern stream.

## Tools Included

- K8s: `kubectl`, `kubectx`, `kubens`, `helm`, `k9s`, `stern`
- Utils: `jq`, `fzf`, `curl`, `git`, `starship`
