# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# Include common shell stuff
source ~/.commonshellrc

GREEN_ESCAPE='\001\e[0;32m\002'
YELLOW_ESCAPE='\001\e[0;33m\002'
BLUE_ESCAPE='\001\e[0;34m\002'
ESCAPE_END='\001\e[m\002'

# One `git status` yields both the branch and whether the tree is dirty.
function display_git_branch() {
  local status
  status=$(git status --porcelain -b 2>/dev/null) || return

  local branch=${status%%$'\n'*}
  branch=${branch#'## '}
  branch=${branch#'No commits yet on '}
  branch=${branch%' (no branch)'}
  branch=${branch%%...*}

  local color=${GREEN_ESCAPE}
  [[ ${status} == *$'\n'* ]] && color=${YELLOW_ESCAPE}

  printf ' [%b%s%b]' "${color}" "${branch}" "${ESCAPE_END}"
}

function maybe_display_hostname() {
  if [[ -n "$SSH_CONNECTION" ]]; then
    printf "\\h: "
  fi
}

export PS1="${GREEN_ESCAPE}\w${ESCAPE_END}\$(display_git_branch)\n${BLUE_ESCAPE}$(maybe_display_hostname)\A \$${ESCAPE_END} "

if is_darwin; then
  switch-java () {
    export JAVA_HOME=$(/usr/libexec/java_home -v $1)

    [[ -n $2 ]] || java -version
  }
fi

export GPG_TTY=$(tty)
# Over SSH, prompt for passphrases here instead of on the remote desktop.
# Read by ~/bin/pinentry-auto.
[[ -n "$SSH_CONNECTION" ]] && export PINENTRY_USER_DATA=tty

# Shells outside the desktop session (TTY logins, an old tmux server) miss the
# session's SSH_AUTH_SOCK, so point them at systemd's ssh-agent.socket.
if [[ -z "$SSH_AUTH_SOCK" && -S "$XDG_RUNTIME_DIR/openssh_agent" ]]; then
  export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/openssh_agent"
fi

[[ -f ~/local.conf.d/bashrc ]] && source ~/local.conf.d/bashrc

[[ -r /usr/share/bash-completion/bash_completion ]] && source /usr/share/bash-completion/bash_completion
eval "$(direnv hook bash)"
