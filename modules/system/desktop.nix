# Desktop services that aren't tied to the compositor: file manager backends,
# Flatpak (Sober), Sunshine streaming, and running prebuilt binaries.
{ inputs, ... }:
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    let
      hyprctl = "${config.programs.hyprland.package}/bin/hyprctl";
      # Streams show DP-3 alone: HDMI-A-1 turns off when a Moonlight session starts and
      # comes back, with the same mode as the host config, when the session is quit.
      # DP-3 moves to 0x0 while streaming: left at 1920x0, the layout no longer starts at
      # x=0 and Moonlight's absolute mouse can't reach part of the screen.
      # Mochi's virtual MOCHI-SHARE monitor sits at -20000x-20000 for the same reason:
      # Sunshine sizes the desktop from 0,0 (wlgrab.cpp) while Hyprland spreads absolute
      # pointer input over the whole layout, so the cursor lands far off DP-3. While
      # streaming it moves to 4000x2000, off DP-3's edges so relative motion can't enter it.
      hdmiOff = pkgs.writeShellScript "sunshine-hdmi-off" ''
        ${hyprctl} eval 'hl.monitor({ output = "HDMI-A-1", disabled = true })'
        ${hyprctl} eval 'hl.monitor({ output = "DP-3", mode = "1920x1080@165", position = "0x0", scale = 1 })'
        ${hyprctl} eval 'hl.monitor({ output = "MOCHI-SHARE", mode = "1920x1080@60", position = "4000x2000", scale = 1 })'
      '';
      hdmiOn = pkgs.writeShellScript "sunshine-hdmi-on" ''
        ${hyprctl} eval 'hl.monitor({ output = "MOCHI-SHARE", mode = "1920x1080@60", position = "-20000x-20000", scale = 1 })'
        ${hyprctl} eval 'hl.monitor({ output = "DP-3", mode = "1920x1080@165", position = "1920x0", scale = 1 })'
        ${hyprctl} eval 'hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60", position = "0x0", scale = 1, disabled = false })'
      '';
    in
    {
      imports = [ inputs.nix-flatpak.nixosModules.nix-flatpak ];

      services.gvfs.enable = true; # MTP, trash, network shares in Nautilus
      services.tumbler.enable = true; # thumbnails
      services.udisks2.enable = true;

      services.flatpak = {
        enable = true;
        # nix-flatpak adds Flathub and installs these on switch, then updates them weekly.
        packages = [ "org.vinegarhq.Sober" ]; # Roblox
        update.auto.enable = true;
        # Discord's IPC socket, for Sober's Rich Presence. Sober also needs
        # "discord_rpc_enabled": true in ~/.var/app/org.vinegarhq.Sober/config/sober/config.json
        # (Sober's settings, Discord Rich Presence). Flatpak binds the socket when the
        # app starts, so Discord has to be running before Sober.
        overrides.settings."org.vinegarhq.Sober".Context.filesystems = [ "xdg-run/discord-ipc-0" ];
      };

      services.sunshine = {
        enable = true;
        autoStart = true;
        openFirewall = true;
        # Capture through Hyprland's screencopy protocol. Left unset, Sunshine first asks the
        # desktop portal for screens at every login, which opens the screen-share picker.
        # Any setting here makes the web UI's configuration page read-only.
        settings.capture = "wlr";
        # With HDMI-A-1 off, DP-3 is the only monitor, so Sunshine's default picks it.
        settings.global_prep_cmd = builtins.toJSON [
          {
            do = "${hdmiOff}";
            undo = "${hdmiOn}";
          }
        ];
      };

      hm.davidutz.persist.directories = [
        # Data of Flatpak apps (Sober), and apps installed with `flatpak --user`.
        ".var/app"
        ".local/share/flatpak"
        # Paired clients and Sunshine's own settings.
        ".config/sunshine"
      ];

      # Prebuilt binaries (npm/bun native modules, Unreal Engine, downloaded CLIs)
      # expect /lib64/ld-linux-x86-64.so.2; nix-ld provides it.
      programs.nix-ld.enable = true;
    };
}
