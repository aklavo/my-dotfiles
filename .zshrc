# Powerlevel10k instant prompt should stay near the top of this file.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export PATH="$HOME/.local/bin:/usr/local/go/bin:$PATH"
export ZSH="${ZSH:-$HOME/.oh-my-zsh}"
ZSH_THEME="powerlevel10k/powerlevel10k"

# Use the 1Password agent when it is enabled, while leaving any existing agent
# setting alone on machines that have not enabled the 1Password SSH agent.
if [[ -S "$HOME/.1password/agent.sock" ]]; then
  export SSH_AUTH_SOCK="$HOME/.1password/agent.sock"
fi

plugins=(
  git
  zsh-autosuggestions
  zsh-syntax-highlighting
)

if [[ -r "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
fi

if [[ "$(uname -s)" == "Darwin" ]]; then
  alias ls='ls -alhG'
else
  alias ls='ls -alh --color=auto'
fi

alias python='python3'
alias pip='pip3'
alias cl='clear'

[[ ! -f "$HOME/.p10k.zsh" ]] || source "$HOME/.p10k.zsh"
