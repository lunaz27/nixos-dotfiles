{
  lib,
  config,
  pkgs,
  userName,
  hosts,
  ...
}:

let
  monifactoryWrappedBin = pkgs.writeShellScriptBin "minecraft-server" /* bash */ ''
    export PATH="${pkgs.jdk17_headless}/bin:$PATH"
    echo "-Xms4096M -Xmx8192M -XX:+UseG1GC" > user_jvm_args.txt
    if [ -f "./run.sh" ]; then
      exec ${pkgs.bash}/bin/bash ./run.sh nogui
    else
      echo "ERROR: run.sh not found!"
      exit 1
    fi
  '';
  gtnhWrappedBin = pkgs.writeShellScriptBin "minecraft-server" /* bash */ ''
    export PATH="${pkgs.jdk21_headless}/bin:$PATH"
    if [ -f "./startserver-java9.sh" ]; then
      exec ${pkgs.bash}/bin/bash ./startserver-java9.sh
    else
      echo "ERROR: startserver-java9.sh not found!"
      exit 1
    fi
  '';

  serverConfigs = {
    Monifactory = {
      package = monifactoryWrappedBin;
      jvmOpts = "";
      dataDir = "/var/lib/minecraft/Monifactory";

      serverProperties = {
        server-port = 45000;
        difficulty = 0; # Force peaceful
        max-players = 2;
        motd = "NixOS Monifactory Hard mode (1.20.1) server!";
        allow-cheats = true;
        online-mode = false;
        allow-flight = true;
        max-tick-time = -1;
      };
    };

    GTNH = {
      package = gtnhWrappedBin;
      jvmOpts = ""; # Edit directly in sever dir
      dataDir = "/var/lib/minecraft/GTNH";

      serverProperties = {
        server-port = 50000;
        difficulty = 3; # Force hard
        max-players = 2;
        motd = "NixOS GNTH (1.7.10) server!";
        allow-cheats = true;
        online-mode = false;
        allow-flight = true;
        max-tick-time = -1;
        level-type = "RWG2";
      };
    };
  };

  activeConfig = serverConfigs.${cfg.instanceName};
  srcDir = config.services.minecraft-server.dataDir;
  destDir = "${userName}@${hosts.desktop.ip}:~${userName}/Public/${lib.toLower cfg.instanceName}";

  cfg = config.modules.core.services.minecraft-server;
in
{
  options = {
    modules.core.services.minecraft-server = {
      enable = lib.mkEnableOption "nixos native hosting server for minecraft";

      instanceName = lib.mkOption {
        default = "Monifactory";
        description = "which server instance to deploy";
        type = lib.types.enum [
          "Monifactory"
          "GTNH"
        ];
      };
    };
  };

  config = lib.mkIf cfg.enable {
    modules.core.system._unfree-pkgs.list = [
      "minecraft-server"
    ];

    services.minecraft-server = {
      enable = true;

      declarative = true;
      eula = true;
      openFirewall = true;

      inherit (activeConfig)
        package
        jvmOpts
        dataDir
        serverProperties
        ;
    };

    programs.bash = {
      loginShellInit = /* bash */ ''
        if [[ "$(tty)" = "/dev/tty1" ]]; then
          ${pkgs.systemd}/bin/journalctl -fu minecraft-server.service
        fi
      '';
    };

    sops.secrets."minecraft-backup-laptop" = {
      owner = "root";
      group = "root";
      mode = "0400";
      sopsFile = ../../../secrets/system-level/ssh-keys.yaml;
    };

    systemd = {
      services."minecraft-server" = {
        serviceConfig = {
          SystemCallFilter = [
            "@system-service"
            "perf_event_open"
          ];
          SystemCallErrorNumber = "EPERM";
          RestrictAddressFamilies = [
            "AF_UNIX"
            "AF_INET"
            "AF_INET6"
          ];
          ExecStopPost = lib.mkForce "+${pkgs.systemd}/bin/systemctl --no-block start minecraft-backup.service";
        };
      };

      services."minecraft-backup" = {
        description = "Backup Minecraft Server Data";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        path = with pkgs; [
          openssh
          rsync
        ];
        serviceConfig = {
          Type = "oneshot";
          User = "root";
        };
        script = /* bash */ ''
          set -euo pipefail

          ssh_cmd="ssh -i ${
            config.sops.secrets."minecraft-backup-laptop".path
          } -o BatchMode=yes -o StrictHostKeyChecking=accept-new"

          for dir in world backups; do
            if [ -d "${srcDir}/$dir" ] ; then
              rsync -az --delete --partial --mkpath -e "$ssh_cmd" "${srcDir}/$dir/" "${destDir}/$dir/"
            fi
          done
        '';
      };
    };
  };
}
