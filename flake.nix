{
  # Future plans include migrating this from a configuration.nix based set up to a more flake based approach.
description = "A NixOs flake that runs a simple minecraft server with distant horizons.";

  inputs = {
    # NixOS official package source, using the nixos-25.05 branch here
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";
    # nix-minecraft input for running fabric server
    # TODO: link to github here so readers can audit.
    nix-minecraft.url = "github:Infinidoge/nix-minecraft";
  };

  outputs = { self, nixpkgs, ... }@inputs: {
    nixosConfigurations.redacted-hostname = nixpkgs.lib.nixosSystem {
      specialArgs = {inherit inputs;};
      modules = [
        # Import the previous configuration.nix we used,
        # so the old configuration file still takes effect
        ./configuration.nix
      ];
    };
  };
}
