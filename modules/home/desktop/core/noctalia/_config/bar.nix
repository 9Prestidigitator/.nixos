{
  pkgs,
  lib,
  ...
}: {
  programs.noctalia.settings = {
    bar = {
      order = ["default"];
      default = {
        smart_auto_hide = true;
        layer = "auto";
        scale = 1;
        background_opacity = lib.mkDefault 1;
        thickness = 34;
        padding = 14;

        start = lib.mkDefault ["taskbar" "cat"];
        center = ["control-center"];
        end = [
          "tray"
          "notifications"
          "bluetooth"
          "volume"
          "network"
          "battery"
          "clock"
          "date"
        ];

        panel_overlap = 0;
        margin_edge = 0;
        margin_ends = lib.mkDefault 180;
        radius = lib.mkDefault 60;

        widget_spacing = 8;
        reserve_space = false;
      };
    };

    widget = {
      taskbar = {
        group_by_workspace = true;
        hide_empty_workspaces = true;
        inactive_opacity = 0.9;
        workspace_label_placement = "centered";
      };
      tray = {
        drawer = true;
        pinned = ["Disconnected"];
      };
      volume.show_label = false;
      notifications.hide_when_no_unread = true;
      network.show_label = false;
      battery = {
        display_mode = "graphic";
        hide_when_full = true;
        scale = 0.7;
        show_label = false;
      };
      control-center = {
        scale = 1.5;
        custom_image = "${pkgs.nixos-icons}/share/icons/hicolor/128x128/apps/nix-snowflake-white.png";
      };
      cat = {
        cat_color = "#FFFFFF";
        cat_color_mode = "custom";
        type = "dotnetrob/cat:cat";
      };
    };
  };
}
