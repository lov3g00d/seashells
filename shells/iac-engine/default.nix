{
  pkgs,
  groups,
  mkSeashell,
  helpers,
}: let
  helper = pkgs.writeShellApplication {
    name = "iac-verify";
    runtimeInputs = groups.base ++ [helpers.cloud];
    text = builtins.readFile ./iac-verify.sh;
  };
in {
  inherit helper;

  shell = mkSeashell {
    name = "iac-engine";
    icon = "🏗️";
    color = 32;
    packages = groups.base ++ groups.iac ++ [helper helpers.cloud];
    commands = [
      ["iac-verify <cmd>" "verify identity & run"]
      ["iac-verify help" "full help"]
    ];
  };
}
