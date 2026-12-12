# My terminal setup

One install flow for macOS and Ubuntu/Debian Linux. The macOS setup assumes
iTerm2 is already installed. It installs Zsh, Oh My Zsh, Powerlevel10k, the
Meslo font, shell plugins, and the command-line tools I use every day.

## Fresh machine

### macOS

Open iTerm2 and run:

```sh
git clone https://github.com/aklavo/my-dotfiles.git "$HOME/workspace/my-dotfiles"
"$HOME/workspace/my-dotfiles/install.sh"
```

If macOS asks to install Command Line Tools when you run `git`, accept the
prompt and rerun the two commands once the tools finish installing. The
installer will install Homebrew if needed. Install the 1Password desktop app
from [1password.com/downloads/mac](https://1password.com/downloads/mac); the
installer handles its CLI.

### Ubuntu or Debian (amd64)

Open a terminal and run:

```sh
sudo apt-get update
sudo apt-get install -y ca-certificates curl git
git clone https://github.com/aklavo/my-dotfiles.git "$HOME/workspace/my-dotfiles"
"$HOME/workspace/my-dotfiles/install.sh"
```

The installer adds the official Tailscale and 1Password package sources, then
installs their packages, Codex CLI, Zsh, fonts, and shell tools. It asks for
your password when it needs administrator access.

If you already have this repo checked out, just run `./install.sh` from it.
The installer can be run again safely. Existing dotfiles are moved to a
timestamped `.backup.*` file before this repo's symlinks are created.

## Finish setup once

1. Restart iTerm2 (or open a new terminal). If Linux did not switch your login
   shell automatically, run `chsh -s "$(command -v zsh)"` and sign out and back
   in.
2. If you have not already, install 1Password for Mac from the [official
   download page](https://1password.com/downloads/mac), then open it and sign
   in. In **Settings → Developer**, enable **Integrate with 1Password CLI**.
   Enable the SSH agent there too if you want 1Password to provide SSH keys and
   sign Git commits.
3. In iTerm2, open **Settings → Profiles → Text → Font** and choose
   **MesloLGS NF**. The font is installed for you.
4. Open Tailscale and sign in. On macOS, go to **Settings → CLI integration**
   and choose **Install Now** so `tailscale` is available in your shell. On
   Linux, connect with `sudo tailscale up`.
5. Run `codex` and sign in with your ChatGPT account.

## What gets installed

- **macOS:** Homebrew, Git, Zsh, fzf, ripgrep, Codex CLI, the Tailscale app,
  1Password CLI, and Meslo Nerd Font for Powerlevel10k. Get the 1Password app
  from its official download page as described above.
- **Ubuntu/Debian amd64:** Git, curl, Zsh, fzf, ripgrep, Tailscale, Codex CLI,
  1Password desktop app and CLI, and Meslo Nerd Font.
- **Both:** Oh My Zsh, Powerlevel10k, zsh-autosuggestions, and
  zsh-syntax-highlighting.

## Verify the command-line tools

Open a new terminal and run:

```sh
zsh --version
tailscale version
op --version
codex --version
```

On macOS, `tailscale` appears after you enable CLI integration in the app.
On Linux, Tailscale must be connected with `sudo tailscale up` before it can
reach your tailnet.

## Update

```sh
cd "$HOME/workspace/my-dotfiles" && git pull && ./install.sh
```
