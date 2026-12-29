{
  lib,
  config,
  pkgs,
  freesmlauncher,
  userName,
  ...
}:

let
  cfg = config.modules.user.apps.freesmlauncher;
  freesm = freesmlauncher.packages.${pkgs.stdenv.hostPlatform.system}.freesmlauncher;
in
{
  options = {
    modules.user.apps.freesmlauncher = {
      enable = lib.mkEnableOption "elyprismlauncher alternative";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      freesm

      (pkgs.makeDesktopItem {
        name = "GT New Horizons";
        desktopName = "GT New Horizons";
        type = "Application";
        exec = "${freesm}/bin/freesmlauncher --launch \"GT New Horizons 2.9.3\"";
        icon = "/home/${userName}/.local/share/FreesmLauncher/instances/GT New Horizons 2.9.3/gtnh_icon.png";
        comment = "Play this game on freesmlauncher";
        categories = [
          "Game"
          "ActionGame"
          "AdventureGame"
          "Simulation"
        ];
      })
    ];
  };
}
