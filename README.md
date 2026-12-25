# My Dotfiles

[Home Manager](https://github.com/nix-community/home-manager) installs these
dotfiles and my everyday programs. `flake.nix` defines one config per machine:

- `work-mac` (macOS) and `debian` (my Debian desktop) run Home Manager on its
  own.
- NixOS machines import `homeManagerModules.default` from their system
  config.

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
Manager, Claude Code and the Vim plugins from nixpkgs forward.

`agents/AGENTS.md` holds the instructions every coding agent gets; `claude/`
holds Claude Code's hooks and status line, and the skills.
