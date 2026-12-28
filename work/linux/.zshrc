# Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="agnoster-custom"

plugins=(git virtualenv)

source $ZSH/oh-my-zsh.sh

export EDITOR=vim
export VISUAL=vim

alias activate="source venv/bin/activate"

alias mongobin="cd ~/mongo/bazel-bin/install-devcore/bin/"
alias make_compile_commands="bazel build compiledb"
alias tlc='java -cp $HOME/bin/tla2tools.jar tlc2.TLC'

function build-ninja() {
    /home/ubuntu/mongo/venv/bin/python3 buildscripts/scons.py scons --build-profile=fast ICECC=icecc CCACHE=ccache --ninja
}

function build-ninja-disagg() {
    ./buildscripts/scons.py --build-profile=fast ICECC=icecc CCACHE=ccache --ninja ENABLE_GRPC_BUILD=1
}

function build-ninja-disagg-debug() {
    ./buildscripts/scons.py --build-profile=san ICECC=icecc CCACHE=ccache --ninja ENABLE_GRPC_BUILD=1
}

# zsh keeps path in sync with PATH. Keep the first occurrence of each directory.
typeset -U path PATH
path=(
    "$HOME/bin"
    "${path[@]}"
    "$HOME/cli_bin"
    "$HOME/mongo/bazel-bin/install-devcore/bin"
    "$HOME/mongo/bazel-bin/install-dist-test/bin"
    "$HOME/.ds_toolchain"/{yq,jq,buf,minikube,grpcurl,protoc,just}/bin
)
export CARGO_HOME="$HOME/.ds_toolchain/.cargo"
export RUSTUP_HOME="$HOME/.ds_toolchain/.rustup"

# Jira/Confluence MCP
[[ -f ~/dev/dotfiles/work/secrets.sh ]] && source ~/dev/dotfiles/work/secrets.sh
export JIRA_URL="https://jira.mongodb.org/"
export CONFLUENCE_URL="https://wiki.corp.mongodb.com/"

# Rex restores working directories, but not activated virtual environments.
if [[ -n "$REX_BLOCK" ]]; then
    if worktree_root=$(git rev-parse --show-toplevel 2>/dev/null); then
        [[ -f "$worktree_root/venv/bin/activate" ]] && source "$worktree_root/venv/bin/activate"
    fi
    unset worktree_root
fi

# Keep user tools ahead of the worktree venv.
path=("$HOME/.hunk/bin" "$HOME/.opencode/bin" "$HOME/.local/bin" "${path[@]}")
