# Niri centers transient windows over their parent. Move only a uniquely
# identified popup, using its own output even if focus has already changed.
set -eu
# SWELL can report focus one frame before the IPC window list updates.
for delay in 0 0.02 0.04 0.08; do
  sleep "$delay"
  window=$(niri msg --json windows | jq -ec '
    map(select(.is_floating and ((.title // "") | startswith("REAPER which-key - ")))) |
    select(length == 1) | .[0]') && break
done
[[ -n "$window" ]] || exit 0
output=$(niri msg --json workspaces | jq -er --argjson w "$window" '.[] | select(.id == $w.workspace_id) | .output')
read -r id x y < <(niri msg --json outputs | jq -er --arg name "$output" --argjson w "$window" '
  .[$name].logical | [$w.id,
    ([.width - $w.layout.tile_size[0] - 32, 0] | max | floor),
    ([.height - $w.layout.tile_size[1] - 32, 0] | max | floor)] | @tsv')
niri msg action move-floating-window --id "$id" -x "$x" -y "$y"
