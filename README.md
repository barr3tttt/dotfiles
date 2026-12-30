# dotfiles

Agentic engineering workflow for **Fedora 44 (KDE / Wayland)** (the "Ship"),
plus a **macOS** host package (`mac/`). Agent-agnostic, currently driven with
Claude Code. Managed with GNU Stow.

> Full design: [`docs/SPEC.md`](docs/SPEC.md)

## Layout (GNU Stow packages)
```
wezterm/   -> ~/.config/wezterm/        WezTerm config (Dracula, hot-reload)
tmux/      -> ~/.config/tmux/           tmux: detach server, minimal status bar
bash/      -> ~/.bashrc.d/              shell aliases, functions, tool init, colors
starship/  -> ~/.config/starship.toml   prompt: mac-matching single-liner, Dracula
blesh/     -> ~/.blerc                  ble.sh line editor: Dracula faces
bat/       -> ~/.config/bat/            bat config (Dracula; rose-pine tmTheme kept)
git/       -> ~/.config/git/            delta pager gitconfig include
btop/      -> ~/.config/btop/themes/    btop themes (dracula built-in active)
agents/    -> ~/.config/agents/         AGENTS.md (agent-agnostic memory; symlinked by install/, not stowed)
scripts/   -> ~/.local/bin/             helper scripts + shims
voice/     -> ~/.local/bin/             Whisper push-to-talk dictation
claude/    -> ~/.claude/                Claude Code settings.json + status line (symlinked by install/, not stowed)
nvim-overrides/                          tracked copies of LazyVim customizations
install/                                 setup scripts (per phase)
mac/       -> ~ (macOS host)             macOS: WezTerm (Dracula) + tmux + zsh + starship
```

Both machines are themed Dracula. The macOS host
runs tmux-as-multiplexer inside a chrome-less WezTerm. They are intentionally
separate stow packages — neither overwrites the other.

## Install on a fresh machine
```bash
git clone https://github.com/barr3tttt/dotfiles ~/dotfiles
cd ~/dotfiles
bash install/bootstrap.sh        # installs tools (see script for sudo steps)
bash install/terminal-color.sh   # color stack: ble.sh, delta, vivid, themes
stow wezterm tmux bash starship scripts voice blesh bat git btop  # Linux "Ship"
```

### Windows (WSL2 Ubuntu)
```bash
# in an admin PowerShell first: wsl --install   (then reboot and open Ubuntu)
git clone https://github.com/barr3tttt/dotfiles ~/dotfiles
bash ~/dotfiles/install/bootstrap-wsl.sh   # apt + nvm + AXI tools + Claude Code + stow
```
Why WSL2 rather than native Windows, `.wslconfig` tuning and pitfalls:
[`docs/WINDOWS.md`](docs/WINDOWS.md).

### macOS host
```bash
cd ~/dotfiles
stow -t ~ mac        # symlinks ~/.zshrc, ~/.tmux.conf, ~/.config/{starship.toml,wezterm}

# work/machine-specific bits (AWS profiles, work paths) go in ~/.zshrc.local
# (gitignored, sourced by ~/.zshrc). Start from the tracked template:
cp ~/.zshrc.local.example ~/.zshrc.local && $EDITOR ~/.zshrc.local

# tmux plugins: TPM auto-clones on first launch; press prefix+I to install.
# wezterm wallpapers are not tracked — drop images in ~/.config/wezterm/backdrops/
```

## Tools installed
WezTerm · tmux · Neovim (LazyVim) · Claude Code · npx skills · AXI (gh-axi) ·
lavish-axi · treehouse · no-mistakes · gnhf · firstmate · whisper.cpp dictation.

## Safety
Public repo. A `gitleaks` pre-commit hook + strict `.gitignore` keep credentials,
tokens, ssh keys, and agent state out of history. Never commit secrets.
Git hooks are not versioned: `install/hooks/pre-commit` is the tracked copy of the
guard (`bootstrap-wsl.sh` installs it; on any other clone run
`install -m 755 install/hooks/pre-commit .git/hooks/pre-commit`).
