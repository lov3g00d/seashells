```
      ___           ___           ___           ___           ___           ___           ___       ___       ___
     /\  \         /\  \         /\  \         /\  \         /\__\         /\  \         /\__\     /\__\     /\  \
    /::\  \       /::\  \       /::\  \       /::\  \       /:/  /        /::\  \       /:/  /    /:/  /    /::\  \
   /:/\ \  \     /:/\:\  \     /:/\:\  \     /:/\ \  \     /:/__/        /:/\:\  \     /:/  /    /:/  /    /:/\ \  \
  _\:\~\ \  \   /::\~\:\  \   /::\~\:\  \   _\:\~\ \  \   /::\  \ ___   /::\~\:\  \   /:/  /    /:/  /    _\:\~\ \  \
 /\ \:\ \ \__\ /:/\:\ \:\__\ /:/\:\ \:\__\ /\ \:\ \ \__\ /:/\:\  /\__\ /:/\:\ \:\__\ /:/__/    /:/__/    /\ \:\ \ \__\
 \:\ \:\ \/__/ \:\~\:\ \/__/ \/__\:\/:/  / \:\ \:\ \/__/ \/__\:\/:/  / \:\~\:\ \/__/ \:\  \    \:\  \    \:\ \:\ \/__/
  \:\ \:\__\    \:\ \:\__\        \::/  /   \:\ \:\__\        \::/  /   \:\ \:\__\    \:\  \    \:\  \    \:\ \:\__\
   \:\/:/  /     \:\ \/__/        /:/  /     \:\/:/  /        /:/  /     \:\ \/__/     \:\  \    \:\  \    \:\/:/  /
    \::/  /       \:\__\         /:/  /       \::/  /        /:/  /       \:\__\        \:\__\    \:\__\    \::/  /
     \/__/         \/__/         \/__/         \/__/         \/__/         \/__/         \/__/     \/__/     \/__/
```

<p align="center">
  <strong>Reusable Nix development shells</strong>
</p>

---

## Available Shells

| Shell | Description |
|-------|-------------|
| [cloud-auth](./shells/cloud-auth) | AWS, GCP, Azure authentication with fzf selector |
| [k8s-power](./shells/k8s-power) | SRE suite for K8s orchestration (k9s, stern, k-switch) |
| [sec-audit](./shells/sec-audit) | Security scanning toolkit (trivy, semgrep, gitleaks) |
| [iac-engine](./shells/iac-engine) | Safe IaC provisioning (terraform, terragrunt) |
| [data-debug](./shells/data-debug) | Database and queue interaction (pgcli, mycli, kcat) |

## Usage

```bash
# Use a specific shell
nix develop 'github:lov3g00d/seashells?dir=shells/cloud-auth'

# With direnv
echo 'use flake "github:lov3g00d/seashells?dir=shells/cloud-auth"' > .envrc
```

## Adding to Flake Registry

```nix
# In your NixOS/home-manager config
nix.registry.seashells.to = {
  type = "github";
  owner = "lov3g00d";
  repo = "seashells";
};
```

Then use:

```bash
nix develop 'flake:seashells?dir=shells/cloud-auth'
```

## Contributing

Add new shells under `shells/<name>/` with their own `flake.nix`, `flake.lock` and `README.md`, plus a row in the table above.

## License

MIT
