# Proton VPN, the official GTK app. It connects through NetworkManager (WireGuard or
# OpenVPN profiles it creates itself) and keeps the login in gnome-keyring.
{
  # A full-tunnel WireGuard connection routes everything through the tunnel, so
  # replies to the physical interface fail the strict reverse-path check of NixOS's
  # firewall and get dropped. Loose still drops packets with no route back at all.
  flake.nixosModules.davidutz = {
    networking.firewall.checkReversePath = "loose";
  };

  flake.homeModules.davidutzDesktop =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.proton-vpn ];

      # Settings (protocol, kill switch, auto-connect) and the cached server list.
      davidutz.persist.directories = [
        ".config/Proton"
        ".cache/Proton"
      ];
    };
}
