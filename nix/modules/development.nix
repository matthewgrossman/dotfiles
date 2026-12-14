{ config, lib, pkgs, ... }:
{
  imports = [ ./external-tools.nix ./skills.nix ];

  options.dotfiles.development = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Include development tools, coding agents and workstation extras.";
  };

  config = lib.mkIf config.dotfiles.development {
    externalTools = {
      opencode.enable = lib.mkDefault true;
      pi.enable = lib.mkDefault true;
      codex.enable = lib.mkDefault true;
    };

    home.packages = with pkgs; [
      atuin
      eza
      ranger
      tree-sitter
      yazi
      zoxide
      gh
      git-lfs
      lazygit

      go
      nodejs
      python3
      ruff
      rustup
      shellcheck
      uv

      btop
      gron
      iperf3
      jless
      nmap
      smartmontools
      tlrc
      wakeonlan
      yq-go
      age
      lazydocker
      rclone
      sops
    ] ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ lm_sensors ];
  };
}
