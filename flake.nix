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
      nix-darwin,
      home-manager,
      ...
    }:
    {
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
