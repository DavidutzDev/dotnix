# Bitwarden, the password vault, and its SSH agent for the keys stored in the vault.
#
# The agent is part of the desktop app. While the app runs it serves
# ~/.bitwarden-ssh-agent.sock, and every signature asks for approval in the app's
# window. The service below starts the app with the session so the socket is always
# there. Closing the window leaves the app running in the tray, because "Run in
# background" (Settings, on by default since 2026.10) is on; turning it off makes
# closing the window quit the app and stop the agent.
#
# SSH_AUTH_SOCK stays on gcr's agent, because Mochi's auth module adds and forgets keys
# there (`ssh-add -d`, `ssh-add -D`), which Bitwarden's agent doesn't support. A host
# uses the Bitwarden agent when ~/.ssh/config gives it
# `IdentityAgent ~/.bitwarden-ssh-agent.sock`. To list the keys it serves:
#   SSH_AUTH_SOCK=~/.bitwarden-ssh-agent.sock ssh-add -L
#
# Bitwarden locks the vault on screen lock only when something on the session bus sends
# org.freedesktop.ScreenSaver's ActiveChanged. Nothing here does, so Mochi's lock
# doesn't lock the vault; set a vault timeout in the app instead.
{
  # System-wide, not in home.packages: polkit reads actions only from the system
  # profile, and unlocking with the system password needs the
  # com.bitwarden.Bitwarden.unlock action (home-manager issue #5559).
  flake.nixosModules.davidutz =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.bitwarden-desktop ];
    };

  flake.homeModules.davidutzDesktop =
    { lib, pkgs, ... }:
    {
      systemd.user.services.bitwarden = {
        Unit = {
          Description = "Bitwarden vault and SSH agent";
          # After Mochi, whose tray holds the app's icon.
          After = [
            "graphical-session.target"
            "mochid.service"
          ];
          PartOf = [ "graphical-session.target" ];
          Requisite = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = lib.getExe pkgs.bitwarden-desktop;
          # Quitting from the tray exits cleanly and stays quit; a crash restarts it.
          Restart = "on-failure";
          RestartSec = 5;
          Slice = "app-graphical.slice";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };

      # The encrypted vault, the login, and the app's settings, including the SSH
      # agent's approval setting.
      davidutz.persist.directories = [ ".config/Bitwarden" ];

      # The window floats in the middle of the screen. SUPER + / opens it, or brings it
      # to the current workspace when it's open on another one. Escape closes it while
      # it has focus, and the app stays in the tray.
      wayland.windowManager.hyprland.extraConfig = ''
        hl.window_rule({
          name = "bitwarden",
          match = { class = "^bitwarden$" },
          float = true,
          center = true,
          size = "monitor_w*0.55 monitor_h*0.75",
        })

        hl.bind("SUPER + slash", function()
          local bitwarden = hl.get_windows({ class = "bitwarden" })[1]
          if bitwarden == nil then
            -- A second `bitwarden` tells the running app to show its window.
            hl.dispatch(hl.dsp.exec_cmd("bitwarden"))
            return
          end
          local here = hl.get_active_workspace()
          if bitwarden.workspace.name ~= here.name then
            hl.dispatch(hl.dsp.window.move({ workspace = here.name, window = bitwarden, follow = false }))
          end
          hl.dispatch(hl.dsp.focus({ window = bitwarden }))
          hl.dispatch(hl.dsp.window.center({ window = bitwarden }))
        end)

        -- non_consuming: the focused window gets its Escape too, so Escape keeps
        -- working everywhere else.
        hl.bind("Escape", function()
          local active = hl.get_active_window()
          if active ~= nil and active.class == "bitwarden" then
            hl.dispatch(hl.dsp.window.close({ window = active }))
          end
        end, { non_consuming = true })
      '';
    };
}
