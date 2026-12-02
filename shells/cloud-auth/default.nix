{
  pkgs,
  groups,
  mkSeashell,
  ...
}: let
  helper = pkgs.writeShellApplication {
    name = "cloud";
    runtimeInputs = groups.base ++ groups.cloud ++ [pkgs.kubectl];
    text = builtins.readFile ./cloud.sh;
  };
in {
  inherit helper;

  shell = mkSeashell {
    name = "cloud-auth";
    icon = "☁️";
    color = 36;
    packages = groups.base ++ groups.cloud ++ groups.k8s ++ [pkgs.terraform helper];
    commands = [
      [''activation=$(cloud) && eval "$activation"'' "select profile"]
      ["cloud ls" "list profiles"]
      ["cloud help" "full help"]
    ];
  };
}
