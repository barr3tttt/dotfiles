#!/usr/bin/env bash
# Bootstrap the agentic workflow on Ubuntu/Debian under WSL2 (or any apt-based
# Linux). The counterpart of bootstrap.sh, which is Fedora/KDE specific.
# Idempotent-ish; safe to re-run. Review before running. See docs/WINDOWS.md.
#
# Run it INSIDE the WSL distro, as your normal user (it uses sudo for apt):
#   git clone https://github.com/barr3tttt/dotfiles ~/dotfiles && bash ~/dotfiles/install/bootstrap-wsl.sh
#
# Out of scope on purpose: anything desktop-only (WezTerm, voice dictation,
# ydotool, KDE) and anything personal (git identity, ssh keys, logins).
set -euo pipefail
DF="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NVM_VERSION="${NVM_VERSION:-v0.42.0}"
NODE_MAJOR="${NODE_MAJOR:-22}"

[ "$(id -u)" -ne 0 ] || { echo "run as your normal user, not root" >&2; exit 1; }
command -v apt-get >/dev/null || { echo "apt-get not found: this script is for Debian/Ubuntu" >&2; exit 1; }
mkdir -p "$HOME/.local/bin"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac

echo "== 1. System packages (sudo) =="
sudo apt-get update
sudo apt-get install -y stow git curl wget jq tmux ripgrep fzf zoxide unzip \
  build-essential ca-certificates gnupg trash-cli xclip
# Packages that are missing from older releases: install each one, keep going.
for p in bat eza btop git-delta neovim fastfetch; do
  sudo apt-get install -y "$p" || echo "  (skipped optional package: $p)"
done
# Debian/Ubuntu ship bat as "batcat"
if command -v batcat >/dev/null && ! command -v bat >/dev/null; then
  ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
fi

echo "== 2. GitHub CLI (official apt repo; the distro package is old) =="
if ! command -v gh >/dev/null; then
  sudo mkdir -p -m 755 /etc/apt/keyrings
  tmp="$(mktemp)"
  wget -nv -O "$tmp" https://cli.github.com/packages/githubcli-archive-keyring.gpg
  # shellcheck disable=SC2024  # the redirect reads our own temp file, not a root-only one
  sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg <"$tmp" >/dev/null
  sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
  rm -f "$tmp"
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
  sudo apt-get update && sudo apt-get install -y gh
fi

echo "== 3. Node (nvm) =="
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [ ! -s "$NVM_DIR/nvm.sh" ]; then
  curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh" | PROFILE=/dev/null bash
fi
# shellcheck disable=SC1091
. "$NVM_DIR/nvm.sh"
nvm install "$NODE_MAJOR"
nvm alias default "$NODE_MAJOR"

echo "== 4. User-space tools =="
command -v gitleaks >/dev/null || {
  TAG=$(curl -fsSL https://api.github.com/repos/gitleaks/gitleaks/releases/latest | grep -oP '"tag_name": "\K[^"]+')
  case "$(uname -m)" in aarch64|arm64) GA=arm64 ;; *) GA=x64 ;; esac
  curl -fsSL "https://github.com/gitleaks/gitleaks/releases/download/${TAG}/gitleaks_${TAG#v}_linux_${GA}.tar.gz" \
    | tar -xz -C "$HOME/.local/bin" gitleaks
}
command -v starship >/dev/null || curl -sS https://starship.rs/install.sh | sh -s -- -y -b "$HOME/.local/bin"
command -v uv >/dev/null || curl -LsSf https://astral.sh/uv/install.sh | sh

echo "== 5. Stow config packages (before the AXI hook setup, so hooks land in the tracked settings) =="
cd "$DF"
# Skipped on WSL: wezterm (runs on the Windows side), voice (needs a desktop),
# blesh/btop (optional: see docs/TERMINAL.md).
# (scripts/tmux-sessionizer sits at the package root and is linked into ~/.local/bin below)
stow -v -t "$HOME" --ignore='tmux-sessionizer' bash tmux starship scripts bat git
# agents/ and claude/ are not stow packages (their files are linked by hand, as in bootstrap.sh)
mkdir -p "$HOME/.claude" "$HOME/.config/agents" "$HOME/.gnhf" "$HOME/.config/treehouse"
ln -sf "$DF/agents/AGENTS.md" "$HOME/.claude/CLAUDE.md"
ln -sf "$DF/agents/AGENTS.md" "$HOME/.config/agents/AGENTS.md"
ln -sf "$DF/agents/axi.md" "$HOME/.config/agents/axi.md"
ln -sf "$DF/claude/statusline.mjs" "$HOME/.claude/statusline.mjs"
ln -sf "$DF/claude/statusline.sh" "$HOME/.claude/statusline.sh"
# settings.json: only link when there is none yet, never clobber an existing one
if [ -e "$HOME/.claude/settings.json" ] && [ ! -L "$HOME/.claude/settings.json" ]; then
  echo "  ~/.claude/settings.json exists and is not a symlink: left alone (merge by hand)"
