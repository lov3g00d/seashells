{pkgs, ...}: {
  base = with pkgs; [
    coreutils
    gnugrep
    gnused
    gawk
    jq
    fzf
    starship
    curl
    git
  ];
  cloud = with pkgs; [
    awscli2
    google-cloud-sdk
    azure-cli
  ];
  k8s = with pkgs; [
    kubectl
    k9s
    stern
    kubectx
    kubernetes-helm
  ];
  sec = with pkgs;
    [
      trivy
      semgrep
      gitleaks
    ]
    ++ lib.optionals (lib.meta.availableOn stdenv.hostPlatform zap) [zap];
  iac = with pkgs; [
    terraform
    terragrunt
    ansible
  ];
  data = with pkgs; [
    pgcli
    mycli
    # libserdes 8.3.0 fails to build against glibc 2.44, so kcat ships without Avro support until nixpkgs fixes it.
    (kcat.override {
      libserdes = null;
      avro-c = null;
    })
    redis
  ];
}
