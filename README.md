# My Dotfiles

[Home Manager](https://github.com/nix-community/home-manager) installs these
dotfiles and my everyday programs. `flake.nix` defines one config per machine:

- `work-mac` (macOS) and `debian` (my Debian desktop) run Home Manager on its
  own.
- NixOS machines import `homeManagerModules.default` from their system
  config, plus `homeManagerModules.ghostty` if they have a display.

`nix/home.nix` holds what every machine gets, and `nix/hosts/` adds what only
one machine needs.

## Setting up a machine

Install Nix with flakes enabled, clone this repo to `~/.dotfiles`, then run
Home Manager from its flake the first time:

```sh
nix run home-manager/release-26.11 -- switch --flake ~/.dotfiles#<host>
```

Home Manager won't replace a file it didn't create, so move aside any existing
`~/.bashrc`, `~/.vimrc` and the like first.

## Making changes

Edit the files here, then apply them with:

```sh
home-manager switch --flake ~/.dotfiles#<host>
```

Edits take effect only after a switch. `nix flake update` moves nixpkgs, Home
Manager, Claude Code, the agent skills and the Vim plugins from nixpkgs
forward.

`agents/AGENTS.md` holds the instructions every coding agent gets; `claude/`
holds Claude Code's hooks and status line.

The skills come from [agent-skills](https://github.com/drewinglis/agent-skills).
After merging a change there, run `nix flake update agent-skills` here and
switch. To try one first, switch with a local checkout:

```sh
home-manager switch --flake ~/.dotfiles#<host> \
  --override-input agent-skills path:<checkout>
```
