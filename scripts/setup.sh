#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMMON_DIR="$DOTFILES_DIR/common"
OS="$(uname -s)"

usage() {
  echo "Usage: $0 [personal|work-macos|work-linux]"
  exit 1
}

PROFILE="${1:-}"
case "$PROFILE" in
  personal|work-macos)
    if [[ "$OS" != "Darwin" ]]; then
      echo "Error: '$PROFILE' can only be run on macOS (detected: $OS)"
      exit 1
    fi
    ;;
  work-linux)
    if [[ "$OS" != "Linux" ]]; then
      echo "Error: '$PROFILE' can only be run on Linux (detected: $OS)"
      exit 1
    fi
    ;;
  *)
    usage
    ;;
esac

case "$PROFILE" in
  personal)    PROFILE_DIR="$DOTFILES_DIR/personal" ;;
  work-macos)  PROFILE_DIR="$DOTFILES_DIR/work/macos" ;;
  work-linux)  PROFILE_DIR="$DOTFILES_DIR/work/linux" ;;
esac

backup_and_link() {
  local src="$1"
  local dest="$2"

  mkdir -p "$(dirname "$dest")"

  if [[ -e "$dest" && ! -L "$dest" ]]; then
    echo "  Backing up $dest → $dest.bak"
    mv "$dest" "$dest.bak"
  fi

  ln -sf "$src" "$dest"
  echo "  Linked $dest → $src"
}

# Link every ws-* script into ~/bin. Globbing means new scripts get picked up
# without editing this list; the profile glob comes second so a profile script
# wins over a common one of the same name.
link_ws_scripts() {
  mkdir -p "$HOME/bin"
  local src name
  for src in "$COMMON_DIR"/bin/ws* "$PROFILE_DIR"/bin/ws*; do
    [[ -f "$src" ]] || continue
    name="$(basename "$src")"
    backup_and_link "$src" "$HOME/bin/$name"
    chmod +x "$HOME/bin/$name"
  done
}

echo "Setting up $PROFILE dotfiles from $DOTFILES_DIR"
echo

# --- Common setup (all profiles) ---

# oh-my-zsh
if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
  echo "Installing oh-my-zsh..."
  RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
else
  echo "  oh-my-zsh already installed, skipping"
fi
echo

# powerline font for agnoster
if fc-list 2>/dev/null | grep -qi "for Powerline"; then
  echo "  Powerline fonts already installed, skipping"
else
  echo "Installing Powerline fonts..."
  git clone https://github.com/powerline/fonts.git --depth=1 /tmp/powerline-fonts
  /tmp/powerline-fonts/install.sh
  rm -rf /tmp/powerline-fonts
fi
echo

# common symlinks
backup_and_link "$COMMON_DIR/zsh-themes/agnoster-custom.zsh-theme" "$HOME/.oh-my-zsh/custom/themes/agnoster-custom.zsh-theme"
backup_and_link "$COMMON_DIR/.gitconfig"   "$HOME/.gitconfig"
backup_and_link "$COMMON_DIR/git/ignore"   "$HOME/.config/git/ignore"

# profile-specific .zshrc
backup_and_link "$PROFILE_DIR/.zshrc" "$HOME/.zshrc"

# Claude Code settings. Not symlinked: fireconnect rewrites this file in place
# and stores the Fireworks API key in it, so the live copy has to stay
# untracked. Seed it from the template on first run only.
if [[ -f "$PROFILE_DIR/claude/settings.template.json" ]]; then
  if [[ ! -f "$HOME/.claude/settings.json" ]]; then
    mkdir -p "$HOME/.claude"
    cp "$PROFILE_DIR/claude/settings.template.json" "$HOME/.claude/settings.json"
    echo "  Seeded ~/.claude/settings.json from template"
  else
    echo "  ~/.claude/settings.json already exists, leaving it alone"
  fi
else
  backup_and_link "$PROFILE_DIR/claude/settings.json" "$HOME/.claude/settings.json"
fi

# Claude Code global instructions (not every profile has one yet)
if [[ -f "$PROFILE_DIR/claude/CLAUDE.md" ]]; then
  backup_and_link "$PROFILE_DIR/claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
fi

# OpenCode global instructions (not every profile has one yet)
if [[ -f "$PROFILE_DIR/opencode/AGENTS.md" ]]; then
  backup_and_link "$PROFILE_DIR/opencode/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"
fi

# --- Personal profile: tmux + rex + btop + workstreams ---
if [[ "$PROFILE" == "personal" ]]; then
  # tmux
  backup_and_link "$PROFILE_DIR/.tmux.conf" "$HOME/.tmux.conf"

  # rex
  backup_and_link "$PROFILE_DIR/rex/init.lua" "$HOME/.config/rex/init.lua"

  # btop. Link the file, not the directory, so downloaded themes stay out of
  # the repo. btop rewrites this through the symlink when settings change.
  backup_and_link "$PROFILE_DIR/btop/btop.conf" "$HOME/.config/btop/btop.conf"

  # workstreams config (per-machine, seed from default if missing)
  if [[ ! -f "$HOME/.workstreams" ]]; then
    cp "$PROFILE_DIR/.workstreams.default" "$HOME/.workstreams"
    echo "  Copied default .workstreams to ~/.workstreams"
  else
    echo "  ~/.workstreams already exists, skipping"
  fi

  # ws-* workstream scripts
  mkdir -p "$HOME/dev"
  link_ws_scripts
