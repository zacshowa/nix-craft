{config, modulesPath, pkgs, lib, inputs, ... }:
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
    description = "Barebones user for running the server process"; # TODO: This is currently unused, but I want to fix this in the future.  
    openssh.authorizedKeys.keys = ["redacted" ];
  };

  users.users.redactedAdminUser = {
    isNormalUser = true;
    home = "/redacted/admin-user/path";
    description = "User for administering this server container";
    extraGroups = [ "wheel" "networkmanager" ];
    openssh.authorizedKeys.keys = ["redacted" ];
  };
  
  # Set allowUnfree to true to allow download of vanilla server from nix-minecraft flake
  # See if we can remove this at some point?
  nixpkgs.config.allowUnfree = true;
  
  environment.systemPackages = with pkgs; [
    # Flakes clone dependencies via git, so it must be installed first.
    git
    # Install some basic editors
    vim
    helix
    # Install wget
    wget

    # tmux for connectiong to server console
    tmux
  ];
  # Set the default editor to helix :)
  environment.variables.EDITOR = "helix";

  # BEGIN DEFAULT LXC CONFIG
  # TODO: determine if ssh is needed here later, I want this to be secure and publsihable on github.
  nix.settings = {
    sandbox = false;
    experimental-features = [ "nix-command" "flakes" ];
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

        # Define fabric server package, so we can use distant horizons.
        # Note to future readers: Because we don't select a version here currently, rebuilds of this flake could update the servers version
        # TODO to self: Pin the server version to the distant horizons url, or find a way to load the mod version that would be compatible with the server.
        package = pkgs.fabricServers.fabric;

        #Install DistantHorizons on the server.         
        symlinks = {
          "mods" = pkgs.linkFarmFromDrvs "mods" (builtins.attrValues{
            DistantHorizons = pkgs.fetchurl { url = "https://cdn.modrinth.com/data/uCdwusMi/versions/GT3Bm3GN/DistantHorizons-2.4.5-b-1.21.11-fabric-neoforge.jar"; sha512 = "3hnbwfpqawp6z5brlwxvwfv3iinrs0rsmqs0mdr63ffp23w8lxg22z7inpm764pr6rna6zgpfr5x8gi4vkwns2176vm9xgnq7x77xm9"; };
          });
        };
        
        # Set server properties
        serverProperties ={
          gamemode = "survival";
          difficulty = "hard";
          enable-rcon = false;
          # server-port = 1989; # Tried to set port here, it didn't work, returning to default.
          white-list = true;
          max-players = 16;
          level-name = "fishingVillage";
          view-distance = 16;
          motd = "Powered by NixOS!";
        };
        whitelist = {
          redacted = "redacted"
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
        AllowUsers = [ "redactedServerUser" "redactedAdminUser" ];
    };
  };
  # Cache DNS lookups to improve performance
  services.resolved = {
    extraConfig = ''
      Cache=true
      CacheFromLocalhost=true
    '';
  };
  system.stateVersion = "25.05";
}
