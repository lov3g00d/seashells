{
  description = "Safe infrastructure provisioning shell";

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
      cloudTool = import ../cloud-auth/cloud.nix {inherit pkgs shared;};

      iacVerifyTool = pkgs.writeShellApplication {
        name = "iac-verify";
        runtimeInputs = shared.base ++ [cloudTool];
        text = builtins.readFile ./iac-verify.sh;
      };
    in {
      default = pkgs.mkShell {
        name = "iac-engine";
        packages = shared.base ++ shared.iac ++ [iacVerifyTool cloudTool];

        shellHook = ''
          export SEASHELL="🏗️ iac-engine"

          printf '\n'
          printf '  \033[1;32m🏗️  iac-engine\033[0m\n'
          printf '  \033[2m─────────────────────────────\033[0m\n'
          printf '  \033[1miac-verify\033[0m        \033[2mverify identity & run\033[0m\n'
          printf '  \033[1miac-verify help\033[0m   \033[2mfull help\033[0m\n'
          printf '\n'
        '';
      };
    });
  };
}
