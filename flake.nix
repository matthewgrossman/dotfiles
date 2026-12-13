{
  description = "Cross-platform Home Manager modules (Linux/macOS) and nix-darwin configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Rex (terminal multiplexer): prebuilt CLI and server, with a home-manager
    # module. Used on Linux; on macOS the rex-app cask brings both.
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Third-party agent skills (nix/modules/agents/third-party-skills.nix).
    mattpocock-skills = {
      url = "git+https://github.com/mattpocock/skills?shallow=1";
      flake = false;
    };
    humanlayer-skills = {
      url = "git+https://github.com/humanlayer/skills?shallow=1";
      flake = false;
    };
    open-agents = {
      url = "git+https://github.com/vercel-labs/open-agents?shallow=1";
      flake = false;
    };
    cursor-plugins = {
      url = "git+https://github.com/cursor/plugins?shallow=1";
      flake = false;
    };
  };

  outputs =
    inputs@{ self, ... }:
    {
      lib = import ./nix/lib { dotfiles = self; };

      homeManagerModules = {
        default = self.homeManagerModules.common;
        common = ./nix/modules/common.nix;
        linux = ./nix/modules/linux.nix;
        shell = ./nix/modules/shell.nix;
        development = ./nix/modules/development.nix;
        operations = ./nix/modules/operations.nix;
        externalTools = ./nix/modules/agents/external-tools.nix;
        agents.imports = [
          ./nix/modules/agents
          (import ./nix/modules/agents/third-party-skills.nix inputs)
        ];
        linuxTerminals.imports = [
          ./nix/modules/terminals/linux.nix
          inputs.rex.homeManagerModules.default
        ];
      };
      darwinModules = {
        default = ./nix/modules/darwin;
        apps = ./nix/modules/darwin/apps.nix;
        preferences = ./nix/modules/darwin/preferences.nix;
        terminals = ./nix/modules/terminals/darwin.nix;
      };

      homeConfigurations = self.lib.mkLinuxHosts {
        inherit inputs;
        repo = "dotfiles";
        hosts.desktop = {
          system = "x86_64-linux";
          module = ./nix/hosts/desktop.nix;
        };
      };

      darwinConfigurations = self.lib.mkDarwinHosts {
        inherit inputs;
        repo = "dotfiles";
        hosts.macbook = {
          system = "aarch64-darwin";
          module = ./nix/hosts/macbook.nix;
        };
      };
    };
}
