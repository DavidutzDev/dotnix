# Chromium, for WebHID pages (Firefox and Zen have no WebHID): hidpp-web, Wootility.
# Device access needs the 70-hidpp-web udev rule on the host.
{
  flake.homeModules.davidutzDesktop = {
    programs.chromium.enable = true;
    # Profile, logins and the per-site device permissions.
    davidutz.persist.directories = [ ".config/chromium" ];
  };
}
