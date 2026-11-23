{
  description = "Cloud authentication shell for AWS, GCP, Azure";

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
      cloudTool = import ./cloud.nix {inherit pkgs shared;};
    in {
      default = pkgs.mkShell {
        name = "cloud-auth";
        packages = shared.base ++ shared.cloud ++ shared.k8s ++ [pkgs.terraform cloudTool];

        shellHook = ''
          export SEASHELL="☁️ cloud"

          printf '\n'
          printf '  \033[1;36m☁️  cloud-auth\033[0m\n'
          printf '  \033[2m─────────────────────────────\033[0m\n'
          printf '  \033[1meval "$(cloud)"\033[0m  \033[2mselect profile\033[0m\n'
          printf '  \033[1mcloud ls\033[0m         \033[2mlist profiles\033[0m\n'
          printf '  \033[1mcloud help\033[0m       \033[2mfull help\033[0m\n'
          printf '\n'
        '';
      };
    });
  };
}
