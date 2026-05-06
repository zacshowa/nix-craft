# nix-craft
A NixOS configuration that I use for running and maintaining a minimal minecraft server.

## Production readiness
Please note, this is a heavily work in progress repo/project that I work on when I have a rare moment of free time.

This repo is currently meant to function as an initial commit from what I have running on my server so I can start version tracking from something working.

## Future plans
Over time I will add more things to this repo like I would for any other production repo.
I already have a few things in mind.

- A pre-commit hook to censor any sensitive data in the nix flake, and any other associated files that get added here over time.
- Refactor the configuration to use a flake structure, rather than simply wrapping 'configuration.nix' in a flake.
- A proper change log that tracks future work in the repo
- A proper README.md that would guide users on the deployment of a minecraft server with this flake.
