{
  config,
  modulesPath,
  pkgs,
  lib,
  inputs,
  ...
}:
{
  imports = [
    (modulesPath + "/virtualisation/proxmox-lxc.nix")
    ./hardware-configuration.nix
    inputs.nix-minecraft.nixosModules.minecraft-servers
  ];

  nixpkgs.overlays = [ inputs.nix-minecraft.overlay ];

  # Define user for running minecraft server
  users.users.redactedServerUser = {
    isNormalUser = true;
    home = "/redacted/server-user/path";
    description = "Barebones user for running the server";
    openssh.authorizedKeys.keys = [
      "redacted"
    ];
  };

  users.users.redactedAdminUser = {
    isNormalUser = true;
    home = "/redacted/admin-user/path";
    description = "User for administering this server container";
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
    openssh.authorizedKeys.keys = [
      "redacted"
    ];
  };

  # Set allowUnfree to true to allow download of vanilla server from nix-minecraft flake
  # I should see if I can remove this at some point.
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    # Flakes clone dependencies via git, so it must be installed first.
    git
    # Install some basic editors
    vim
    helix
    # Install wget
    wget

    # tmux for connecting to server console
    tmux
  ];
  # Set the default editor to helix :)
  environment.variables.EDITOR = "helix";

  # BEGIN DEFAULT LXC CONFIG

  nix.settings = {
    sandbox = false;
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  proxmoxLXC = {
    manageNetwork = false;
    privileged = false;
  };

  # Define minecraft server service.
  services.minecraft-servers = {
    enable = true;
    eula = true;

    servers = {
      roc-nixcraft = {
        # Enable server and expose it to internet
        enable = true;
        openFirewall = true;

        # Set server user and data dir. For now this is disabled, I'll get it working later.
        # dataDir = "/redacted/server-user/path";
        # user = "redactedServerUser";

        # Define JVM opts to give the server a specific amount of ram.
        # Currently, the server has access to 16 gb of memory on the host.
        # I'm going to give the server 10 GB to leave some headroom for administration tasks.
        # You never know when a log file will be very long, and your editor might need some memory to open it :)
        # Apparently it can also be bad to give a server too much memory, as this can cause the garbage collector to promote
        # longer living objects to the Old Generation more rapidly, leading to longer hitches on garbage collections.
        jvmOpts = "-Xmx10G -Xms10G";
        # Define fabric server package, so we can use distant horizons.
        package = pkgs.fabricServers.fabric-26_2.override (old: {
          loaderVersion = "0.19.3";
          jre_headless =
            lib.warnIf (lib.versions.major old.jre_headless.version == "25")
              "Upstream nix-minecraft is now using jdk25 for Fabric servers. This override is now redundant"
              pkgs.openjdk25;
        });

        #Install DistantHorizons on the server.
        symlinks = {
          "mods" = pkgs.linkFarmFromDrvs "mods" (
            builtins.attrValues {
              DistantHorizons = pkgs.fetchurl {
                url = "https://cdn.modrinth.com/data/uCdwusMi/versions/IguX0jEa/DistantHorizons-3.1.2-b-26.2-fabric-neoforge.jar";
                sha512 = "3bd9c7093f2589fdbbc521d67e98f160ccd6d5fc538a2d83146039f944c8ee648f1057d1c3c3cb44be1d759e5eab7b062dfc934443b34489f9695dff83c08511";
              };
              SparkProfiler = pkgs.fetchurl {
                url = "https://cdn.modrinth.com/data/l6YH9Als/versions/iYFOl6lQ/spark-1.10.173-fabric.jar";
                sha512 = "1dcbf2b76ceacf07523afaeaf63d3625b0318077cc6ce588bb701aea4a494bc2a5179fd2ca5aeda9513c6a2248c2ec590387e8aec6ac9fd8e3d01760bbc3dbfb";
              };
            }
          );
        };

        # Set server properties
        serverProperties = {
          gamemode = "survival";
          difficulty = "hard";
          enable-rcon = false;
          # server-port = 1989; # Tried to set port here, it didn't work. I'm returning it to default for now and, will open issue to remember.
          white-list = true;
          max-players = 16;
          level-name = "fishingVillage";
          view-distance = 16;
          motd = "Powered by NixOS!";
        };

        # Whitelist of allowed players
        whitelist = {
          user = "example-user-uuid";
        };

        # List of server admins
        operators = {
          user = {
            uuid = "example-user-uuid";
            level = 4;
            bypassesPlayerLimit = true;
          };
        };
      };
    };
  };

  security.pam.services.sshd.allowNullPassword = true;
  # Allow the admin to use sudo with no password
  security.sudo.wheelNeedsPassword = false;

  services.fstrim.enable = false; # Let Proxmox host handle fstrim
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = true;
      PermitEmptyPasswords = "yes";
      AllowUsers = [
        "redactedserveruser"
        "redactedadminuser"
      ];
    };
  };

  # Cache DNS lookups to improve performance
  services.resolved = {
    enable = true;
    settings.Resolve = {
      Cache = true;
      CacheFromLocalhost = true;
    };
  };

  system.stateVersion = "25.05";
}
