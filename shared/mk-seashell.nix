{pkgs}: {
  name,
  icon,
  color,
  packages,
  commands,
}: let
  inherit (pkgs) lib;
  width = lib.foldl' lib.max 0 (map (command: builtins.stringLength (builtins.head command)) commands);
in
  pkgs.mkShell {
    inherit name;

    # One buildEnv keeps propagated inputs out of the shell, so setup hooks such as Python's do not export PYTHONPATH.
    packages = [
      (pkgs.buildEnv {
        name = "${name}-tools";
        paths = packages;
        pathsToLink = ["/bin" "/share"];
      })
    ];

    shellHook = ''
      export SEASHELL=${lib.escapeShellArg "${icon} ${name}"}

      (
        c=$'\033[1;${toString color}m' b=$'\033[1m' d=$'\033[2m' r=$'\033[0m'
        [[ -z "''${NO_COLOR:-}" ]] || c="" b="" d="" r=""
        printf '\n  %s%s  %s%s\n' "$c" ${lib.escapeShellArgs [icon name]} "$r"
        printf '  %s─────────────────────────────%s\n' "$d" "$r"
        printf "  $b%-${toString width}s$r  $d%s$r\n" ${lib.escapeShellArgs (lib.concatLists commands)}
        printf '\n'
      )
    '';
  }
