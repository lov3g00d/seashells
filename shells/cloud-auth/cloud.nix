{
  pkgs,
  shared,
}:
pkgs.writeShellApplication {
  name = "cloud";
  runtimeInputs = shared.base ++ shared.cloud ++ [pkgs.kubectl];
  text = builtins.readFile ./cloud.sh;
}
