{
  description = "Reusable Nix development shells";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/default";
  };

  outputs = {
    self,
    nixpkgs,
    systems,
  }: let
    inherit (nixpkgs) lib;

    pkgsFor = lib.genAttrs (import systems) (system:
      import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      });
    forEachSystem = f: lib.mapAttrs f pkgsFor;

    seashells = forEachSystem (system: pkgs: let
      args = {
        inherit pkgs;
        groups = import ./shared/packages.nix {inherit pkgs;};
        mkSeashell = import ./shared/mk-seashell.nix {inherit pkgs;};
        helpers = self.packages.${system};
      };
    in
      lib.genAttrs ["cloud-auth" "data-debug" "iac-engine" "k8s-power" "sec-audit"] (name: import ./shells/${name} args));
  in {
    formatter = forEachSystem (_: pkgs: pkgs.alejandra);

    packages =
      lib.mapAttrs (_: shells: {
        cloud = shells.cloud-auth.helper;
        connect-db = shells.data-debug.helper;
        iac-verify = shells.iac-engine.helper;
        k-switch = shells.k8s-power.helper;
        quick-scan = shells.sec-audit.helper;
      })
      seashells;

    devShells = lib.mapAttrs (_: lib.mapAttrs (_: seashell: seashell.shell)) seashells;

    checks = forEachSystem (system: pkgs:
      self.devShells.${system}
      // lib.mapAttrs' (name: shell:
        lib.nameValuePair "${name}-env" (pkgs.runCommand "${name}-env" {
            inherit (shell) nativeBuildInputs shellHook;
            PYTHONPATH = "/inherited";
          } ''
            eval "$shellHook" > /dev/null
            [[ "''${PYTHONPATH-}" == /inherited ]]
            leaked=$(env | grep -E '^(_?PYTHON[A-Z_]*|DETERMINISTIC_BUILD)=' | grep -vxF 'PYTHONPATH=/inherited' || true)
            if [[ -n "$leaked" ]]; then
              echo "${name} changes the Python environment:" >&2
              echo "$leaked" | cut -c1-200 >&2
              exit 1
            fi
            [[ -n "$SEASHELL" ]]
            touch $out
          ''))
      self.devShells.${system}
      // {
        helpers = pkgs.runCommand "helpers" {nativeBuildInputs = [pkgs.jq];} ''
          bash ${./tests/helpers.sh} ${./shells}
          touch $out
        '';
        formatting = pkgs.runCommand "formatting" {nativeBuildInputs = [pkgs.alejandra];} ''
          alejandra --check ${self}
          touch $out
        '';
      });
  };
}
