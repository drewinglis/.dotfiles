# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# don't put duplicate lines or lines starting with space in the history.
# See bash(1) for more options
HISTCONTROL=ignoreboth

# append to the history file, don't overwrite it
shopt -s histappend

# for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
HISTSIZE=1000
HISTFILESIZE=2000

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# make less more friendly for non-text input files, see lesspipe(1)
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

[[ -r '/usr/local/etc/profile.d/bash_completion.sh' ]] && . '/usr/local/etc/profile.d/bash_completion.sh'
[[ -r '/opt/homebrew/etc/profile.d/bash_completion.sh' ]] && . '/opt/homebrew/etc/profile.d/bash_completion.sh'
[[ -r "${HOME}/.nix-profile/etc/profile.d/bash_completion.sh" ]] && . "${HOME}/.nix-profile/etc/profile.d/bash_completion.sh"

if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /usr/local/etc/bash_completion ]; then
    . /usr/local/etc/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

function add_to_path_if_exists () {
  [[ -d $1 && ":${PATH}:" != *":${1}:"* ]] && PATH="${PATH}:${1}"
}
export -f add_to_path_if_exists

alias is_darwin='test $(uname -s) == "Darwin"'

# make sure we have the whence command
command -v whence >/dev/null 2>&1 || alias whence="command -v"

add_to_path_if_exists "${HOME}/bin"
add_to_path_if_exists "${GOPATH}/bin"
add_to_path_if_exists "${HOME}/local.conf.d/bin"

# Installed by uv; prepends ~/.local/bin, guarding against duplicates itself.
[[ -f "${HOME}/.local/bin/env" ]] && source "${HOME}/.local/bin/env"

[[ -f '/opt/homebrew/bin/brew' ]] && eval "$(/opt/homebrew/bin/brew shellenv)"

# In nested login shells (e.g. tmux panes) macOS's path_helper moves the system
# directories ahead of Nix's, so put Nix's back in front.
for dir in /nix/var/nix/profiles/default/bin "${HOME}/.nix-profile/bin"; do
  [[ -d "${dir}" ]] && PATH="${dir}:${PATH//:${dir}/}"
done
unset dir

command -v dircolors >/dev/null 2>&1 && eval "$( dircolors -b ~/.dircolors )"

# I never want ctrl-s to "hang" my terminal
stty -ixon

source ~/.exportrc
source ~/.aliasrc

if [[ "${TERM_PROGRAM}" == 'vscode' ]]; then
  export PAGER=cat
  export GIT_PAGER=cat
fi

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
