# dotfiles

managed configs for personal and work machines. setup scripts create symlinks from `~/` into this repo so edits in-place are tracked by `git`.

## structure

```
dotfiles/
├── common/            # shared across all machines
│   ├── .gitconfig
│   ├── bin/           # ws-* scripts shared by every profile
│   │   ├── ws
│   │   └── ws-help
│   ├── git/
│   │   └── ignore     # global gitignore
│   ├── ghostty/
│   │   └── config
│   ├── rex/
│   │   └── init.lua
│   └── zsh-themes/
│       └── agnoster-custom.zsh-theme
├── personal/          # personal macOS configs
│   ├── .zshrc
│   ├── bin/           # rex versions; ws and ws-help shadow common/bin
│   │   ├── ws
│   │   ├── ws-help
│   │   ├── ws-new
│   │   ├── ws-kill
│   │   └── ws-list
│   ├── btop/
│   │   └── btop.conf
│   ├── vscode/
│   │   ├── settings.json
│   │   └── extensions.txt
│   └── claude/
│       ├── settings.json
│       └── CLAUDE.md   # global instructions
├── work/
│   ├── macos/         # work macOS configs
│   │   ├── .zshrc
│   │   ├── vscode/
│   │   │   ├── settings.json
│   │   │   ├── keybindings.json
│   │   │   └── extensions.txt
│   │   ├── claude/
│   │   │   └── settings.json
│   │   └── ssh/
│   │       └── config
│   └── linux/         # work linux VM configs
│       ├── .zshrc
│       ├── .tmux.conf
│       ├── .workstreams.default
│       ├── bin/
│       │   ├── ws-new
│       │   ├── ws-kill
│       │   └── ws-list
│       ├── vscode/
│       │   └── settings.json
│       └── claude/
│           ├── settings.template.json  # seeded, not linked — see claude/README.md
│           ├── README.md   # what the settings template does
│           └── CLAUDE.md   # global instructions
└── scripts/
    ├── setup.sh
    └── setup-fireconnect.sh
```

## setting up a new machine

1. clone the repo anywhere you like — `setup.sh` resolves the repo root from its
   own path, so the location is not baked in. in practice:
   `~/dev/dotfiles` on the personal laptop, `~/dotfiles` on work machines.
   ```sh
   git clone https://github.com/ali-mir/dotfiles.git ~/dev/dotfiles
   ```

2. run the setup script with your profile:
   ```sh
   # personal macOS
   ~/dev/dotfiles/scripts/setup.sh personal

   # work macOS
   ~/dotfiles/scripts/setup.sh work-macos

   # work linux VM
   ~/dotfiles/scripts/setup.sh work-linux
   ```

the script checks the platform and refuses to run a macOS profile on linux (or vice versa). existing non-symlink files are backed up as `<file>.bak`.

## what gets linked

### all profiles (common)

| Symlink | Target |
|---|---|
| `~/.gitconfig` | `common/.gitconfig` |
| `~/.config/git/ignore` | `common/git/ignore` |
| `~/.oh-my-zsh/custom/themes/agnoster-custom.zsh-theme` | `common/zsh-themes/agnoster-custom.zsh-theme` |
| `~/.zshrc` | `<profile>/.zshrc` |
| `~/.claude/settings.json` | `<profile>/claude/settings.json` (work-linux: see `work/linux/claude/README.md`) |
| `~/.claude/CLAUDE.md` | `<profile>/claude/CLAUDE.md` (linked only if the profile has one) |
| `~/.config/opencode/AGENTS.md` | `<profile>/opencode/AGENTS.md` (linked only if the profile has one) |

### workstream scripts (personal, work-linux)

every `ws*` file in `common/bin/` and `<profile>/bin/` is linked into `~/bin/`.
the glob means a new script is picked up on the next `setup.sh` run with no
edit to the script itself; a profile script shadows a common one of the same name.

| Symlink | Target |
|---|---|
| `~/bin/ws` | `common/bin/ws` (personal: `personal/bin/ws`) |
| `~/bin/ws-help` | `common/bin/ws-help` (personal: `personal/bin/ws-help`) |
| `~/bin/ws-new` | `<profile>/bin/ws-new` |
| `~/bin/ws-kill` | `<profile>/bin/ws-kill` |
| `~/bin/ws-list` | `<profile>/bin/ws-list` |
| `~/.workstreams` | work-linux only: copied from `work/linux/.workstreams.default` (not symlinked) |

the two profiles run on different multiplexers. personal uses rex: `ws-new`
creates a rex session with a `code` and an `ai` tab in a directory under
`~/dev`, and rex itself keeps the sessions across reboots, so there is no
`~/.workstreams`. switch workstreams with cmd+k; personal's `ws` just says so.
work-linux uses tmux: `ws-new` creates a mongo git worktree with a venv, and
`ws-kill` cleans up bazel caches. the shared `common/bin/ws-help` detects the
work-linux flavour by checking whether `~/mongo` is a git repo.

### personal

| Symlink | Target |
|---|---|
| `~/.config/btop/btop.conf` | `personal/btop/btop.conf` |

### macOS profiles (personal, work-macos)

| Symlink | Target |
|---|---|
| `~/Library/.../Code/User/settings.json` | `<profile>/vscode/settings.json` |
| `~/Library/.../Code/User/keybindings.json` | `<profile>/vscode/keybindings.json` |
| `~/Library/.../com.mitchellh.ghostty/config` | `common/ghostty/config` |
| `~/.config/rex/init.lua` | `common/rex/init.lua` |
| `~/.ssh/config` | `<profile>/ssh/config` |

### work-linux

| Symlink | Target |
|---|---|
| `~/.tmux.conf` | `work/linux/.tmux.conf` |
| `~/TMUX.md` | `work/linux/TMUX.md` |
| `~/.vscode-server/data/Machine/settings.json` | `work/linux/vscode/settings.json` |

(workstream scripts are covered in the section above.)

## adding a new config file

1. copy the file into the right directory (`common/`, `personal/`, `work/macos/`, or `work/linux/`).
2. add a `backup_and_link` call to `scripts/setup.sh`. (exception: a new `ws*`
   script in `common/bin/` or `<profile>/bin/` is linked automatically — no edit needed.)
3. commit and push.

## vscode extensions

each macOS profile has an `extensions.txt` listing installed extensions. the setup script installs them automatically via `code --install-extension`.

to update the list after installing new extensions:
```sh
code --list-extensions > ~/dotfiles/work/macos/vscode/extensions.txt
# or for personal laptop
code --list-extensions > ~/dev/dotfiles/personal/vscode/extensions.txt
```

## workstream management (linux VM)

the `work-linux` profile includes tmux workstream scripts. see `~/tmux.md` for usage.

## verification

after running setup:
```sh
# all platforms
ls -la ~/.zshrc ~/.gitconfig ~/.config/git/ignore ~/.claude/settings.json ~/.claude/CLAUDE.md

# macOS
ls -la "$HOME/Library/Application Support/com.mitchellh.ghostty/config"
ls -la "$HOME/Library/Application Support/Code/User/settings.json"
ls -la ~/.ssh/config
ls -la ~/.config/rex/init.lua

# personal
ls -la ~/bin/ws*

# linux
ls -la ~/.tmux.conf ~/.workstreams
ls -la ~/bin/ws*
```

symlinks should point into the dotfiles repo. `~/.workstreams` is a regular file (copied from default on first setup, then managed locally).
