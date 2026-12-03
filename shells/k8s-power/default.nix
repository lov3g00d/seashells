{
  pkgs,
  groups,
  mkSeashell,
  ...
}: let
  helper = pkgs.writeShellApplication {
    name = "k-switch";
    runtimeInputs = groups.base ++ groups.k8s;
    text = builtins.readFile ./k-switch.sh;
  };
in {
  inherit helper;

  shell = mkSeashell {
    name = "k8s-power";
    icon = "☸️";
    color = 35;
    packages = groups.base ++ groups.k8s ++ [helper];
    commands = [
      ["k-switch" "switch context/ns"]
      ["k-switch help" "full help"]
    ];
  };
}
