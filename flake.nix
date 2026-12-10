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

    # Third-party agent skills (nix/third-party-skills.nix).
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
    inputs@{
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      ...
    }:
    let
      thirdPartySkills = import ./nix/third-party-skills.nix inputs;
    in
    {
      homeManagerModules = {
        common = ./nix/common.nix;
        externalTools = ./nix/external-tools.nix;
        default = ./nix/common.nix;
        # Shared non-NixOS Linux setup. Each profile sets home.username.
        linux = {
          imports = [
            ./nix/linux.nix
            thirdPartySkills
            inputs.rex.homeManagerModules.default
          ];
        };
      };

      # Personal x86_64 Linux machine.
      homeConfigurations.linux = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
        modules = [
          self.homeManagerModules.linux
          ./nix/personal/linux.nix
          { home.username = "mg"; }
        ];
      };

      # Shared macOS setup. Each profile sets system.primaryUser, that user's
      # home directory, and system.stateVersion.
      darwinModules.default = {
        imports = [
          ./nix/darwin.nix
          home-manager.darwinModules.home-manager
          { home-manager.sharedModules = [ thirdPartySkills ]; }
        ];
      };

      # Personal Apple Silicon Mac.
      darwinConfigurations.darwin = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        modules = [
          self.darwinModules.default
          ./nix/personal/darwin.nix
          {
            system.primaryUser = "mg";
            system.stateVersion = 6;
            users.users.mg.home = "/Users/mg";
          }
        ];
      };
    };
}
