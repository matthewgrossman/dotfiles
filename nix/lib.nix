{ dotfiles }:
let
  # repo is the checkout path relative to the managed user's home.
  identity = repo: name: { config, ... }: {
    xdg.configFile."dotfiles/flake".text = "${config.home.homeDirectory}/${repo}#${name}";
  };
in
{
  mkLinuxHosts =
    { inputs, repo, hosts }:
    builtins.mapAttrs (
      name: { system, module }:
      inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = inputs.nixpkgs.legacyPackages.${system};
        extraSpecialArgs = { inherit dotfiles inputs; hostSystem = system; };
        modules = [ module (identity repo name) ];
      }
    ) hosts;

  mkDarwinHosts =
    { inputs, repo, hosts }:
    builtins.mapAttrs (
      name: { system, module }:
      inputs.nix-darwin.lib.darwinSystem {
        inherit system;
        specialArgs = { inherit dotfiles inputs; };
        modules = [
          module
          inputs.home-manager.darwinModules.home-manager
          ({ config, ... }: {
            home-manager.extraSpecialArgs = { inherit dotfiles inputs; hostSystem = system; };
            home-manager.users.${config.system.primaryUser}.imports = [ (identity repo name) ];
          })
        ];
      }
    ) hosts;
}
