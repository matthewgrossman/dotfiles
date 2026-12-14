{ dotfiles, hostSystem, lib, pkgs, ... }:
let
  # Imports are resolved before pkgs is available.
  linux = lib.hasSuffix "-linux" hostSystem;
in
{
  imports = [
    ./external-tools.nix
    ./skills.nix
    (import ./links.nix).development
  ] ++ lib.optional linux dotfiles.inputs.rex.homeManagerModules.default;

  config = {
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
    ] ++ lib.optionals linux [ lm_sensors herdr-core ];
  } // lib.optionalAttrs linux {
    # On macOS the Homebrew casks provide Rex and Herdr.
    programs.rex = {
      enable = true;
      sshGuard = false; # We don't manage ~/.ssh/config with Home Manager.
    };
    services.rex.enable = true;
  };
}
