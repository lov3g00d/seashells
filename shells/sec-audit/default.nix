{
  pkgs,
  groups,
  mkSeashell,
  ...
}: let
  helper = pkgs.writeShellApplication {
    name = "quick-scan";
    runtimeInputs = groups.base ++ groups.sec;
    text = builtins.readFile ./quick-scan.sh;
  };
in {
  inherit helper;

  shell = mkSeashell {
    name = "sec-audit";
    icon = "🛡️";
    color = 31;
    packages = groups.base ++ groups.sec ++ [helper];
    commands = [
      ["quick-scan" "run full audit"]
      ["quick-scan help" "full help"]
    ];
  };
}
