self:
{
  config,
  lib,
  pkgs,
  ...
}:

# mochi's login screen: greetd runs a small Hyprland that shows shell/greeter.qml, which looks
# like mochi's lock screen in the colors, wallpaper and picture of whoever's picked. Each user's
# mochi leaves those in /var/lib/mochi-greeter/users/<name> (session.greeterSync), since the
# greeter runs as its own user and can't read anyone's home.
let
  cfg = config.programs.mochi-shell.greeter;
  dir = "/var/lib/mochi-greeter";
  sessions = "${config.services.displayManager.sessionData.desktops}/share/wayland-sessions";

  # runs inside the greeter's Hyprland: the login screen, then Hyprland quits so greetd can start
  # the session that was picked
  start = pkgs.writeShellScript "mochi-greeter-start" ''
    export XDG_CONFIG_HOME=${dir}/home/config XDG_CACHE_HOME=${dir}/home/cache XDG_STATE_HOME=${dir}/home/state
    export MOCHI_GREETER_DIR=${dir} MOCHI_GREETER_SESSIONS=${sessions}
    ${lib.getExe' cfg.package "mochi-greeter"}
    ${lib.getExe' cfg.hyprlandPackage "hyprctl"} dispatch 'hl.dsp.exit()'
  '';

  hyprlandConfig = pkgs.writeText "mochi-greeter-hyprland.lua" ''
    hl.config({
      misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        disable_watchdog_warning = true,
      },
    })
    hl.on("hyprland.start", function()
      hl.exec_cmd("${start}")
    end)
  '';
in
{
  options.programs.mochi-shell.greeter = {
    enable = lib.mkEnableOption "mochi's login screen (a greetd greeter that looks like mochi's lock screen)";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      description = "The mochi-shell package the login screen comes from.";
    };

    hyprlandPackage = lib.mkOption {
      type = lib.types.package;
      default = if config.programs.hyprland.enable then config.programs.hyprland.package else pkgs.hyprland;
      defaultText = lib.literalExpression "config.programs.hyprland.package (or pkgs.hyprland)";
      description = "The Hyprland that runs the login screen.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.greetd = {
      enable = true;
      # a cursor theme of its own: on a system without one, Hyprland draws its logo as the pointer
      settings.default_session.command = lib.concatStringsSep " " [
        "${pkgs.coreutils}/bin/env"
        "XCURSOR_PATH=${pkgs.adwaita-icon-theme}/share/icons"
        "XCURSOR_THEME=Adwaita"
        "XCURSOR_SIZE=24"
        "${lib.getExe' cfg.hyprlandPackage "Hyprland"} --config ${hyprlandConfig}"
      ];
    };

    systemd.tmpfiles.rules = [
      "d ${dir} 0755 greeter greeter - -"
      "d ${dir}/home 0700 greeter greeter - -"
      # everyone's mochi writes its own users/<name> in here (sticky, like /tmp)
      "d ${dir}/users 1777 root root - -"
    ];

    fonts.packages = cfg.package.fonts;
  };
}
