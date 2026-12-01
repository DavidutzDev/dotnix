{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    # The kernel only, held at 7.2.15-zen1 (generation 135). zen 7.3.4 panics at boot
    # on this board: a NULL dereference in process_one_work right after the B550
    # chipset's xHCI controller (1022:43ee) registers. Drop this input, and take
    # linuxPackages_zen from "nixpkgs" again, once a newer zen boots.
    nixpkgs-kernel.url = "github:nixos/nixpkgs/1d060086d60cb76a40cf37109f979d88a5bd6396";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:denful/import-tree";

    # Declarative disk layout: partitions, filesystems, btrfs subvolumes.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Keeps chosen state across the root wipe on every boot.
    preservation.url = "github:nix-community/preservation";

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The desktop shell: bar, launcher, notifications, OSD and power menu.
    mochi = {
      url = "github:Davidutz19/mochi";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Theming for every app it knows, from the palette in users/davidutz/theme.nix.
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    # Discord with Equicord, configured declaratively (plugins, themes).
    nixcord = {
      url = "github:FlameFlag/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nixpkgs-packages.follows = "nixpkgs";
      inputs.nixpkgs-ci.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
      # Only its own tests use these.
      inputs.nix-darwin.follows = "";
      inputs.treefmt-nix.follows = "";
    };

    # Mochi plugin: the wallpaper picker (users/davidutz/desktop/wallpapers). A local
    # checkout while it is developed; `nix flake update mochi-wallpaper-selector`
    # takes its latest commit.
    mochi-wallpaper-selector = {
      url = "git+file:///home/davidutz/personal/mochi-wallpaper-selector";
      flake = false;
    };

    # Work settings kept out of this public repository, such as a company's internal
    # root certificate. A local checkout; `nix flake update unxwares` takes its latest
    # commit.
    unxwares = {
      url = "git+file:///home/davidutz/work/unxwares/nix";
      flake = false;
    };

    # Declarative Flatpak apps and remotes (Sober).
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";

    # OpenGHub, an open source Logitech G HUB. On the fork's nix-flake branch until
    # Slyvan25/OpenGHub merges the flake; then "github:Slyvan25/OpenGHub".
    openghub = {
      url = "github:Davidutz19/OpenGHub/nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Agent skills and instructions, linked in by the agents profile. It is a flake, so
    # the Home Manager module that links them ships with the repo. It has no inputs of
    # its own, so there is nothing to follow.
    dotagents.url = "github:Davidutz19/dotagents";

    # League of Legends through Darling. It pins its own nixpkgs on purpose: the
    # Darling build is tested against that toolchain.
    # Temporarily on the fd-limit fix until lucannez64/darling-lol#107 is merged.
    # From the local checkout: this commit isn't on the Davidutz19/darling-lol fork.
    # Back to "github:Davidutz19/darling-lol/fix/darlingserver-fd-limit" once it is.
    darling-lol.url = "git+file:///home/davidutz/personal/darling-lol?rev=cb1c9c2354b21c4861f03493360d1d2182ecc843";
  };

  outputs =
    inputs@{
      flake-parts,
      home-manager,
      import-tree,
      nixpkgs,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } (import-tree ./modules);
}
