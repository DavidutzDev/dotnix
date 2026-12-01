# desktop-btw: the main desktop. Hardware is in hardware.nix, disks in disko.nix.
{ self, inputs, ... }: {
  flake.nixosModules.desktop-btwConfiguration =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = with self.nixosModules; [
        desktop-btwHardware
        desktop-btwDisko
        impermanence
        boot
        nix
        audio
        network
        performance
        virtualisation
        gaming
        desktop
        hyprland
        davidutz
        # Work settings, from a local checkout kept out of this repository.
        "${inputs.unxwares}/nixos.nix"
        inputs.openghub.nixosModules.default
      ];

      networking.hostName = "desktop-btw";
      time.timeZone = "Europe/Brussels";
      i18n.defaultLocale = "en_US.UTF-8";
      services.xserver.xkb.layout = "gb";
      console.keyMap = "uk";

      # --- boot ---

      # Windows boots from its own disk (sda) and ESP. Limine hands over to its boot
      # manager, which the firmware checks against Microsoft's key.
      boot.loader.limine.extraEntries = ''
        /Windows
          protocol: efi
          path: guid(33940122-b476-4416-b828-22ddb977b460):/EFI/Microsoft/Boot/bootmgfw.efi
      '';

      boot.plymouth.enable = true;
      boot.kernelParams = [
        "quiet" # plymouth adds "splash"
        # single-GPU passthrough, see below
        "iommu=pt"
        "pcie_acs_override=downstream,multifunction"
      ];

      # Closest nixpkgs kernel to linux-cachyos, and it carries the ACS override
      # patch that pcie_acs_override below needs.
      # Held back by the nixpkgs-kernel input, see flake.nix.
      boot.kernelPackages =
        (import inputs.nixpkgs-kernel {
          inherit (pkgs.stdenv.hostPlatform) system;
          inherit (config.nixpkgs) config;
        }).linuxPackages_zen;

      # --- GPU: GTX 1060 (Pascal) ---

      # Pascal needs the proprietary module; the 580 branch is its last one
      # (CachyOS: nvidia-580xx-dkms).
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        extraPackages = [ pkgs.nvidia-vaapi-driver ]; # CachyOS: libva-nvidia-driver
      };
      hardware.nvidia = {
        open = false;
        modesetting.enable = true;
        powerManagement.enable = true; # nvidia-suspend/resume/hibernate
        nvidiaSettings = true;
        package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
      };

      # --- single-GPU passthrough (~/win-vm) ---

      # The scripts in ~/win-vm bind the GPU to vfio-pci at VM start.
      boot.extraModprobeConfig = "options kvm ignore_msrs=1";

      # --- firewall ---

      networking.firewall.allowedTCPPorts = [ 25567 ];

      # Dev servers, reachable from phones on the home Wi-Fi only: Vite (5173) and the
      # Partycipate API (3000). IPv4 from 192.168.0.0/24, so the machine's public IPv6
      # addresses stay closed. Over Tailscale they are already open (trusted interface).
      networking.firewall.extraCommands = ''
        iptables -A nixos-fw -p tcp -s 192.168.0.0/24 -m multiport --dports 3000,5173 -j nixos-fw-accept
      '';
      networking.firewall.extraStopCommands = ''
        iptables -D nixos-fw -p tcp -s 192.168.0.0/24 -m multiport --dports 3000,5173 -j nixos-fw-accept 2>/dev/null || true
      '';

      # Sinkhole BattlEye hosts via /etc/hosts.
      networking.hosts."0.0.0.0" = [
        "paradise-s1.battleye.com"
        "test-s1.battleye.com"
        "paradiseenhanced-s1.battleye.com"
      ];

      # --- peripherals ---

      hardware.bluetooth.enable = true;
      services.ratbagd.enable = true; # Piper
      programs.openghub.enable = true; # its udev rule covers hidraw and uinput
      services.udev.packages = [
        pkgs.oversteer # wheel permissions
        # Lets the browser open Logitech HID++ devices over WebHID (~/personal/hidpp-web).
        # USB and receivers match on idVendor, Bluetooth on the HID bus ID (0005). A 70-
        # file, not services.udev.extraRules (99-local.rules): uaccess only applies to
        # tags set before 73-seat-late.rules runs.
        (pkgs.writeTextDir "lib/udev/rules.d/70-hidpp-web.rules" ''
          SUBSYSTEM=="hidraw", ATTRS{idVendor}=="046d", MODE="0660", TAG+="uaccess"
          SUBSYSTEM=="hidraw", KERNELS=="0005:046D:*", MODE="0660", TAG+="uaccess"
        '')
      ];

      services.displayManager.sddm = {
        enable = true;
        wayland.enable = true;
      };

      # users.mutableUsers is off (impermanence), so the password comes from a file on
      # the persistent subvolume. Create it with `mkpasswd` during install (INSTALL.md).
      users.users.davidutz.hashedPasswordFile = "/persist/passwords/davidutz";

      # Your home on this machine, through the `hm` alias from users/davidutz/account.nix:
      # the desktop, the coding agents, and a host-only package.
      hm.imports = with self.homeModules; [
        davidutzDesktop
        davidutzAgents
      ];
      hm.home.packages = with pkgs; [
        nvtopPackages.nvidia
      ];

      # Main monitor on the right; the left one holds workspace 10 (Discord, Spotify).
      hm.wayland.windowManager.hyprland.extraConfig = ''
        hl.monitor({ output = "DP-3", mode = "1920x1080@165", position = "1920x0", scale = 1 })
        hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60", position = "0x0", scale = 1 })

        for ws = 1, 9 do
          hl.workspace_rule({ workspace = tostring(ws), monitor = "DP-3", default = true })
        end
        hl.workspace_rule({ workspace = "10", monitor = "HDMI-A-1", default = true, layout = "scrolling" })

        -- Mochi's switchable screen share adds a virtual monitor, MOCHI-SHARE, while an
        -- app shares. Hyprland gives every monitor a workspace and would hand it the
        -- lowest free number, so SUPER + 6..9 sent focus and windows to a screen nobody
        -- sees. Give it a named workspace of its own instead.
        hl.workspace_rule({ workspace = "name:share", monitor = "MOCHI-SHARE", default = true })

        -- Wine takes the X primary output as the Windows primary display. With none set it
        -- picks HDMI-A-1, and fullscreen games on DP-3 then trap the X pointer on the left
        -- monitor (The Sims 4 ignored the mouse). XWayland can start after this hook, so retry.
        hl.on("hyprland.start", function()
          hl.exec_cmd("sh -c 'for i in $(seq 20); do ${pkgs.xrandr}/bin/xrandr --output DP-3 --primary && exit; sleep 0.5; done'")
        end)

        hl.env("GBM_BACKEND", "nvidia-drm")
        hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
      '';

      system.stateVersion = "26.05";
    };
}
