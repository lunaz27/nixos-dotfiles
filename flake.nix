{
  description = "Fully modularized NixOS configuration";

  inputs = {
    # ── Nixpkgs ───────────────────────────────────────────────────────────────────
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Latest stable branch (update every 6 months)
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ── Utils ─────────────────────────────────────────────────────────────────────
    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ── Essentials ────────────────────────────────────────────────────────────────
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    freesmlauncher = {
      url = "github:FreesmTeam/FreesmLauncher";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    noctalia = {
      url = "github:noctalia-dev/noctalia-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-stable,
      freesmlauncher,
      ...
    }@inputs:

    let
      # Flake host infos declaration
      hosts = {
        desktop = {
          arch = "x86_64-linux";
          maxJobs = 32;
          speedFactor = 300;
          # ip = "192.168.1.50";
          ip = "100.114.211.115"; # Tailscale
          isBuilder = true;
          stateVersion = "26.05";
        };

        homeserver = {
          arch = "x86_64-linux";
          maxJobs = 4;
          speedFactor = 100;
          ip = "100.77.178.32";
          # ip = "100.77.178.32"; # Tailscale
          isBuilder = false;
          stateVersion = "26.05";
        };

        laptop = {
          arch = "x86_64-linux";
          maxJobs = 12;
          speedFactor = 200;
          # ip = "192.168.1.27";
          ip = "100.103.120.77"; # Tailscale
          isBuilder = true;
          stateVersion = "25.11";
        };
      };
      hostList = builtins.attrNames hosts;

      # Global variables
      userName = "lunaz";
      userEmail = "nguyenducthientan09@gmail.com";

      # Helper functions
      helperLib = import ./utils/helpers/functions.nix { inherit (nixpkgs) lib; };
    in
    {
      nixosConfigurations = nixpkgs.lib.mapAttrs (
        host: hostConfig:
        nixpkgs.lib.nixosSystem {
          system = hostConfig.arch;
          specialArgs = {
            inherit
              inputs
              helperLib
              hosts
              hostList
              userName
              userEmail
              freesmlauncher
              ;

            inherit (hostConfig) stateVersion;

            pkgs-stable = import nixpkgs-stable {
              system = hostConfig.arch;
            };

            hostName = host;
          };

          modules = [
            ./hosts/${host}/configuration.nix
          ];
        }
      ) hosts;

      templates = import ./utils/templates { inherit (nixpkgs) lib; };
    };
}
