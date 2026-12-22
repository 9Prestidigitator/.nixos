{pkgs}: let
  # Use the release's matching dependency jars, without running the bundled JVM.
  release = pkgs.fetchurl {
    name = "projectconverter.deb";
    url = "https://mossgrabers.de/Software/ProjectConverter/ProjectConverter-Installers-ubuntu-latest/projectconverter_1.2.14_amd64.deb";
    hash = "sha256-kAJlYHy3a5ojKei2Ddobv2U4a2vYjEvOqW5YwUv3ZeM=";
  };
  source = pkgs.fetchurl {
    name = "projectconverter.tar.gz";
    url = "https://codeload.github.com/git-moss/ProjectConverter/tar.gz/d198808772f0b076d04db022eb8ae7d63a09b537";
    hash = "sha256-ZJ/ROHAvIqEAZLIjfDVEzz/W1tDf0FlOFW2yRecGfaU=";
  };
  converter =
    pkgs.runCommand "projectconverter-headless-1.2.14" {
      nativeBuildInputs = with pkgs; [binutils zstd jdk25_headless];
    } ''
      ar p ${release} data.tar.zst | tar --zstd -xf - ./opt/projectconverter/lib/app
      mkdir -p "$out/lib" "$out/classes"
      cp opt/projectconverter/lib/app/*.jar "$out/lib/"
      tar xf ${source}
      cp ProjectConverter-*/src/main/java/de/mossgrabers/projectconverter/format/{reaper/ReaperDetector,dawproject/DawProjectCreator}.java .
      cp ${./Export.java} Export.java

      # Fix the GUI choices to embedded media and the original arrangement.
      substituteInPlace ReaperDetector.java --replace-fail 'this.doNotCompressAudioFiles.isSelected ()' false
      substituteInPlace DawProjectCreator.java --replace-fail 'this.replaceArrangement.isSelected ()' false
      # Backport upstream fixes for missing tempo envelopes and folder metadata.
      sed -i '/for (final Point point: envelope.points)/i\        if (envelope != null)
        /convertFolderStructure (folderStructure, track, channel, getIntParams/a\        else folderStructure.folderTracks.add (track);
      ' ReaperDetector.java
      javac -proc:none -cp "$out/lib/*" -d "$out/classes" *.java
    '';
in
  pkgs.writeShellScript "export-dawproject" ''
    set -eu
    export PATH=${pkgs.lib.makeBinPath [pkgs.coreutils]}:$PATH
    sourceFile=$1 destination=$2 status=$3 mode=$4
    exec 2>"$status.log"
    work=""
    finish() {
      result=$?
      if [ -n "''${work:-}" ]; then rm -rf -- "$work"; fi
      printf '%s\n' "$result" >"$status"
    }
    trap finish EXIT
    if [ "$mode" = bitwig ] && ! command -v bitwig-studio >/dev/null; then
      echo "Bitwig Studio is unavailable. Use /xd to export without opening it." >&2
      exit 1
    fi
    mkdir -p -- "$(dirname "$destination")"
    work=$(mktemp -d "$(dirname "$destination")/.convert-XXXXXXXX")
    ${pkgs.jdk25_headless}/bin/java -cp '${converter}/classes:${converter}/lib/*' Export "$sourceFile" "$work"
    mv --update=none-fail -- "$work"/*.dawproject "$destination"
    if [ "$mode" = bitwig ]; then
      bitwig-studio "$destination" </dev/null >/dev/null 2>&1 &
    fi
  ''
