{
  lib,
  pkgs,
  ...
}: let
  trackNavigation = builtins.readFile ./_scripts/navigation/track-navigation.lua;
  trackPrelude = ''
    local r = reaper
    ${trackNavigation}
  '';
  itemAtCursor = trackPrelude + builtins.readFile ./_scripts/items/item-at-cursor.lua;

  trackToggle = mode: exclusive: let
    name = "toggle_${lib.optionalString exclusive "exclusive_"}${mode}";
  in {
    path = "User/${name}.lua";
    commandId = "RS_${name}";
    description = "Toggle ${lib.optionalString exclusive "exclusive "}${mode} on selected visible tracks";
    source = pkgs.writeText "${name}.lua" ''
      ${trackPrelude}
      local mode, exclusive = "${mode}", ${lib.boolToString exclusive}
      ${builtins.readFile ./_scripts/tracks/toggle-mute-solo.lua}
    '';
  };

  # Stem separation
  stemModel = pkgs.fetchurl {
    name = "htdemucs_6s.safetensors";
    url = "https://huggingface.co/set-soft/audio_separation/resolve/939723568b2dca203e61cc7294317ba38549964f/Demucs/htdemucs_6s.safetensors";
    hash = "sha256-9W/mZvC786ZFdkhW7ZD4xd2M9EMLHZZJuU4p7EWqkFc=";
  };
  demucsCpu = pkgs.demucs-rs.overrideAttrs {
    cargoBuildFlags = ["--features=cpu"];
    cargoTestFlags = ["--features=cpu"];
  };
  stemWorker = pkgs.writeShellScript "reaper-stems" ''
    set -eu
    cd -- "$1"
    exec >separation.log 2>&1
    trap 'echo failed > status' EXIT
    export PATH="${lib.makeBinPath [pkgs.coreutils]}:$PATH"
    export XDG_CACHE_HOME="''${XDG_CACHE_HOME:-$HOME/.cache}/reaper-stems"
    mkdir -p "$XDG_CACHE_HOME/demucs-rs"
    ln -sfn ${stemModel} "$XDG_CACHE_HOME/demucs-rs/htdemucs_6s.safetensors"
    mode="$2"
    args=(-m htdemucs_6s --stems "$3" -o . mix.wav)
    failed="$XDG_CACHE_HOME/gpu-failed"
    # Skip Mesa's software Vulkan driver. The native CPU build is much faster.
    export VK_LOADER_DRIVERS_DISABLE="*lvp*''${VK_LOADER_DRIVERS_DISABLE:+,$VK_LOADER_DRIVERS_DISABLE}"

    if [[ "$mode" == Auto && -f "$failed" ]]; then
      echo "Skipping GPU after an earlier failure."
      mode=CPU
    fi
    if [[ "$mode" != CPU ]]; then
      echo "Trying GPU"
      if ${lib.getExe pkgs.demucs-rs} "''${args[@]}"; then
        rm -f -- "$failed"
      else
        touch "$failed"
        if [[ "$mode" == GPU ]]; then exit 1; fi
        echo "GPU failed. Retrying on CPU."
        mode=CPU
      fi
    fi
    if [[ "$mode" == CPU ]]; then
      echo "Using CPU"
      ${lib.getExe demucsCpu} "''${args[@]}"
    fi
    rm -- mix.wav
    trap - EXIT
    echo done > status
  '';

  # Project exports
  logicWriter = pkgs.fetchzip {
    url = "https://codeload.github.com/jonkubis/LogicProFormatWriter/tar.gz/9e1e52a79f7c4c558020c1fa64cd4685a937babe";
    extension = "tar.gz";
    hash = "sha256-QyifvGZC6ZamKkiFwBRlW+i1kCaLtsZEyG1bcZDXfM0=";
  };
  projectConverter = import ./_scripts/export/dawproject/project-converter.nix {inherit pkgs;};
  exportProject = mode: {
    path = "User/export-${mode}.lua";
    commandId = "RS_export_${mode}";
    description =
      if mode == "bitwig"
      then "Export and open in Bitwig"
      else "Export DAWproject";
    source = pkgs.writeText "export-${mode}.lua" ''
      local mode = "${mode}"
      local writer = "${projectConverter}"
      ${builtins.readFile ./_scripts/export/dawproject/export-dawproject.lua}
    '';
  };
  exportLogic = pkgs.writeShellScript "export-logic" ''
    export PYTHONPATH=${logicWriter}
    exec ${lib.getExe pkgs.python3} -sB ${./_scripts/export/logic/export-logic.py} "$@"
  '';
