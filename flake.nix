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
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      ...
    }:
    {
      # Linux hosts, named by username so `home-manager switch --flake ~/dotfiles`
      # picks the entry for $USER.
      homeConfigurations = nixpkgs.lib.genAttrs [ "mg" "mgrossman" ] (
        username:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
          modules = [
            ./nix/linux.nix
            { home.username = username; }
          ];
        }
      );

      homeManagerModules = {
        common = ./nix/common.nix;
        externalTools = ./nix/external-tools.nix;
        default = ./nix/common.nix;
      };

      # Shared macOS setup. Each profile sets system.primaryUser, that user's
      # home directory, and system.stateVersion.
      darwinModules.default = {
        imports = [
          ./nix/darwin.nix
          home-manager.darwinModules.home-manager
        ];
      };

      # Personal Apple Silicon Mac.
      darwinConfigurations.mac = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        modules = [
          self.darwinModules.default
          ./nix/darwin-personal.nix
          {
            system.primaryUser = "mg";
            system.stateVersion = 6;
            users.users.mg.home = "/Users/mg";
          }
        ];
      };
    };
}
