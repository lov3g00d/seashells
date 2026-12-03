{
  pkgs,
  groups,
  mkSeashell,
  ...
}: let
  helper = pkgs.writeShellApplication {
    name = "connect-db";
    runtimeInputs = groups.base ++ groups.data;
    text = builtins.readFile ./connect-db.sh;
  };
in {
  inherit helper;

  shell = mkSeashell {
    name = "data-debug";
    icon = "🗄️";
    color = 34;
    packages = groups.base ++ groups.data ++ [helper];
    commands = [
      ["connect-db" "connect to data source"]
      ["connect-db help" "full help"]
    ];
  };
}
