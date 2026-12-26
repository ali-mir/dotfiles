export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="agnoster-custom"
plugins=(git)

source $ZSH/oh-my-zsh.sh

export EDITOR=vim
export VISUAL=vim

export VIRTUAL_ENV_DISABLE_PROMPT=1

export PATH="/opt/homebrew/opt/openjdk/bin:$PATH"
export PATH="/opt/homebrew/opt/python/bin:$PATH"
export PATH="/opt/homebrew/opt/openjdk/bin:$PATH"
export PATH="$HOME/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/Library/Python/3.9/bin:$PATH"

# new shells start in ~/dev; rex restores and ws-new sessions keep their own directory
if [[ "$PWD" == "$HOME" ]]; then
    cd ~/dev
fi
