# Spotifast (github.com/crmne/spotifast), a native Spotify client in Rust with no
# browser engine, in place of the official app. On workspace 10, the second monitor.
# Playback needs Spotify Premium.
#
# First start, once: create an app in Spotify's developer dashboard with the redirect
# URI http://127.0.0.1:8989/login and Web API ticked, paste its Client ID into
# Spotifast, sign in, then choose "Set up playback here" (the built-in librespot
# player) or "Set up Soloist" (Spotify's own player, downloaded from Spotify, which
# needs a key from developer.spotify.com/dashboard/soloist). Spotifast keeps both
# grants in gnome-keyring, which persist.nix already keeps.
#
# The release's prebuilt Linux binary, not the project's flake: that flake builds from
# source (Rust plus libprojectM) and has no binary cache. To update, change `version`
# and `hash` to the new release's x86_64-unknown-linux-gnu tarball; its sha256 is in
# that release's checksums.txt. A copy in the Nix store can't replace itself, so
# Spotifast's update window only reports new releases.
#
# Media keys work through MPRIS (Mochi, desktop/mochi.nix), as with the official app:
# `playerctl --player=spotifast`.
{
  flake.homeModules.davidutzDesktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      spotifast = pkgs.stdenv.mkDerivation rec {
        pname = "spotifast";
        version = "0.17.2";
        src = pkgs.fetchurl {
          url = "https://github.com/crmne/spotifast/releases/download/v${version}/spotifast-v${version}-x86_64-unknown-linux-gnu.tar.gz";
          hash = "sha256-ikQ5R451WdcC75A/MqunS+Bj7J9bNa2K/8rhNGu0+tQ=";
        };
        nativeBuildInputs = with pkgs; [
          autoPatchelfHook
          makeWrapper
        ];
        # What the binary links against.
        buildInputs = with pkgs; [
          alsa-lib
          pipewire
          stdenv.cc.cc.lib
        ];
        # spotifast-portable.txt is left out: it marks a copy that may replace itself.
        installPhase = ''
          install -Dm755 spotifast $out/bin/spotifast
          install -Dm644 packaging/applications/spotifast.desktop \
            $out/share/applications/spotifast.desktop
          install -Dm644 packaging/icons/spotifast.svg \
            $out/share/icons/hicolor/scalable/apps/spotifast.svg
        '';
        # Loaded with dlopen at run time, as in the project's own flake.nix: the window
        # system and GL, D-Bus, and libpulse for Soloist.
        postFixup = ''
          wrapProgram $out/bin/spotifast --prefix LD_LIBRARY_PATH : ${
            lib.makeLibraryPath (
              with pkgs;
              [
                dbus
                libxkbcommon
                wayland
                libGL
                libx11
                libxcursor
                libxi
                libxrandr
                libpulseaudio
              ]
            )
          }
        '';
        meta.mainProgram = "spotifast";
      };
      ui = lib.mapAttrs (_: hex: "#${hex}") config.davidutz.theme.ui;
      c = lib.mapAttrs (_: hex: "#${hex}") config.davidutz.theme.colors;

      # The palette as a Spotifast theme, with the same roles as everywhere else.
      # Colour names: docs/_reference/settings-and-files.md, "Custom themes".
      theme = pkgs.writeText "spotifast-theme.json" (
        builtins.toJSON {
          base = "dark";
          colors = {
            window = ui.background;
            panel = ui.background;
            surface = ui.surface;
            surface_hover = ui.raised;
            surface_active = ui.highlight;
            outline = ui.raised;
            text = ui.foreground;
            secondary = c.subtext0;
            dim = ui.muted;
            accent = ui.accent;
            accent_hover = c.lavender;
            on_accent = ui.onAccent;
            danger = ui.danger;
            warning = c.yellow;
          };
        }
      );
      themeFile = "${config.xdg.configHome}/spotifast/themes/dotnix.json";
    in
    {
      home.packages = [ spotifast ];

      # Spotifast skips symlinks in its themes folder, so the theme is copied in,
      # and only when the palette changed. Pick "dotnix" once under Settings,
      # Appearance, Theme. Spotifast on Linux reloads the folder by itself.
      home.activation.spotifastTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if ! cmp -s ${theme} ${lib.escapeShellArg themeFile}; then
          run install -Dm644 ${theme} ${lib.escapeShellArg themeFile}
        fi
      '';

      # Settings, themes, skins and MilkDrop presets; the sign-in state and play
      # history. The audio and artwork caches are dropped.
      davidutz.persist.directories = [
        ".config/spotifast"
        ".local/state/spotifast"
      ];

      wayland.windowManager.hyprland.extraConfig = ''
        hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd("spotifast"))
        hl.window_rule({ name = "spotifast", match = { class = "spotifast" }, workspace = "10" })
      '';
    };
}
