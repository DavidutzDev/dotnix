# WinBox 4, MikroTik's RouterOS configuration tool (native Linux build, unfree).
# openFirewall lets in UDP 5678 so the Neighbors tab finds routers on the LAN.
{
  flake.nixosModules.davidutz =
    { pkgs, ... }:
    {
      programs.winbox = {
        enable = true;
        package = pkgs.winbox4;
        openFirewall = true;
      };
    };

  flake.homeModules.davidutzDesktop = {
    davidutz.persist.directories = [ ".local/share/MikroTik" ]; # saved routers and sessions
  };
}
