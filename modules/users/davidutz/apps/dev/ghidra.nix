{
  flake.homeModules.davidutzDesktop =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.ghidra ];
      # Java/Swing windows draw blank white under Hyprland (a non-reparenting compositor) without this.
      home.sessionVariables._JAVA_AWT_WM_NONREPARENTING = "1";
    };
}
