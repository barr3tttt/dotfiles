# Windows (WSL2) setup

How to run this agentic workflow on a Windows PC. Generic and public: no hosts,
keys or accounts here (those belong in a private note).

## Recommendation: WSL2 Ubuntu is the base

Run everything - Claude Code, tmux, firstmate, the AXI tools, treehouse,
no-mistakes - **inside a WSL2 Ubuntu distro**, and keep repos on the distro's
own filesystem (`~/...`), not under `/mnt/c`.

Why:
- firstmate's reference backend is tmux and its helper scripts are bash; neither
  exists natively on Windows. A WSL2 distro is a real Linux userland.
- Claude Code documents WSL2 as the option that supports sandboxed command
  execution; native Windows does not (WSL1 does not either).
- File I/O inside the distro's ext4 image is far faster than through `/mnt/c`
  (Microsoft's own WSL guidance).

Native Windows Claude Code (PowerShell, optionally with Git for Windows) is a fine
*extra* for Windows-only projects, but it is a second install with its own
`%USERPROFILE%\.claude`. Treat the two as separate machines.

Sources: Claude Code setup docs (https://code.claude.com/docs/en/setup, section
"Set up on Windows"), Microsoft WSL docs (https://learn.microsoft.com/windows/wsl).

## Steps

1. Windows 11 (or Windows 10 2004+). In an **administrator** PowerShell:
   `wsl --install` (installs WSL2 + Ubuntu), reboot, create the Linux user.
   Check `wsl -l -v` shows VERSION 2.
2. Install Windows Terminal and/or WezTerm. This repo's `wezterm.lua` opens the
   default WSL distro when run on Windows.
3. Inside Ubuntu:
   ```bash
   git clone https://github.com/barr3tttt/dotfiles ~/dotfiles
   bash ~/dotfiles/install/bootstrap-wsl.sh
   ```
   It installs apt packages, `gh`, nvm + Node, the AXI tools, treehouse,
   no-mistakes, Claude Code, firstmate, tmux plugins, and stows the config.
4. Do the manual, per-machine steps it prints: git identity, `gh auth login`,
   `claude` login, a **new** SSH key (never copy another machine's private key).

## Settings worth knowing

`%UserProfile%\.wslconfig` (global, WSL2 only) - give the VM enough RAM for
parallel crews; the default is 50% of host RAM:
```ini
[wsl2]
memory=16GB
processors=8
```
`/etc/wsl.conf` inside the distro - recent Ubuntu installs enable systemd; confirm
with `systemctl is-system-running`, and if it fails add:
```ini
[boot]
systemd=true
```
then `wsl --shutdown` from PowerShell. Changes apply only after the VM stops
(about 8 seconds after the last shell closes).

## Pitfalls

- Never put repos, `~/.ssh` or `~/.claude` on `/mnt/c`: slow, and ssh refuses
  loose permissions and cannot create control sockets there.
- `alias rm='trash -v'` (aliases.sh) needs `trash-cli`; the bootstrap installs it.
- Ubuntu's stock `~/.bashrc` does not read `~/.bashrc.d`; the bootstrap adds the loop.
- `bat` is `batcat` on Debian/Ubuntu; the bootstrap adds a `bat` shim.
- Tailscale on both Windows and inside WSL2 at once breaks traffic that flows from
  WSL over the Windows client (Tailscale docs). Pick one place.
- The `obs` / `pbcopy` shims in `scripts/` are Linux-desktop specific (flatpak,
  Wayland); they are harmless on WSL but do nothing useful.
