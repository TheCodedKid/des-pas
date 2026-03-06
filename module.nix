{ desPasLib }:

{ config, lib, pkgs, ... }:

let
  cfg = config.services.desPas;
in
{
  options.services.desPas = {
    enable = lib.mkEnableOption "des pas login sound";

    code = lib.mkOption {
      type    = lib.types.nullOr lib.types.str;
      default = null;
      description = "Inline TidalCycles code to play at login. Mutually exclusive with 'file'.";
      example = ''d1 $ sound "supersaw"'';
    };

    file = lib.mkOption {
      type    = lib.types.nullOr lib.types.path;
      default = null;
      description = "Path to a .tidal file. Mutually exclusive with 'code'.";
      example = lib.literalExpression "./boot.tidal";
    };

    duration = lib.mkOption {
      type    = lib.types.int;
      default = 4;
      description = "How long to play the sound, in seconds.";
    };

    withSamples = lib.mkOption {
      type    = lib.types.bool;
      default = false;
      description = "Whether to load Dirt-Samples (~3 GB). Requires building the samples derivation.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.code != null || cfg.file != null;
        message   = "services.desPas: either 'code' or 'file' must be set.";
      }
      {
        assertion = !(cfg.code != null && cfg.file != null);
        message   = "services.desPas: 'code' and 'file' are mutually exclusive.";
      }
    ];

    warnings = lib.optional (!config.services.pipewire.jack.enable)
      "services.desPas: services.pipewire.jack.enable is false. SuperDirt needs JACK. Enable it or audio will not work.";

    # Runs as the logged-in user after the graphical session (WM + PipeWire) is ready.
    systemd.user.services.des-pas = {
      description = "des pas login sound";
      after       = [ "graphical-session.target" ];
      wantedBy    = [ "graphical-session.target" ];

      serviceConfig = {
        Type            = "oneshot";
        RemainAfterExit = false;
        ExecStart =
          let
            piece = desPasLib.mkTidalPiece {
              inherit (cfg) code file duration withSamples;
            };
          in
          "${piece}/bin/des-pas";
      };
    };
  };
}
