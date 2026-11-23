{
  description = "SRE power shell for Kubernetes orchestration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/default";
  };

  outputs = {
    nixpkgs,
    systems,
    ...
  }: let
    forEachSystem = nixpkgs.lib.genAttrs (import systems);
  in {
    formatter = forEachSystem (system: nixpkgs.legacyPackages.${system}.alejandra);

    devShells = forEachSystem (system: let
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      shared = import ../../shared/packages.nix {inherit pkgs;};

      kSwitchTool = pkgs.writeShellApplication {
        name = "k-switch";
        runtimeInputs = shared.base ++ shared.k8s;
        text = builtins.readFile ./k-switch.sh;
      };
    in {
      default = pkgs.mkShell {
        name = "k8s-power";
        packages = shared.base ++ shared.k8s ++ [kSwitchTool];

        shellHook = ''
          export SEASHELL="☸️ k8s-power"

          printf '\n'
          printf '  \033[1;35m☸️  k8s-power\033[0m\n'
          printf '  \033[2m─────────────────────────────\033[0m\n'
          printf '  \033[1mk-switch\033[0m          \033[2mswitch context/ns\033[0m\n'
          printf '  \033[1mk-switch help\033[0m     \033[2mfull help\033[0m\n'
          printf '\n'
        '';
      };
    });
  };
}
