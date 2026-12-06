self:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.mochi-shell;
  json = pkgs.formats.json { };
in
{
  options.programs.mochi-shell = {
    enable = lib.mkEnableOption "mochi-shell, a bouncy Material 3 shell for Hyprland, Niri and Sway";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default.override { inherit (cfg) ocrLanguages; };
      description = "The mochi-shell package to use.";
    };

    ocrLanguages = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "eng" ];
      example = [ "eng" "deu" ];
      description = ''
        Languages the screen tools can read text in (tesseract codes: eng, heb, ara, rus, deu,
        fra, spa, chi_sim, jpn, ...). Each adds a few MB; mochi reads with all of them at once.
      '';
    };

    settings = lib.mkOption {
      type = json.type;
      default = { };
      example = lib.literalExpression ''
        {
          theme.mode = "light";
          animation.bounce = 2;
          bar = {
            position = "left";
            workspaces.style = "dots";
            right = [ "tray" "status" "clock" "power" ];
          };
          dock.enabled = true;
        }
      '';
      description = ''
        mochi's settings, with the same keys as ~/.config/mochi-shell/config.json (every one is
        listed in the README). What you set here always wins: mochi applies it over config.json
        whenever it changes, and the Settings window locks those rows. Everything you leave out
        stays editable there and is saved in config.json. A key you remove goes back to its
        default. Maps like bar.widgets merge with what's set in the Settings window.
      '';
    };

    systemd.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Run mochi-shell as a systemd user service bound to graphical-session.target.
        Leave this off if you start it from your compositor's config instead.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ] ++ cfg.package.passthru.fonts;
    fonts.fontconfig.enable = lib.mkDefault true;

    # read by mochi (it never writes it), so a link into the store is fine
    xdg.configFile."mochi-shell/nix.json" = lib.mkIf (cfg.settings != { }) {
      source = json.generate "mochi-shell-settings.json" cfg.settings;
    };

    systemd.user.services.mochi-shell = lib.mkIf cfg.systemd.enable {
      Unit = {
        Description = "mochi-shell";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = lib.getExe cfg.package;
        Restart = "on-failure";
        RestartSec = 1;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
