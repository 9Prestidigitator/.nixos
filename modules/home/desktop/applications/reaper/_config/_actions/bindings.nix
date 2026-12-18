{lib}: rec {
  # A count repeats ordinary actions, but operators resolve one range before editing.
  repeatable = entry: entry // {count = "repeat";};
  target = key: label: motion: {inherit key label motion;};
  motion = key: label: name: (target key label name) // {count = "motion";};
  recall = key: label: restore: {inherit key label restore;};
  jump = key: label: target: {inherit key label target;};
  picker = key: label: kind: {
    inherit key label;
    picker = kind;
  };
  boundary = key: label: edge: {inherit key label edge;};
  # Sort composed menus too, keeping shifted keys beside their lowercase bindings.
  sortBindings = lib.sort (a: b: let
    left = lib.toLower a.key;
    right = lib.toLower b.key;
  in
    if left == right
    then a.key > b.key
    else left < right);
  submenu = key: label: children: {
    inherit key label;
    children = sortBindings children;
  };
  action = key: label: command: {inherit key label command;};
  template = key: label: file: {inherit key label file;};
  plugin = key: label: fx: {inherit key label fx;};
  cockos = key: label: plugin key label "VST: ${label} (Cockos)";
}
