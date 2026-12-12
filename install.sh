#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
OS="$(uname -s)"

log() {
  printf '\n==> %s\n' "$*"
}

warn() {
  printf '\nWarning: %s\n' "$*" >&2
}

die() {
  printf '\nError: %s\n' "$*" >&2
  exit 1
}

if [[ "${EUID}" -eq 0 ]]; then
  die "Run this as your regular user, without sudo. The installer will use sudo only for system packages."
fi

install_macos() {
  log "Installing macOS packages with Homebrew"

  if ! command -v brew >/dev/null 2>&1; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi

  local brew_bin
  if command -v brew >/dev/null 2>&1; then
    brew_bin="$(command -v brew)"
  elif [[ -x /opt/homebrew/bin/brew ]]; then
    brew_bin="/opt/homebrew/bin/brew"
  elif [[ -x /usr/local/bin/brew ]]; then
    brew_bin="/usr/local/bin/brew"
  else
    die "Homebrew did not finish installing. Install it from https://brew.sh and rerun this script."
  fi

  eval "$("$brew_bin" shellenv)"
  "$brew_bin" bundle --file="$DOTFILES_DIR/Brewfile"

  if [[ ! -d /Applications/1Password.app ]]; then
    log "Install the 1Password app from https://1password.com/downloads/mac"
  fi
}

install_onepassword_linux() {
  local architecture
  architecture="$(dpkg --print-architecture)"
  if [[ "$architecture" != "amd64" ]]; then
    die "The 1Password desktop package in this setup supports amd64 Ubuntu/Debian. For other architectures, follow https://support.1password.com/install-linux/."
  fi

  log "Adding the official 1Password package source"
  sudo install -d -m 0755 /usr/share/keyrings
  curl -fsSL https://downloads.1password.com/linux/keys/1password.asc \
    | sudo gpg --dearmor --yes --output /usr/share/keyrings/1password-archive-keyring.gpg
  printf 'deb [arch=%s signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/%s stable main\n' \
    "$architecture" "$architecture" \
    | sudo tee /etc/apt/sources.list.d/1password.list >/dev/null

  sudo install -d -m 0755 /etc/debsig/policies/AC2D62742012EA22
  curl -fsSL https://downloads.1password.com/linux/debian/debsig/1password.pol \
    | sudo tee /etc/debsig/policies/AC2D62742012EA22/1password.pol >/dev/null
  sudo install -d -m 0755 /usr/share/debsig/keyrings/AC2D62742012EA22
  curl -fsSL https://downloads.1password.com/linux/keys/1password.asc \
    | sudo gpg --dearmor --yes --output /usr/share/debsig/keyrings/AC2D62742012EA22/debsig.gpg

  sudo apt-get update
  sudo apt-get install -y 1password 1password-cli
}

install_linux() {
  if [[ ! -r /etc/os-release ]]; then
    die "This installer supports Ubuntu and Debian Linux."
  fi
  # shellcheck disable=SC1091
  source /etc/os-release
  case "${ID:-}" in
    ubuntu|debian) ;;
    *) die "This installer supports Ubuntu and Debian Linux. Detected: ${ID:-unknown}." ;;
  esac

  log "Installing Linux prerequisites"
  sudo apt-get update
  sudo apt-get install -y ca-certificates curl fontconfig fzf git gnupg ripgrep zsh

  install_onepassword_linux

  log "Installing Tailscale"
  curl -fsSL https://tailscale.com/install.sh | sh

  log "Installing Codex CLI"
  curl -fsSL https://chatgpt.com/codex/install.sh | sh

  log "Installing Meslo Nerd Font for Powerlevel10k"
  local font_dir style filename encoded_style font_base
  font_dir="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
  font_base="https://raw.githubusercontent.com/romkatv/powerlevel10k-media/master"
  mkdir -p "$font_dir"
  for style in Regular Bold Italic "Bold Italic"; do
    filename="MesloLGS NF ${style}.ttf"
    encoded_style="${style// /%20}"
    curl -fsSL "$font_base/MesloLGS%20NF%20${encoded_style}.ttf" -o "$font_dir/$filename"
  done
  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$font_dir"
  fi
}

ensure_clone() {
  local url="$1"
  local destination="$2"

  if [[ -d "$destination/.git" ]]; then
    return
  fi
  if [[ -e "$destination" ]]; then
    warn "Keeping existing directory without replacing it: $destination"
    return
  fi
  git clone --depth=1 "$url" "$destination"
}

