# TruckersMP for ETS2, as an app-launcher entry. It runs the official Windows
# launcher inside the Proton prefix Steam made for ETS2 (app 227300), through
# protontricks-launch (enabled in system/gaming.nix). The prefix lives in the
# Steam library that holds ETS2, not in this module's state.
#
# If the launcher isn't in the prefix yet, the script installs it. truckersmp.com
# only serves TruckersMP-Setup.exe to logged-in users, so the script can't fetch
# it itself: it opens the download page, waits for the file to land in the
# Downloads folder, copies it to a truckers-mp-XXXXXX folder in the prefix and runs it there.
{
  flake.homeModules.davidutzDesktop =
    { pkgs, ... }:
    let
      truckersmp = pkgs.writeShellApplication {
        name = "truckersmp";
        runtimeInputs = with pkgs; [
          coreutils
          findutils
          jq
          procps
          xdg-user-dirs
          xdg-utils
          zenity
        ];
        # protontricks-launch comes from the system PATH, so it's the build
        # programs.steam.protontricks wraps for this Steam.
        text = ''
          appid=227300
          steam="$HOME/.local/share/Steam"

          # Set when started from inside another Electron app (an editor's
          # terminal, say). It makes the launcher run as plain Node and quit.
          unset ELECTRON_RUN_AS_NODE

          # Wine reads joysticks and wheels through SDL. Steam starts Proton in
          # its runtime container, which ships SDL; protontricks-launch runs it
          # on the host through nix-ld, which doesn't. Without SDL, Wine falls
          # back to hidraw, which only root can open, and the game sees no wheel.
          export LD_LIBRARY_PATH="${pkgs.SDL2}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
          downloads=$(xdg-user-dir DOWNLOAD)

          # Games and their prefixes can sit in any Steam library, so check every
          # library listed in libraryfolders.vdf.
          mapfile -t libraries < <(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"$/\1/p' "$steam/steamapps/libraryfolders.vdf" 2>/dev/null)
          prefix=""
          for library in "''${libraries[@]}"; do
            if [ -d "$library/steamapps/compatdata/$appid/pfx" ]; then
              prefix="$library/steamapps/compatdata/$appid/pfx"
              break
            fi
          done

          # The launcher finds games through Windows Steam's registry keys, which
          # Linux Steam doesn't write, and falls back to C:\Program Files (x86)\Steam.
          # Write the real paths into its options file before every start.
          set_game_paths() {
            local options="$prefix/drive_c/users/steamuser/AppData/Roaming/TruckersMP/launcher-options.json"
            local game id dir exe library path
            mkdir -p "$(dirname "$options")"
            [ -s "$options" ] || echo '{}' >"$options"
            # The launcher drops the whole games object, ours included, unless
            # both games are in it.
            jq '.games.ets2 //= {game: "ets2", path: "", consoleOpts: []}
              | .games.ats //= {game: "ats", path: "", consoleOpts: []}' \
              "$options" >"$options.new"
            mv "$options.new" "$options"
            for game in "ets2 227300 Euro Truck Simulator 2|eurotrucks2.exe" \
                        "ats 270880 American Truck Simulator|amtrucks.exe"; do
              read -r game id rest <<<"$game"
              dir=''${rest%|*}
              exe=''${rest#*|}
              for library in "''${libraries[@]}"; do
                path="$library/steamapps/common/$dir/bin/win_x64/$exe"
                [ -f "$library/steamapps/appmanifest_$id.acf" ] && [ -f "$path" ] || continue
                # Wine maps the Linux root to Z:.
                jq --arg game "$game" --arg path "Z:''${path//\//\\}" \
                  '.games[$game] = (.games[$game] // {consoleOpts: []}) + {game: $game, path: $path}' \
                  "$options" >"$options.new"
                mv "$options.new" "$options"
                break
              done
            done
          }

          info() { zenity --info --title=TruckersMP --width=400 --text="$1"; }
          error() { zenity --error --title=TruckersMP --width=400 --text="$1"; exit 1; }

          # The Squirrel stub, not app-<version>/TruckersMP-Launcher.exe: the stub
          # always starts the newest version after the launcher updates itself.
          find_launcher() {
            local exe="$prefix/drive_c/users/steamuser/AppData/Local/TruckersMP/TruckersMP-Launcher.exe"
            if [ -f "$exe" ]; then echo "$exe"; fi
          }

          # A finished installer in Downloads. Firefox-based browsers create the
          # final name empty and write to <name>.part, so skip those.
          find_installer() {
            local f
            while IFS= read -r f; do
              if [ -s "$f" ] && [ ! -e "$f.part" ]; then
                echo "$f"
                return
              fi
            done < <(find "$downloads" -maxdepth 1 -iname 'truckersmp*setup*.exe' "$@" 2>/dev/null)
          }

          if [ ! -d "$prefix" ]; then
            if zenity --question --title=TruckersMP --width=400 \
              --ok-label="Start ETS2" --cancel-label="Close" \
              --text="ETS2 has no Proton prefix yet.\n\nIn Steam, set ETS2 to use Proton (Properties, Compatibility), start the game once, quit it, then open TruckersMP again."; then
              xdg-open "steam://rungameid/$appid"
            fi
            exit 1
          fi

          set_game_paths

          launcher=$(find_launcher)
          if [ -z "$launcher" ]; then
            installer=$(find_installer)
            if [ -z "$installer" ]; then
              info "TruckersMP isn't installed yet.\n\nThe download page will open. Log in and click download. The installer runs on its own once the download finishes."
              xdg-open https://truckersmp.com/download
              started=$(date +%s)
              # Cancelling the dialog closes the pipe, which ends the loop and,
              # through pipefail, the script.
              while :; do
                installer=$(find_installer -newermt "@$started")
                if [ -n "$installer" ]; then
                  echo 100
                  break
                fi
                echo "# Waiting for TruckersMP-Setup.exe in $downloads"
                sleep 2
              done | zenity --progress --pulsate --auto-close \
                --title=TruckersMP --width=400 --text="Waiting for the download"
              installer=$(find_installer -newermt "@$started")
              [ -n "$installer" ] || exit 1
            fi

            # Copy, not move: the Downloads copy stays until the install works,
            # so a failed run can be retried without downloading again. The copy
            # goes in the prefix's Temp, not /tmp: newer Protons run in Steam's
            # container, which has its own /tmp that Wine can't see.
            temp="$prefix/drive_c/users/steamuser/AppData/Local/Temp"
            mkdir -p "$temp"
            workdir=$(mktemp -d "$temp/truckers-mp-XXXXXX")
            trap 'rm -rf "$workdir"' EXIT
            cp "$installer" "$workdir/TruckersMP-Setup.exe"
            log="''${XDG_STATE_HOME:-$HOME/.local/state}/truckersmp/install.log"
            mkdir -p "$(dirname "$log")"

            # The Squirrel setup installs .NET 4.5.2 when the registry doesn't
            # list .NET 4.5 or newer, and that install fails under Wine. Proton's
            # Wine Mono runs the setup fine, so mark .NET 4.8 as present.
            # shellcheck disable=SC2016 # expanded by protontricks' shell
            protontricks -c '
              for key in "HKLM\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full" \
                         "HKLM\SOFTWARE\Wow6432Node\Microsoft\NET Framework Setup\NDP\v4\Full"; do
                wine reg add "$key" /v Release /t REG_DWORD /d 528040 /f &&
                wine reg add "$key" /v Install /t REG_DWORD /d 1 /f &&
                wine reg add "$key" /v Version /t REG_SZ /d 4.8.03761 /f || exit 1
              done
              wineserver -w
            ' "$appid" >"$log" 2>&1 ||
              error "Couldn't prepare the ETS2 prefix for the installer.\n\nLog: $log"

            protontricks-launch --appid "$appid" "$workdir/TruckersMP-Setup.exe" >>"$log" 2>&1 ||
              error "The TruckersMP installer failed (exit code $?).\n\nLog: $log"

            launcher=$(find_launcher)
            [ -n "$launcher" ] || error "The installer finished, but TruckersMP-Launcher.exe isn't in the ETS2 prefix.\n\nLog: $log"
            rm -f "$installer"

            # The installer starts the launcher when it's done. Don't open a second one.
            sleep 5
            if pgrep -fi 'truckersmp-launcher.exe' >/dev/null; then
              exit 0
            fi
            # exec below skips the EXIT trap.
            rm -rf "$workdir"
          fi

          exec protontricks-launch --appid "$appid" "$launcher"
        '';
      };
    in
    {
      home.packages = [ truckersmp ];
      xdg.desktopEntries.truckersmp = {
        name = "TruckersMP";
        comment = "Euro Truck Simulator 2 multiplayer";
        exec = "truckersmp";
        icon = "steam_icon_227300";
        categories = [ "Game" ];
      };
    };
}
