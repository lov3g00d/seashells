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

| Shell | Helper | Description |
|-------|--------|-------------|
| [cloud-auth](./shells/cloud-auth) | `cloud` | AWS, GCP, Azure and Kubernetes profile switching with fzf selector |
| [k8s-power](./shells/k8s-power) | `k-switch` | SRE suite for K8s orchestration (kubectl, helm, k9s, stern) |
| [sec-audit](./shells/sec-audit) | `quick-scan` | Security scanning toolkit (trivy, semgrep, gitleaks) |
| [iac-engine](./shells/iac-engine) | `iac-verify` | Safe IaC provisioning (terraform, terragrunt, ansible) |
| [data-debug](./shells/data-debug) | `connect-db` | Database and queue interaction (pgcli, mycli, redis-cli, kcat) |

## Usage

Requires Nix with the `nix-command` and `flakes` experimental features enabled.

```bash
# Use a specific shell
nix develop 'github:lov3g00d/seashells#cloud-auth'

# With direnv
echo 'use flake "github:lov3g00d/seashells#cloud-auth"' > .envrc

# Run a single helper without entering its shell
nix run 'github:lov3g00d/seashells#cloud' -- ls
```

Banners and helpers honour `NO_COLOR`.

## Adding to Flake Registry

```nix
# In your NixOS/home-manager config
nix.registry.seashells.to = {
  type = "github";
  owner = "lov3g00d";
  repo = "seashells";
};
```

Or imperatively:

```bash
nix registry add seashells github:lov3g00d/seashells
```

Then use:

```bash
nix develop 'seashells#cloud-auth'
```

## Prompt

Every shell exports `SEASHELL` (icon and shell name, e.g. `☁️ cloud-auth`) for your prompt. With starship:

```toml
# ~/.config/starship.toml
[env_var.SEASHELL]
format = "[$env_value]($style) "
style = "bold"
```

## Composing

Pull a shell into your own flake with `inputsFrom`. Its packages, banner and `SEASHELL` come along:

```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    seashells.url = "github:lov3g00d/seashells";
  };

  outputs = {
    nixpkgs,
    seashells,
    ...
  }: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
  in {
    devShells.${system}.default = pkgs.mkShell {
      inputsFrom = [seashells.devShells.${system}.k8s-power];
      packages = [pkgs.hello];
    };
  };
}
```

## Contributing

Add new shells under `shells/<name>/` with a `default.nix`, the helper script and a `README.md`, register the shell and its helper in `flake.nix`, and add a row to the table above.

```bash
nix flake check   # builds every shell, runs shellcheck and the offline tests in tests/helpers.sh, checks formatting
nix fmt .         # formats with alejandra
```

## License

MIT