fi

# --- macOS-only setup ---
if [[ "$OS" == "Darwin" ]]; then
  # homebrew
  if command -v brew &>/dev/null; then
    echo "  Homebrew already installed, updating..."
    brew update
  else
    echo "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
  echo

  # age for encrypted backups
  if ! command -v age &>/dev/null; then
    echo "Installing age..."
    brew install age
  fi
  echo

  # SSH config
  if [[ -f "$PROFILE_DIR/ssh/config" ]]; then
    backup_and_link "$PROFILE_DIR/ssh/config" "$HOME/.ssh/config"
  fi

  # VS Code
  backup_and_link "$PROFILE_DIR/vscode/settings.json"    "$HOME/Library/Application Support/Code/User/settings.json"
  backup_and_link "$PROFILE_DIR/vscode/keybindings.json" "$HOME/Library/Application Support/Code/User/keybindings.json"

  # Ghostty
  backup_and_link "$COMMON_DIR/ghostty/config" "$HOME/Library/Application Support/com.mitchellh.ghostty/config"

  # VSCode extensions
  EXTENSIONS_FILE="$PROFILE_DIR/vscode/extensions.txt"
  if ! command -v code &>/dev/null; then
    VSCODE_BIN="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
    if [[ -f "$VSCODE_BIN" ]]; then
      echo
      echo "  Linking 'code' CLI to /usr/local/bin/code..."
      ln -sf "$VSCODE_BIN" /usr/local/bin/code
    else
      echo
      echo "  Skipping VSCode extensions (VSCode not installed and no 'code' CLI found)"
    fi
  fi
  if command -v code &>/dev/null && [[ -s "$EXTENSIONS_FILE" ]]; then
    echo
    echo "Installing VSCode extensions..."
    while IFS= read -r ext; do
      [[ -z "$ext" ]] && continue
      code --install-extension "$ext" --force 2>/dev/null && echo "  Installed $ext" || echo "  Failed to install $ext"
    done < "$EXTENSIONS_FILE"
  else
    echo
    echo "  Skipping VSCode extensions (empty extensions.txt or no 'code' CLI)"
  fi
fi

# --- Linux-only setup ---
if [[ "$OS" == "Linux" ]]; then
  backup_and_link "$PROFILE_DIR/.tmux.conf"   "$HOME/.tmux.conf"
  # .workstreams is per-machine (not symlinked) — seed from default if missing
  if [[ ! -f "$HOME/.workstreams" ]]; then
    cp "$PROFILE_DIR/.workstreams.default" "$HOME/.workstreams"
    echo "  Copied default .workstreams to ~/.workstreams"
  else
    echo "  ~/.workstreams already exists, skipping"
  fi
  backup_and_link "$PROFILE_DIR/TMUX.md"       "$HOME/TMUX.md"

  # VS Code (Remote-SSH server, Machine scope)
  backup_and_link "$PROFILE_DIR/vscode/settings.json" "$HOME/.vscode-server/data/Machine/settings.json"

  # ws-* workstream scripts
  link_ws_scripts
fi

# --- work-linux profile: devprod MCP gateway ---
# Streamable HTTP + Okta OAuth; no binary or client credentials needed.
if [[ "$PROFILE" == "work-linux" ]]; then
  if ! command -v claude &>/dev/null; then
    echo "  Skipping devprod-mcp (claude CLI not found)"
  elif claude mcp get devprod-mcp &>/dev/null; then
    echo "  devprod-mcp already registered, skipping"
  else
    claude mcp add --scope user --transport http devprod-mcp \
      https://devprod-mcp-gateway.corp.mongodb.com/mcp
    echo "  Registered devprod-mcp -- run /mcp and choose Authenticate to sign in"
  fi
fi

# --- work-linux profile: FireConnect (Fireworks model access) ---
if [[ "$PROFILE" == "work-linux" ]]; then
  if ! command -v claude &>/dev/null; then
    echo "  Skipping FireConnect (claude CLI not found)"
  else
    "$DOTFILES_DIR/scripts/setup-fireconnect.sh"
  fi
fi

echo
echo "Done. Verify with:"
echo "  ls -la ~/.zshrc ~/.gitconfig ~/.config/git/ignore ~/.claude/settings.json ~/.claude/CLAUDE.md ~/.config/opencode/AGENTS.md"
if [[ "$OS" == "Darwin" ]]; then
  echo "  ls -la ~/Library/Application\ Support/com.mitchellh.ghostty/config"
  echo "  ls -la ~/Library/Application\ Support/Code/User/settings.json"
  echo "  ls -la ~/Library/Application\ Support/Code/User/keybindings.json"
  echo "  ls -la ~/.ssh/config"
  if [[ "$PROFILE" == "personal" ]]; then
    echo "  ls -la ~/.config/rex/init.lua"
  fi
elif [[ "$OS" == "Linux" ]]; then
  echo "  ls -la ~/.tmux.conf"
  echo "  cat ~/.workstreams"
  echo "  ls -la ~/bin/ws*"
fi