in {
  programs.reaper.actions.scripts = [
    (trackToggle "mute" false)
    (trackToggle "mute" true)
    (trackToggle "solo" false)
    (trackToggle "solo" true)
    {
      path = "User/reveal-item-source.lua";
      commandId = "RS_reveal_item_source";
      description = "Reveal item source in file manager";
      source = pkgs.writeText "reveal-item-source.lua" (itemAtCursor + builtins.readFile ./_scripts/items/reveal-item-source.lua);
    }
    {
      path = "User/select-track-items.lua";
      commandId = "RS_select_track_items";
      description = "Select all items on selected visible tracks";
      source = pkgs.writeText "select-track-items.lua" (trackPrelude + builtins.readFile ./_scripts/selection/select-track-items.lua);
    }
    {
      path = "User/clear-loop.lua";
      commandId = "RS_clear_loop";
      description = "Clear item selection, then loop points";
      source = pkgs.writeText "clear-loop.lua" (builtins.readFile ./_scripts/selection/clear-loop.lua);
    }
    {
      path = "User/reset-selection.lua";
      commandId = "RS_reset_selection";
      description = "Clear all selections except loop points";
      source = pkgs.writeText "reset-selection.lua" (builtins.readFile ./_scripts/selection/reset-selection.lua);
    }
    {
      path = "User/clear-selection.lua";
      commandId = "RS_clear_selection";
      description = "Clear time selection, keep active track, then clear tracks";
      source = pkgs.writeText "clear-selection.lua" (trackPrelude + builtins.readFile ./_scripts/selection/clear-selection.lua);
    }
    {
      path = "User/last-track.lua";
      commandId = "RS_last_track";
      description = "Go to last track";
      source = pkgs.writeText "last-track.lua" ''
        local r = reaper
        ${trackNavigation}
        focusTrack(numberedTrack(r.CountTracks(0) - 1))
      '';
    }
    {
      path = "User/toggle-track-numbers.lua";
      commandId = "RS_toggle_track_numbers";
      description = "Toggle relative track numbers";
      source = pkgs.writeText "toggle-track-numbers.lua" ''
        local r = reaper
        local _, _, section, command = r.get_action_context()
        local enabled = r.GetToggleCommandStateEx(section, command) == 1
        r.SetToggleCommandState(section, command, enabled and 0 or 1)
        r.RefreshToolbar2(section, command)
      '';
    }
    {
      path = "User/zoom-center.lua";
      commandId = "RS_zoom_center";
      description = "Toggle zoom center between mouse and edit/play cursor";
      source = pkgs.writeText "zoom-center.lua" (builtins.readFile ./_scripts/ui/zoom-center.lua);
    }
    {
      path = "User/split-at-playhead.lua";
      commandId = "RS_split_at_playhead";
      description = "Split items at playhead on selected tracks";
      source = pkgs.writeText "split-at-playhead.lua" (trackPrelude + builtins.readFile ./_scripts/items/split-at-playhead.lua);
    }
    {
      path = "User/insert-midi.lua";
      commandId = "RS_insert_midi";
      description = "Insert MIDI items on selected tracks";
      source = pkgs.writeText "insert-midi.lua" (trackPrelude + builtins.readFile ./_scripts/items/insert-midi.lua);
    }
    {
      path = "User/edit-midi-at-cursor.lua";
      commandId = "RS_edit_midi_at_cursor";
      description = "Open MIDI items at edit cursor on selected tracks";
      source = pkgs.writeText "edit-midi-at-cursor.lua" ''
        ${itemAtCursor}
        openItem(r.GetCursorPosition(), 40153, true)
      '';
    }
    {
      path = "User/item-properties-at-playhead.lua";
      commandId = "RS_item_properties_at_playhead";
      description = "Open item properties at playhead on selected visible tracks";
      source = pkgs.writeText "item-properties-at-playhead.lua" ''
        ${itemAtCursor}
        local position = (r.GetPlayState() & 1) ~= 0 and r.GetPlayPosition() or r.GetCursorPosition()
        openItem(position, 40009, false)
      '';
    }
    {
      path = "User/group-tracks.lua";
      commandId = "RS_group_tracks";
      description = "Group selected tracks under a compact, height-locked parent";
      source = ./_scripts/tracks/group-tracks.lua;
    }
    {
      path = "User/open-track-fx.lua";
      commandId = "RS_open_track_fx";
      description = "Open FX chains on selected tracks";
      source = pkgs.writeText "open-track-fx.lua" ''
        ${trackPrelude}
        for _, track in ipairs(selectedVisibleTracks()) do r.TrackFX_Show(track, 0, 1) end
      '';
    }
    {
      path = "User/open-project-directory.lua";
      commandId = "RS_open_project_directory";
      description = "Open project directory in the system file manager";
      source = pkgs.writeText "open-project-directory.lua" (builtins.readFile ./_scripts/project/open-project-directory.lua);
    }

    {
      path = "User/separate-stems.lua";
      commandId = "RS_separate_stems";
      description = "Separate selected audio item into six stems";
      source = pkgs.writeText "separate-stems.lua" ''
        local worker = "${stemWorker}"
        ${builtins.readFile ./_scripts/audio/separate-stems.lua}
      '';
    }

    (exportProject "bitwig")
    (exportProject "dawproject")
    {
      path = "User/export-logic.lua";
      commandId = "RS_export_logic";
      description = "Export Logic Pro project with rendered tracks";
      source = pkgs.writeText "export-logic.lua" ''
        local writer = "${exportLogic}"
        ${builtins.readFile ./_scripts/export/logic/export-logic.lua}
      '';
    }
    {
      path = "User/render-di.lua";
      commandId = "RS_render_di";
      description = "Render selected tracks as dry DIs";
      source = ./_scripts/audio/render-di.lua;
    }
    {
      path = "User/copy-track-color.lua";
      commandId = "RS_copy_track_color";
      description = "Copy active track color";
      source = pkgs.writeText "copy-track-color.lua" ''
        ${trackPrelude}
        local track = activeTrack()
        if track then r.SetExtState("which-key", "track-color", tostring(r.GetTrackColor(track)), false) end
      '';
    }
    {
      path = "User/paste-track-color.lua";
      commandId = "RS_paste_track_color";
      description = "Paste color to selected tracks";
      source = pkgs.writeText "paste-track-color.lua" (trackPrelude + builtins.readFile ./_scripts/tracks/paste-track-color.lua);
    }
    {
      path = "User/track-color-span.lua";
      commandId = "RS_track_color_span";
      description = "Color tracks between selected endpoints";
      source = ./_scripts/tracks/track-color-span.lua;
    }
  ];
}
