{ lib, pkgs, ... }:
{
  home.packages =
    with pkgs;
    [
      # Data, networking, and system inspection
      btop
      gron
      htop
      iperf3
      jless
      jq
      ncdu
      nmap
      rsync
      smartmontools
      tlrc
      tree
      unzip
      wakeonlan
      wget
      yq-go

      # Homelab / ops
      age
      ansible
      lazydocker
      rclone
      sops
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
      lm_sensors
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
      blueutil
      iproute2mac
      k9s
      kubernetes-helm
      m1ddc
      moreutils
      mosh
      watch
      wireguard-tools
    ];
}
