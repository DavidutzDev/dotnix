{
  flake.homeModules.davidutz =
    { pkgs, ... }:
    {
      programs.git = {
        enable = true;
        settings = {
          user.name = "David Gheghea";
          user.email = "david.gheghea@gmail.com";
          init.defaultBranch = "main";
          pull.rebase = true;
        };

        # UnxWares work: repositories under ~/work/unxwares commit as the company
        # address and sign every commit and tag with the UnxWares GPG key. gpg finds
        # the key by its exact email, so the key needs no fingerprint here. Linked
        # worktrees match too, since their git directory sits inside the main repo.
        includes = [
          {
            condition = "gitdir:~/work/unxwares/";
            contents = {
              user.email = "david.gheghea@unxwares.com";
              user.signingKey = "<david.gheghea@unxwares.com>";
              commit.gpgSign = true;
              tag.gpgSign = true;
            };
          }
        ];
      };

      # GPG for commit signing. The agent asks for the passphrase with a GNOME
      # dialog and keeps it for 8 hours, a working day, however long the gaps
      # between signatures are, since an agent's work can go more than an hour
      # without a commit. ~/.gnupg is persisted in persist.nix.
      programs.gpg.enable = true;
      services.gpg-agent = {
        enable = true;
        pinentry.package = pkgs.pinentry-gnome3;
        defaultCacheTtl = 28800;
        maxCacheTtl = 28800;
      };

      programs.lazygit.enable = true;

      # GitHub CLI (`gh`): pull requests, issues and forks. `gh auth login` once;
      # git then pushes over HTTPS with the same credentials.
      programs.gh = {
        enable = true;
        gitCredentialHelper.enable = true;
      };

      # Forgejo CLI (`fj`): issues, pull requests and releases on Forgejo instances
      # such as Codeberg. `fj auth login` once per instance.
      home.packages = [ pkgs.forgejo-cli ];

      # gh and fj logins.
      davidutz.persist.directories = [
        ".config/gh"
        ".local/share/forgejo-cli"
      ];
    };
}
