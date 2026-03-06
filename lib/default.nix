{ pkgs, superdirt, vowel, dirt-samples, lib, ... }:

let
  runnerTemplate = builtins.readFile ./runner-template.hs;
  scBootTemplate = builtins.readFile ./sc-boot-template.sc;

  # Build a directory containing SuperDirt + Vowel quarks and a sclang config
  mkSuperDirtQuark = { withSamples ? false }:
    pkgs.runCommand "superdirt-quark"
      {
        inherit superdirt vowel;
        buildInputs = [ ];
      }
      ''
        mkdir -p $out/quark/SuperDirt
        mkdir -p $out/quark/Vowel

        cp -r $superdirt/. $out/quark/SuperDirt/
        cp -r $vowel/.    $out/quark/Vowel/

        ${lib.optionalString withSamples ''
          mkdir -p $out/samples
          ln -s ${dirt-samples} $out/samples/Dirt-Samples
        ''}

        cat > $out/sclang_conf.yaml <<EOF
includePaths:
  - $out/quark
EOF
      '';

  # Compile user Tidal code into a binary
  mkTidalRunner = { code, durationMicros ? 4000000 }:
    let
      # Each line of user code must be indented to the do-block level (2 spaces)
      # so GHC's layout rule keeps them inside main's do-block.
      indentedCode =
        lib.concatStringsSep "\n  "
          (lib.splitString "\n" (lib.removeSuffix "\n" code));

      src = pkgs.writeText "tidal-runner.hs"
        (builtins.replaceStrings
          [ "@@TIDAL_CODE@@" "@@DURATION_MICROS@@" ]
          [ indentedCode    (toString durationMicros) ]
          runnerTemplate);

      ghc = pkgs.haskellPackages.ghcWithPackages (p: [ p.tidal ]);
    in
    pkgs.runCommand "tidal-runner"
      {
        buildInputs = [ ghc ];
        inherit src;
      }
      ''
        mkdir -p $out/bin
        ghc -O2 -o $out/bin/tidal-runner $src
      '';

  # Generate the SuperCollider startup script
  mkScStartScript = { quarkDrv, withSamples ? false }:
    let
      samplesLine =
        if withSamples
        then ''~dirt.loadSoundFiles("${quarkDrv}/samples/Dirt-Samples/*");''
        else "// samples not loaded (withSamples = false)";
    in
    pkgs.writeText "sc-boot.scd"
      (builtins.replaceStrings
        [ "@@SAMPLES_LINE@@" ]
        [ samplesLine ]
        scBootTemplate);

  # Main entry point: assemble everything into a runnable shell application
  mkTidalPiece =
    { code ? null
    , file ? null
    , duration ? 4
    , withSamples ? false
    }:
    assert lib.assertMsg
      (code != null || file != null)
      "des-pas: either 'code' or 'file' must be provided";
    assert lib.assertMsg
      (!(code != null && file != null))
      "des-pas: 'code' and 'file' are mutually exclusive";

    let
      tidalCode =
        if code != null
        then code
        else builtins.readFile file;

      durationMicros = duration * 1000000;

      quarkDrv   = mkSuperDirtQuark { inherit withSamples; };
      runnerDrv  = mkTidalRunner { code = tidalCode; inherit durationMicros; };
      scBootScd  = mkScStartScript { inherit quarkDrv withSamples; };
    in
    pkgs.writeShellApplication {
      name = "des-pas";
      runtimeInputs = [ pkgs.supercollider-with-sc3-plugins ];
      text = ''
        sclang_conf="${quarkDrv}/sclang_conf.yaml"
        sc_boot="${scBootScd}"
        runner="${runnerDrv}/bin/tidal-runner"

        # Route JACK through PipeWire by preloading PipeWire's JACK compatibility library.
        # Without this, scsynth looks for a real JACK server and fails when only PipeWire is running.
        export LD_LIBRARY_PATH="${pkgs.pipewire.jack}/lib''${LD_LIBRARY_PATH:+:''${LD_LIBRARY_PATH}}"

        # Start sclang / SuperDirt, capturing output so we can detect when it's ready
        sc_log=$(mktemp)
        sclang -l "$sclang_conf" "$sc_boot" > "$sc_log" 2>&1 &
        SCLANG_PID=$!

        # Ensure sclang and log are cleaned up when this script exits
        trap 'kill "$SCLANG_PID" 2>/dev/null || true; rm -f "$sc_log"' EXIT

        # Wait until SuperDirt signals readiness (max 15s fallback)
        timeout=15
        while ! grep -q "SuperDirt: ready" "$sc_log" 2>/dev/null; do
          sleep 0.2
          timeout=$(( timeout - 1 ))
          [ "$timeout" -le 0 ] && break
        done

        # Run the compiled Tidal piece
        "$runner"
      '';
    };

in
{
  inherit mkTidalPiece mkSuperDirtQuark mkTidalRunner mkScStartScript;
}
