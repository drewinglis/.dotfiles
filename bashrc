# If not running interactively, don't do anything
[[ $- == *i* ]] || return

for f in "/etc/profiles/per-user/${USER}/etc/profile.d/hm-session-vars.sh" \
         "${HOME}/.nix-profile/etc/profile.d/hm-session-vars.sh"; do
  if [[ -r "${f}" ]]; then
    source "${f}"
    break
  fi
done
unset f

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
[[ -x /usr/bin/lesspipe ]] && eval "$(SHELL=/bin/sh lesspipe)"

for f in /usr/share/bash-completion/bash_completion \
         /opt/homebrew/etc/profile.d/bash_completion.sh \
         /usr/local/etc/profile.d/bash_completion.sh \
         "${HOME}/.nix-profile/etc/profile.d/bash_completion.sh"; do
  if [[ -r "${f}" ]]; then
    source "${f}"
    break
  fi
done
unset f

add_to_path_if_exists() {
  [[ -d $1 && ":${PATH}:" != *":${1}:"* ]] && PATH="${PATH}:${1}"
}

is_darwin() {
  [[ "${OSTYPE}" == darwin* ]]
}

add_to_path_if_exists "${HOME}/bin"
add_to_path_if_exists "${GOPATH:-${HOME}/go}/bin"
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
[[ -t 0 ]] && stty -ixon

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
display_git_branch() {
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

PS1="${GREEN_ESCAPE}\w${ESCAPE_END}\$(display_git_branch)\n${BLUE_ESCAPE}${SSH_CONNECTION:+\h: }\A \$${ESCAPE_END} "

if is_darwin; then
  switch-java() {
    export JAVA_HOME=$(/usr/libexec/java_home -v "$1")

    [[ -n $2 ]] || java -version
  }
fi

[[ -t 0 ]] && export GPG_TTY=$(tty)
# Over SSH, prompt for passphrases here instead of on the remote desktop.
# Read by ~/bin/pinentry-auto.
[[ -n "$SSH_CONNECTION" ]] && export PINENTRY_USER_DATA=tty

# Shells outside the desktop session (TTY logins, an old tmux server) miss the
# session's SSH_AUTH_SOCK, so point them at systemd's ssh-agent.socket.
if [[ -z "$SSH_AUTH_SOCK" && -S "$XDG_RUNTIME_DIR/openssh_agent" ]]; then
  export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/openssh_agent"
fi

[[ -f ~/local.conf.d/bashrc ]] && source ~/local.conf.d/bashrc

if command -v direnv >/dev/null; then
  eval "$(direnv hook bash)"
fi
