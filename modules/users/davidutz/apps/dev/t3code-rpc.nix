# Discord Rich Presence for T3 Code (github.com/SSHdotCodes/t3code-rpc). A daemon that
# reads ~/.t3/userdata read-only and sets the activity over Discord's IPC socket,
# $XDG_RUNTIME_DIR/discord-ipc-0, which the Discord app in chat/discord.nix serves. The
# card shows what the agents are doing and a 30-day token total, without chat titles
# or messages. Discord loads the card's art from the repository's `art` branch.
#
# It runs from the TypeScript sources, which Node strips of types; the committed
# dist/ build is deleted so only reviewed code runs. Its `install` command would write
# its own systemd unit, so the service below replaces it.
#
# Settings: `t3code-rpc config set <key> <value>`, kept in ~/.t3code-rpc/config.json.
# `t3code-rpc doctor` checks the socket and T3 Code; `t3code-rpc status` shows the
# current card.
{
  flake.homeModules.davidutzDesktop =
    { lib, pkgs, ... }:
    let
      t3code-rpc = pkgs.stdenvNoCC.mkDerivation {
        pname = "t3code-rpc";
        version = "0.1.0-unstable-2026-11-18";
        src = pkgs.fetchFromGitHub {
          owner = "SSHdotCodes";
          repo = "t3code-rpc";
          rev = "987b3522480f6c330d99ca2ffca060096958f775";
          hash = "sha256-hdAFmH4qSegYYAF0Zm+mHpxv3Oih0hwJPFuy5ZEkhBo=";
        };
        nativeBuildInputs = [ pkgs.makeWrapper ];
        installPhase = ''
          mkdir -p $out/lib/t3code-rpc
          cp -r bin src assets package.json $out/lib/t3code-rpc/
          makeWrapper ${lib.getExe pkgs.nodejs} $out/bin/t3code-rpc \
            --add-flags $out/lib/t3code-rpc/bin/t3code-rpc.js
        '';
        meta.mainProgram = "t3code-rpc";
      };
    in
    {
      home.packages = [ t3code-rpc ];

      systemd.user.services.t3code-rpc = {
        Unit = {
          Description = "T3 Code Discord Rich Presence";
          After = [ "graphical-session.target" ];
          PartOf = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = "${lib.getExe t3code-rpc} run";
          # It reconnects to Discord on its own, so Discord can start later or restart.
          Restart = "on-failure";
          RestartSec = 10;
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };

      davidutz.persist.directories = [ ".t3code-rpc" ];
    };
}
