# PipeWire with PulseAudio, ALSA and JACK compatibility (home-sweet-home: system/audio).
{
  flake.nixosModules.audio = {
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      jack.enable = true;

      # Discord's voice engine asks for 360 samples (7.5 ms), which pulls the whole
      # graph down to a 256 quantum. The EasyEffects chain can't keep up at that size
      # and xruns, which is the crackling heard only while Discord runs. Hold Discord
      # at 1024 (21 ms), the graph's default. Check with `pw-top`: the headset's
      # QUANT column should read 1024 and EasyEffects' ERR column should stop rising.
      extraConfig.pipewire-pulse."92-discord-quantum" = {
        "pulse.rules" = [
          {
            matches = [ { "application.process.binary" = "~.*Discord.*"; } ];
            actions.update-props."pulse.min.quantum" = "1024/48000";
          }
        ];
      };
    };
  };
}
