# Minecraft launcher.
{
  flake.homeModules.davidutzDesktop =
    { pkgs, ... }:
    {
      home.packages = [
        (pkgs.prismlauncher.override {
          # Graphene mod fix.
          additionalLibs = with pkgs; [
            alsa-lib
            at-spi2-atk
            at-spi2-core
            atk
            cairo
            cups
            dbus
            expat
            glib
            libdrm
            libgbm
            libX11
            libxcb
            libXcomposite
            libXdamage
            libXext
            libXfixes
            libxkbcommon
            libXrandr
            nspr
            nss
            pango
            stdenv.cc.cc.lib
            udev
          ];
        })
      ];
      davidutz.persist.directories = [ ".local/share/PrismLauncher" ];
    };
}
