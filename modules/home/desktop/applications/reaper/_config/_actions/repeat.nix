{
  lib,
  pkgs,
  navigation,
}: let
  helper = ../_scripts/ui/repeat.lua;
  # Keep the original command IDs for scripts we already own.
  record = script:
    script
    // {
      source = pkgs.writeText script.source.name ''
        dofile("${helper}").save({command = "_${script.commandId}", label = ${builtins.toJSON script.description}, count = "repeat"})
        ${script.source.text}
      '';
    };
  owned = map (script: "_${script.commandId}") navigation.scripts;
  # Native commands have no Lua entry point, so register small dispatchers.
  wrap = entry: let
    id = "repeatable_" + lib.replaceStrings ["-" "&"] ["_" "_"] (toString entry.command);
    script = {
      path = "User/${id}.lua";
      commandId = "RS_${id}";
      description = "Which-key: ${entry.label}";
      source = pkgs.writeText "${id}.lua" ''
        local entry = ${lib.generators.toLua {} entry}
        local id = tonumber(entry.command) or reaper.NamedCommandLookup(entry.command)
        if id > 0 then
          reaper.Main_OnCommand(id, 0)
          dofile("${helper}").save(entry)
        end
      '';
    };
  in
    if
      builtins.isAttrs entry.command
      || builtins.elem entry.command owned
      || lib.hasPrefix "_RS_which_key_" (toString entry.command)
      || builtins.elem entry.key [";" "Wheel" "Esc" "S-Esc" "C-Esc" "u" "C-r"]
    then entry
    else
      entry
      // {
        inherit script;
        command = "_${script.commandId}";
      };
in {
  inherit wrap;
  scripts = map record navigation.scripts;
}
