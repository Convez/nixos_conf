{ pkgs, config, lib, ... }:
let
  cfg = config.myHome.gui.hyprland;
  home = config.home.homeDirectory;

  # On NixOS everything comes from nixpkgs (store paths). On other distros (nonNixos = true)
  # kitty/hyprpaper must be the distro's own binaries (GL/driver access) and the compositor
  # needs the nix profile dirs on PATH, since it does not source the user's shell profile.
  terminal = if cfg.nonNixos then "/usr/bin/kitty" else lib.getExe pkgs.kitty;
  hyprpaper = if cfg.nonNixos then "/usr/bin/hyprpaper" else lib.getExe pkgs.hyprpaper;
  nonNixosPath = lib.concatStringsSep ":" [
    "${config.home.profileDirectory}/bin"
    "/nix/var/nix/profiles/default/bin"
    "/usr/local/sbin" "/usr/local/bin" "/usr/sbin" "/usr/bin" "/sbin" "/bin"
    "/usr/games" "/usr/local/games" "/snap/bin"
  ];

  workspaceBinds = lib.concatMap (i:
    let key = if i == 10 then "0" else toString i; n = toString i;
    in [
      "$mainMod, ${key}, workspace, ${n}"
      "$mainMod SHIFT, ${key}, movetoworkspace, ${n}"
    ]) (lib.range 1 10);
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

      settings = {
        monitor = ",preferred,auto,${cfg.scale},bitdepth,10";

        "$terminal" = terminal;
        "$browser" = "firefox";
        "$fileManager" = "nautilus";
        "$menu" = "${lib.getExe pkgs.wofi} --show drun";
        "$lock" = "pidof hyprlock || hyprlock";
        "$mainMod" = "SUPER";

        exec-once = [
          "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP"
          "hyprctl dispatch workspace 1"
          "[workspace 1] $terminal &"
          "${hyprpaper} &"
          "${lib.getExe pkgs.waybar} &"
          "[workspace 3 silent] protonvpn-app"
          "[workspace 2 silent] $browser"
        ];

        env = [
          "XCURSOR_SIZE,18"
          "HYPRCURSOR_SIZE,18"
        ] ++ optional cfg.nonNixos "PATH,${nonNixosPath}";

        general = {
          gaps_in = 5;
          gaps_out = 0;
          border_size = 2;
          # Ubuntu theme (alt: rgba(bc00b9ee) rgba(fc58e6ee) 45deg)
          "col.active_border" = "rgba(e95420ee) rgba(77216fee) 70deg";
          "col.inactive_border" = "rgba(595959aa)";
          resize_on_border = false;
          allow_tearing = false;
          layout = "dwindle";
        };

        decoration = {
          rounding = 10;
          active_opacity = 1.0;
          inactive_opacity = 1.0;
          shadow = {
            enabled = true;
            range = 4;
            render_power = 3;
            color = "rgba(1a1a1aee)";
          };
          blur = {
            enabled = true;
            size = 3;
            passes = 1;
            vibrancy = 0.1696;
          };
        };

        animations = {
          enabled = "yes, please :)";
          bezier = [
            "easeOutQuint,0.23,1,0.32,1"
            "easeInOutCubic,0.65,0.05,0.36,1"
            "linear,0,0,1,1"
            "almostLinear,0.5,0.5,0.75,1.0"
            "quick,0.15,0,0.1,1"
          ];
          animation = [
            "global, 1, 10, default"
            "border, 1, 5.39, easeOutQuint"
            "windows, 1, 4.79, easeOutQuint"
            "windowsIn, 1, 4.1, easeOutQuint, popin 87%"
            "windowsOut, 1, 1.49, linear, popin 87%"
            "fadeIn, 1, 1.73, almostLinear"
            "fadeOut, 1, 1.46, almostLinear"
            "fade, 1, 3.03, quick"
            "layers, 1, 3.81, easeOutQuint"
            "layersIn, 1, 4, easeOutQuint, fade"
            "layersOut, 1, 1.5, linear, fade"
            "fadeLayersIn, 1, 1.79, almostLinear"
            "fadeLayersOut, 1, 1.39, almostLinear"
            "workspaces, 1, 1.94, almostLinear, fade"
            "workspacesIn, 1, 1.21, almostLinear, fade"
            "workspacesOut, 1, 1.94, almostLinear, fade"
          ];
        };

        dwindle.preserve_split = true;
        master.new_status = "master";

        misc = {
          force_default_wallpaper = -1;
          disable_hyprland_logo = true;
        };

        input = {
          kb_layout = "us";
          kb_variant = "intl";
          kb_model = "";
          kb_options = "";
          kb_rules = "";
          follow_mouse = 1;
          sensitivity = 0;
          touchpad.natural_scroll = false;
        };

        gesture = "3, horizontal, workspace";

        device = {
          name = "epic-mouse-v1";
          sensitivity = -0.5;
        };

        bind = [
          "$mainMod, RETURN, exec, $terminal"
          "$mainMod, Q, killactive,"
          "$mainMod, DELETE, exit,"
          "$mainMod, E, exec, $fileManager"
          "$mainMod, B, exec, $browser"
          "$mainMod, L, exec, $lock"
          "$mainMod, O, exec, obsidian"
          "$mainMod, V, togglefloating,"
          "$mainMod, SPACE, exec, $menu"
          "$mainMod, P, pseudo,"
          "$mainMod, T, layoutmsg, togglesplit,"
          "$mainMod, PRINT, exec, ${lib.getExe pkgs.grimblast} save area"
          "$mainMod, A, exec, ${lib.getExe pkgs.fish} ${home}/.scripts/acronyms.fish"

          "$mainMod, h, movefocus, l"
          "$mainMod, l, movefocus, r"
          "$mainMod, k, movefocus, u"
          "$mainMod, j, movefocus, d"

          "$mainMod CTRL, left, movecurrentworkspacetomonitor, -1"
          "$mainMod CTRL, right, movecurrentworkspacetomonitor, +1"

          "$mainMod, S, togglespecialworkspace, magic"
          "$mainMod SHIFT, S, movetoworkspace, special:magic"

          "$mainMod, mouse_down, workspace, e+1"
          "$mainMod, mouse_up, workspace, e-1"
        ] ++ workspaceBinds;

        bindm = [
          "$mainMod, mouse:272, movewindow"
          "$mainMod, mouse:273, resizewindow"
        ];

        bindel = [
          ",XF86AudioRaiseVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"
          ",XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
          ",XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
          ",XF86AudioMicMute, exec, wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
          ",XF86MonBrightnessUp, exec, brightnessctl s 10%+"
          ",XF86MonBrightnessDown, exec, brightnessctl s 10%-"
        ];

        bindl = [
          ", XF86AudioNext, exec, playerctl next"
          ", XF86AudioPause, exec, playerctl play-pause"
          ", XF86AudioPlay, exec, playerctl play-pause"
          ", XF86AudioPrev, exec, playerctl previous"
          # Lid switch handling (disabled, as before):
          # ", switch:on:Lid Switch, exec, ~/.scripts/lid-switch.sh close"
          # ", switch:off:Lid Switch, exec, ~/.scripts/lid-switch.sh open"
        ];
      };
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
