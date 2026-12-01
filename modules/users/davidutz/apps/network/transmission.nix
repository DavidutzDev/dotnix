# Transmission, the BitTorrent client (GTK app). It opens .torrent files and magnet
# links, and saves to ~/Downloads by default.
{
  flake.homeModules.davidutzDesktop =
    { lib, pkgs, ... }:
    {
      home.packages = [ pkgs.transmission_4-gtk ];

      xdg.mimeApps.enable = true;
      xdg.mimeApps.defaultApplications = lib.genAttrs [
        "application/x-bittorrent"
        "x-scheme-handler/magnet"
      ] (_: "transmission-gtk.desktop");

      # Settings and the torrent list, with each torrent's resume data.
      davidutz.persist.directories = [ ".config/transmission" ];
    };
}