else
  ln -sf "$DF/claude/settings.json" "$HOME/.claude/settings.json"
fi
ln -sf "$DF/config/gnhf/config.yml" "$HOME/.gnhf/config.yml"
ln -sf "$DF/config/treehouse/config.toml" "$HOME/.config/treehouse/config.toml"
mkdir -p "$HOME/.claude/skills"
ln -sfn "$DF/skills/e2e-testing" "$HOME/.claude/skills/e2e-testing"
ln -sfn "$DF/skills/agentic-workflow" "$HOME/.claude/skills/agentic-workflow"

# Ubuntu's stock ~/.bashrc does not read ~/.bashrc.d (Fedora's does): add the loop once.
if ! grep -q 'bashrc\.d' "$HOME/.bashrc" 2>/dev/null; then
  cat >>"$HOME/.bashrc" <<'EOF'

# dotfiles: source ~/.bashrc.d/* (added by install/bootstrap-wsl.sh)
if [ -d ~/.bashrc.d ]; then
  for rc in ~/.bashrc.d/*; do
    [ -f "$rc" ] && . "$rc"
  done
  unset rc
fi
EOF
fi
# nvm into interactive shells (the installer was told not to touch ~/.bashrc)
if ! grep -q 'NVM_DIR' "$HOME/.bashrc" 2>/dev/null; then
  cat >>"$HOME/.bashrc" <<'EOF'

# nvm (added by install/bootstrap-wsl.sh)
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"
EOF
fi

# git hooks are not versioned, so the gitleaks pre-commit guard is copied in from install/hooks/
install -m 755 "$DF/install/hooks/pre-commit" "$DF/.git/hooks/pre-commit"

echo "== 6. Agent toolkit =="
npm install -g gh-axi chrome-devtools-axi lavish-axi tasks-axi quota-axi gnhf
gh-axi setup hooks; chrome-devtools-axi setup hooks; lavish-axi setup hooks
npx -y skills@latest add kunchenguid/axi -g -y || true
curl -fsSL https://kunchenguid.github.io/treehouse/install.sh | sh
curl -fsSL https://raw.githubusercontent.com/kunchenguid/no-mistakes/main/docs/install.sh | sh
command -v claude >/dev/null || curl -fsSL https://claude.ai/install.sh | bash
[ -d "$HOME/firstmate/.git" ] || git clone https://github.com/kunchenguid/firstmate "$HOME/firstmate"

echo "== 7. tmux plugins (tpm + resurrect + continuum) and sessionizer =="
TPM_DIR="$HOME/.config/tmux/plugins/tpm"
[ -d "$TPM_DIR" ] || git clone --depth 1 https://github.com/tmux-plugins/tpm "$TPM_DIR"
ln -sf "$DF/scripts/tmux-sessionizer" "$HOME/.local/bin/tmux-sessionizer"
"$TPM_DIR/bin/install_plugins" 2>/dev/null || echo "  (start tmux, then press prefix + I to install plugins)"

echo "== 8. git: delta pager include (only when delta is installed) =="
if command -v delta >/dev/null; then
  # shellcheck disable=SC2088  # git expands the literal ~ itself
  git config --global include.path '~/.config/git/delta.gitconfig'
fi

cat <<'EOF'

Done. Still manual (never scripted, by design):
  1. git identity:   git config --global user.name ... ; git config --global user.email ...
  2. GitHub login:   gh auth login   (and add a NEW ssh key, see docs/WINDOWS.md)
  3. Claude login:   claude          (browser prompt; never copy another machine's credentials)
  4. Open a new shell so ~/.bashrc picks up nvm and ~/.bashrc.d.
  5. Run: firstmate  (needs ~/firstmate/config; see docs/FIRSTMATE.md)
EOF
