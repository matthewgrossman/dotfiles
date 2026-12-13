{
  # Determinate Nix manages the Nix daemon and /etc/nix/nix.conf.
  nix.enable = false;

  nixpkgs.config.allowUnfree = true;

  programs.zsh.enable = true;

  # nix-darwin replaces Apple's /etc/zprofile, which defaulted LANG and ran
  # path_helper. Keep both behaviors, but append /etc/paths.d entries instead of
  # letting path_helper move system bins ahead of Nix.
  environment.extraInit = ''
    if [ -z "$LANG" ]; then
      export LANG=C.UTF-8
    fi
    for _f in /etc/paths.d/*; do
      [ -r "$_f" ] || continue
      while IFS= read -r _p || [ -n "$_p" ]; do
        case ":$PATH:" in
          *":$_p:"*) ;;
          *) [ -d "$_p" ] && PATH="$PATH:$_p" ;;
        esac
      done < "$_f"
    done
    unset _f _p
    export PATH
  '';

  # Expose zsh plugins installed via Home Manager under /etc/profiles/per-user/$USER/share.
  environment.pathsToLink = [
    "/share/zsh-autosuggestions"
    "/share/zsh-syntax-highlighting"
  ];

  home-manager = {
    useGlobalPkgs = true;
    # Home Manager installs home.packages into ~/.nix-profile itself, so
    # `renix` can apply them without a full darwin-rebuild.
    useUserPackages = false;
    backupFileExtension = "hm-bak";
  };
}
