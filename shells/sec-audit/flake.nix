{
  description = "Security audit shell for vulnerability research";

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

      quickScanTool = pkgs.writeShellApplication {
        name = "quick-scan";
        runtimeInputs = shared.base ++ shared.sec;
        text = builtins.readFile ./quick-scan.sh;
      };
    in {
      default = pkgs.mkShell {
        name = "sec-audit";
        packages = shared.base ++ shared.sec ++ [quickScanTool];

        shellHook = ''
          export SEASHELL="🛡️ sec-audit"

          printf '\n'
          printf '  \033[1;31m🛡️  sec-audit\033[0m\n'
          printf '  \033[2m─────────────────────────────\033[0m\n'
          printf '  \033[1mquick-scan\033[0m          \033[2mrun full audit\033[0m\n'
          printf '  \033[1mquick-scan help\033[0m     \033[2mfull help\033[0m\n'
          printf '\n'
        '';
      };
    });
  };
}
