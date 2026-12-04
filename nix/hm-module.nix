self:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.mochi-shell;
in
{
  options.programs.mochi-shell = {
    enable = lib.mkEnableOption "mochi-shell, a bouncy Material 3 shell for Hyprland";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default.override { inherit (cfg) ocrLanguages; };
      description = "The mochi-shell package to use.";
    };

    ocrLanguages = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "eng" ];
      example = [ "eng" "heb" ];
      description = ''
        Languages the screen tools can read text in (tesseract codes: eng, heb, ara, rus, deu,
        fra, spa, chi_sim, jpn, ...). Each adds a few MB; mochi reads with all of them at once.
      '';
    };

    systemd.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Run mochi-shell as a systemd user service bound to graphical-session.target.
        Leave this off if you start it from your Hyprland config instead.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ] ++ cfg.package.passthru.fonts;
    fonts.fontconfig.enable = lib.mkDefault true;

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
