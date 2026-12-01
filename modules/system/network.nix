# Network services enabled on CachyOS: NetworkManager, systemd-resolved, avahi (mDNS),
# sshd, Tailscale. home-sweet-home: system/network, system/firewall, system/tailscale.
{
  flake.nixosModules.network = { pkgs, ... }: {
    networking.networkmanager = {
      enable = true;
      plugins = [ pkgs.networkmanager-openvpn ];
    };
    services.resolved.enable = true;

    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    services.openssh = {
      enable = true; # also opens port 22
      settings = {
        PasswordAuthentication = false;
        PermitRootLogin = "no";
      };
    };

    services.tailscale.enable = true;

    # CachyOS uses ufw; NixOS's firewall is on by default. Services open their own
    # ports through openFirewall options, and the tailnet is trusted.
    networking.firewall = {
      enable = true;
      trustedInterfaces = [ "tailscale0" ];
      # The open ports above (sshd, Sunshine, Steam, ...) apply to every interface.
      # The UnxWares WireGuard tunnel (a NetworkManager profile, key kept out of this
      # repo) puts the machine on their 10.0.0.0/8, so refuse new connections from it.
      # Replies to connections made from here still pass.
      extraCommands = ''
        ip46tables -I nixos-fw -i unxwares-pri -m conntrack --ctstate NEW -j nixos-fw-refuse
      '';
      extraStopCommands = ''
        ip46tables -D nixos-fw -i unxwares-pri -m conntrack --ctstate NEW -j nixos-fw-refuse 2>/dev/null || true
      '';
    };

    environment.systemPackages = with pkgs; [ wireguard-tools ];
  };
}
