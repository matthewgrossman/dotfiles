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
      homeManagerModules = {
        common = ./nix/common.nix;
        externalTools = ./nix/external-tools.nix;
        default = ./nix/common.nix;
        # Shared non-NixOS Linux setup. Each profile sets home.username.
        linux = ./nix/linux.nix;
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