install_zsh_framework() {
  log "Installing Oh My Zsh, Powerlevel10k, and Zsh plugins"
  ensure_clone https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"

  local zsh_custom
  zsh_custom="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
  mkdir -p "$zsh_custom/plugins" "$zsh_custom/themes"
  ensure_clone https://github.com/romkatv/powerlevel10k.git \
    "$zsh_custom/themes/powerlevel10k"
  ensure_clone https://github.com/zsh-users/zsh-autosuggestions.git \
    "$zsh_custom/plugins/zsh-autosuggestions"
  ensure_clone https://github.com/zsh-users/zsh-syntax-highlighting.git \
    "$zsh_custom/plugins/zsh-syntax-highlighting"
}

link_file() {
  local source="$1"
  local target="$2"

  mkdir -p "$(dirname -- "$target")"
  if [[ -L "$target" ]] && [[ "$(readlink "$target")" == "$source" ]]; then
    printf '  already linked: %s\n' "$target"
    return
  fi
  if [[ -e "$target" || -L "$target" ]]; then
    local backup="${target}.backup.$(date +%Y%m%d%H%M%S)"
    while [[ -e "$backup" || -L "$backup" ]]; do
      backup="${backup}.1"
    done
    mv -- "$target" "$backup"
    printf '  backed up existing file: %s -> %s\n' "$target" "$backup"
  fi
  ln -s "$source" "$target"
  printf '  linked: %s\n' "$target"
}

link_dotfiles() {
  log "Linking dotfiles"
  link_file "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
  link_file "$DOTFILES_DIR/.zprofile" "$HOME/.zprofile"
  link_file "$DOTFILES_DIR/.p10k.zsh" "$HOME/.p10k.zsh"
  link_file "$DOTFILES_DIR/.gitconfig" "$HOME/.gitconfig"
  link_file "$DOTFILES_DIR/bin/op-ssh-sign" "$HOME/.local/bin/op-ssh-sign"
}

maybe_set_linux_shell() {
  [[ "$OS" == "Linux" ]] || return
  local zsh_path
  zsh_path="$(command -v zsh)"
  [[ "${SHELL:-}" == "$zsh_path" ]] && return

  if [[ -t 0 ]] && command -v chsh >/dev/null 2>&1; then
    if ! chsh -s "$zsh_path"; then
      warn "Could not change your login shell. Run: chsh -s \"$zsh_path\""
    fi
  else
    log "To make Zsh your login shell, run: chsh -s \"$zsh_path\""
  fi
}

show_version() {
  local name="$1"
  shift
  if command -v "$name" >/dev/null 2>&1; then
    printf '  %-10s %s\n' "$name" "$("$@" 2>&1 | sed -n '1p')"
  else
    printf '  %-10s not on PATH yet\n' "$name"
  fi
}

case "$OS" in
  Darwin) install_macos ;;
  Linux) install_linux ;;
  *) die "This installer supports macOS and Ubuntu/Debian Linux. Detected: $OS." ;;
esac

install_zsh_framework
link_dotfiles
maybe_set_linux_shell

log "Installed command versions"
show_version zsh zsh --version
show_version codex codex --version
show_version op op --version
if command -v tailscale >/dev/null 2>&1; then
  show_version tailscale tailscale version
elif [[ "$OS" == "Darwin" ]]; then
  printf '  %-10s app installed; enable CLI integration in Tailscale Settings\n' tailscale
else
  printf '  %-10s not on PATH yet\n' tailscale
fi

log "Setup complete. Finish these one-time steps to use everything:"
cat <<'EOF'
  1. Reload Zsh: close and reopen iTerm2, or run `exec zsh -l`.
  2. In iTerm2, open Settings > Profiles > Text > Font and choose MesloLGS NF.
     The installer added the font; iTerm2 still needs it selected for the profile.
EOF

if [[ "$OS" == "Darwin" ]]; then
  cat <<'EOF'
  3. If needed, download 1Password for Mac from https://1password.com/downloads/mac,
     open it, and sign in. In Settings > Developer, enable Integrate with 1Password CLI.
     Enable the SSH agent there too if you want 1Password to provide SSH keys and
     sign Git commits.
  4. Open Tailscale and sign in. In Settings > CLI integration, choose Install Now
     so `tailscale` is available in your shell.
EOF
else
  cat <<'EOF'
  3. Open and sign in to 1Password. In Settings > Developer, enable Integrate with
     1Password CLI. Enable the SSH agent there too if you want 1Password to provide
     SSH keys and sign Git commits.
  4. Connect this machine to Tailscale by running `sudo tailscale up`.
EOF
fi

cat <<'EOF'
  5. Run `codex` and sign in with your ChatGPT account.

Verify the command-line tools in a new terminal:
  zsh --version
  codex --version
  op --version
  tailscale version

On macOS, `tailscale version` works after you enable CLI integration in the app.
If you saw a “backed up existing file” message above, the original dotfile is
preserved beside it with a `.backup.<timestamp>` suffix; this installer linked
the repo's replacement into its place.
EOF
