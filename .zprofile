# Keep user-installed commands available in login shells.
export PATH="$HOME/.local/bin:$PATH"

# Homebrew installs to different prefixes on Apple Silicon and Intel Macs.
if [[ "$(uname -s)" == "Darwin" ]]; then
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
fi
