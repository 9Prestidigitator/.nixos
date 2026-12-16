{lib, ...}: let
  assets = ../_assets;
in {
  programs.reaper.resourceFiles.files = lib.listToAttrs (
    map (file: {
      name = lib.removePrefix "${toString assets}/" (toString file);
      value = file;
    })
    (lib.filesystem.listFilesRecursive assets)
  );
}
