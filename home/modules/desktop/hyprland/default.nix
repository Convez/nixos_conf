{ pkgs, config, lib, ... }:
let
  cfg = config.myHome.gui.hyprland;
in
with lib;
{
  options.myHome.gui.hyprland = {
    enable = mkEnableOption "Enable hyprland layout config";
    nonNixos = mkEnableOption "non-NixOS workaround: use the distro's kitty/hyprpaper and a full PATH";
    extraConfig = mkOption {
      type = types.lines;
      default = "";
      example = "exec-once = [workspace 3 silent] mattermost-desktop";
      description = "Raw hyprlang lines appended to hyprland.conf (host-specific additions).";
    };
    scale = mkOption {
      type = types.str;
      default = "auto";
      example = "2";
      description = "Monitor scale for all outputs: \"auto\", \"1\", \"1.5\", \"2\", ...";
    };
  };

  config = mkIf cfg.enable {
    wayland.windowManager.hyprland = {
      enable = true;
      # Compositor comes from the system (NixOS module or the distro package).
      package = null;
      portalPackage = null;
      systemd.enable = false;
      inherit (cfg) extraConfig;
      # Keep the hyprlang format (HM's default for new stateVersions is lua).
      configType = "hyprlang";

      settings = import ./settings.nix { inherit pkgs lib config cfg; };
    };

    home.file = {
      ".config/hypr/hyprpaper.conf".source = ./config/hyprpaper.conf;
      ".config/hypr/hyprlock.conf".source = ./config/hyprlock.conf;
      ".config/hypr/hypridle.conf".source = ./config/hypridle.conf;
      ".config/mako".source = ./config/mako;
      ".config/wofi/style.css".source = ./config/wofi_style.css;
      ".config/waybar".source = ./config/waybar;
      ".scripts".source = ./scripts;
    };

    home.packages = with pkgs; [
      wofi caja waybar slurp grim swappy wl-clipboard libnotify
      grimblast jq networkmanagerapplet fish
    ];
  };
}
