{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.externalTools;
  installerPath = lib.makeBinPath [
    pkgs.bash
    pkgs.coreutils
    pkgs.curl
    pkgs.gawk
    pkgs.gnugrep
    pkgs.gnused
    pkgs.gnutar
    pkgs.gzip
    pkgs.unzip
  ];
in
{
  options.externalTools = {
    opencode.enable = lib.mkEnableOption "OpenCode via its official self-updating installer";
    pi.enable = lib.mkEnableOption "pi via its official installer";
    codex.enable = lib.mkEnableOption "Codex CLI via its official self-updating installer";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.opencode.enable {
      home.sessionPath = [ "$HOME/.opencode/bin" ];

      # Bootstrap OpenCode via its official self-updating installer when not yet present.
      # Upgrades are managed directly via `opencode upgrade`.
      home.activation.installOpenCode = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if [ ! -x "$HOME/.opencode/bin/opencode" ]; then
          run env PATH="${installerPath}:$PATH" \
            ${lib.getExe pkgs.bash} -c '${lib.getExe pkgs.curl} -fsSL https://opencode.ai/v2/install | ${lib.getExe pkgs.bash} -s -- --no-modify-path'
        fi
      '';
    })

    (lib.mkIf cfg.pi.enable {
      home.sessionPath = [
        "$HOME/.config/pi/bin"
        "$HOME/.pi/agent/bin"
      ];

      # Bootstrap pi via its official installer when not yet present.
      home.activation.installPi = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if [ ! -x "$HOME/.config/pi/bin/pi" ] && [ ! -x "$HOME/.pi/agent/bin/pi" ] && [ ! -x "$HOME/bin/pi" ]; then
          # The installer needs Node.js and npm, which may not be on PATH yet.
          # Run detached from /dev/tty with TERM=dumb so pi's installer skips
          # interactive prompts and animations on both macOS and Linux.
          run env TERM=dumb PATH="${installerPath}:${lib.makeBinPath [ pkgs.nodejs ]}:$PATH" \
            ${lib.getExe pkgs.python3} -c 'import subprocess, sys; sys.exit(subprocess.run(sys.argv[1:], stdin=subprocess.DEVNULL, start_new_session=True).returncode)' \
            ${lib.getExe pkgs.bash} -c '${lib.getExe pkgs.curl} -fsSL https://pi.dev/install.sh | ${lib.getExe pkgs.bash}'
        fi
      '';
    })

    # nixpkgs' codex trails upstream releases, which come out several times a week.
    (lib.mkIf cfg.codex.enable {
      home.sessionPath = [ "$HOME/.local/bin" ];

      # Bootstrap Codex via its official self-updating installer when not yet present.
      home.activation.installCodex = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if [ ! -x "$HOME/.local/bin/codex" ]; then
          # ~/.local/bin on PATH stops the installer from editing shell profiles.
          run env PATH="$HOME/.local/bin:${installerPath}:$PATH" CODEX_NON_INTERACTIVE=1 \
            ${lib.getExe pkgs.bash} -c '${lib.getExe pkgs.curl} -fsSL https://chatgpt.com/codex/install.sh | ${lib.getExe pkgs.bash}'
        fi
      '';
    })
  ];
}
