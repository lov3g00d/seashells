{
  description = "Data plane debugging shell for databases and queues";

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

      connectDbTool = pkgs.writeShellApplication {
        name = "connect-db";
        runtimeInputs = shared.base ++ shared.data;
        text = builtins.readFile ./connect-db.sh;
      };
    in {
      default = pkgs.mkShell {
        name = "data-debug";
        packages = shared.base ++ shared.data ++ [connectDbTool];

        shellHook = ''
          export SEASHELL="🗄️ data-debug"

          printf '\n'
          printf '  \033[1;34m🗄️  data-debug\033[0m\n'
          printf '  \033[2m─────────────────────────────\033[0m\n'
          printf '  \033[1mconnect-db\033[0m        \033[2mconnect to data source\033[0m\n'
          printf '  \033[1mconnect-db help\033[0m    \033[2mfull help\033[0m\n'
          printf '\n'
        '';
      };
    });
  };
}
