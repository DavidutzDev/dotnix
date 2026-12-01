# EasyEffects: effects on the microphone before Discord gets it. Pick "Easy Effects
# Source" as the input device in Discord and turn off Discord's noise suppression,
# echo cancellation and automatic gain, so they don't fight this chain.
#
# The "voice-chat" input preset, in order:
#   filter      high-pass at 80 Hz: desk thumps, hum, fan rumble
#   deepfilternet  removes steady noise (fans, keys). It keeps speech, so it can't
#               remove people talking in the room. nixpkgs' EasyEffects ships it on
#               its LADSPA_PATH, so nothing else needs installing
#   gate        mutes the mic below a level. It's what keeps quieter voices behind
#               you out: you are close to the mic and they are not
#   compressor  evens out loud and quiet parts of your voice
#   limiter     stops clipping at -1 dB
#
# Tuning: open EasyEffects, talk, and watch the gate's input meter. Set
# curve-threshold a few dB above where the room voices peak and below your own
# quietest words. The preset file is read-only (Nix store), so change values here.
{
  flake.homeModules.davidutzDesktop = {
    services.easyeffects = {
      enable = true;
      # Input only: speakers and headphones stay untouched.
      preset.input = "voice-chat";

      extraPresets.voice-chat.input = {
        blocklist = [ ];
        plugins_order = [
          "filter#0"
          "deepfilternet#0"
          "gate#0"
          "compressor#0"
          "limiter#0"
        ];

        "filter#0" = {
          bypass = false;
          type = "High-pass";
          frequency = 80.0;
          slope = "x2"; # 24 dB per octave
        };

        "deepfilternet#0" = {
          bypass = false;
          # Most dB of noise it may remove. 100 is no limit; if your voice sounds
          # thin or robotic, try 30 to 50.
          attenuation-limit = 100.0;
          # Frames below -10 dB local SNR count as pure noise and get suppressed.
          min-processing-threshold = -10.0;
          max-erb-processing-threshold = 30.0;
          max-df-processing-threshold = 20.0;
          post-filter-beta = 0.02;
        };

        "gate#0" = {
          bypass = false;
          # Opens at -36 dB. Raise it (towards -30) if voices behind you still get
          # through, lower it (towards -45) if your own word starts are cut.
          curve-threshold = -36.0;
          curve-zone = -6.0;
          # Closes 6 dB lower than it opens, so it doesn't flutter mid-word.
          hysteresis = true;
          hysteresis-threshold = -6.0;
          hysteresis-zone = -3.0;
          # How much it turns the mic down when closed.
          reduction = -40.0;
          makeup = 0.0;
          attack = 5.0;
          release = 150.0;
        };

        "compressor#0" = {
          bypass = false;
          threshold = -20.0;
          ratio = 3.0;
          knee = -6.0;
          attack = 10.0;
          release = 80.0;
          makeup = 6.0;
        };

        "limiter#0" = {
          bypass = false;
          threshold = -1.0;
          attack = 5.0;
          release = 20.0;
          lookahead = 5.0;
        };
      };
    };
  };
}
