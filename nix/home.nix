{ config, pkgs, lib, agent-skills, ... }:

let
  # Homebrew installs GNU tools on macOS with a "g" prefix so they don't
  # shadow the BSD ones; do the same for packages nixpkgs ships unprefixed.
  gPrefixed = pkg: bin:
    pkgs.runCommand "g${bin}" { } ''
      mkdir -p $out/bin
      ln -s ${pkg}/bin/${bin} $out/bin/g${bin}
    '';
in {
  imports = [ ./vim.nix ];

  programs.home-manager.enable = true;

  home.file = {
    ".aliasrc".source = ../aliasrc;
    ".bash_profile".source = ../bash_profile;
    ".bashrc".source = ../bashrc;
    ".ctags".source = ../ctags;
    ".dircolors".source = ../dircolors;
    ".exportrc".source = ../exportrc;
    ".gitconfig".source = ../gitconfig;
    ".gitignore".source = ../gitignore;
    ".git_template".source = ../git_template;
    ".gnupg/gpg-agent.conf".source = ../gnupg/gpg-agent.conf;
    ".gnupg/gpg.conf".source = ../gnupg/gpg.conf;
    ".inputrc".source = ../inputrc;
    ".psqlrc".source = ../psqlrc;
    ".tmux.conf".source = ../tmux.conf;

    # A real ~/bin, so machine-local tools can sit next to these.
    "bin" = {
      source = ../bin;
      recursive = true;
    };

    ".claude/statusline".source = ../claude/statusline;

    # Pi reads its instructions and skills from these. The skills link goes
    # through ~/.claude so both agents see the config files kept beside them.
    ".config/pi/AGENTS.md".source = ../agents/AGENTS.md;
    ".agents/skills".source = config.lib.file.mkOutOfStoreSymlink
      "${config.programs.claude-code.configDir}/skills";
  };

  programs.claude-code = {
    enable = true;
    # The hooks, status line and skills refer to ~/.claude by name.
    configDir = "${config.home.homeDirectory}/.claude";
    # The import needs a full path: CLAUDE.md is a link into the store, and a
    # relative one would be looked up there.
    context = ''
      ${builtins.readFile ../agents/AGENTS.md}
      Also follow these local workflow rules, if they exist:
      @~/.claude/WORKFLOW.local.md
    '';
    skills = agent-skills.lib.skills.dstack // agent-skills.lib.skills.personal;
    hooksDir = ../claude/hooks;
  };

  # Linking files through the old ~/.claude symlink would write them into the
  # checkout it points to.
  home.activation.checkClaudeDir = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    if [[ -L "$HOME/.claude" ]]; then
      errorEcho "~/.claude is still a symlink. Run scripts/move-claude-state.sh from the dotfiles checkout first."
      exit 1
    fi
  '';

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  home.activation.gnupgHome = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
    run install -d -m 700 "$HOME/.gnupg"
  '';

  home.packages = with pkgs;
    [
      bashInteractive
      bash-completion
      gh
      gopls
      jq
      pass
      python3
      tmux
      universal-ctags
      vim
    ] ++ lib.optionals stdenv.hostPlatform.isDarwin [
      coreutils-prefixed
      (gPrefixed gnused "sed")
      (gPrefixed getopt "getopt")
    ];
}
