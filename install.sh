#!/bin/sh
# Promptli Comms for Rakazo: installer for the optional inbound bridge `promptli-rakazo`.
#
#   curl -fsSL https://comms.promptli.com/install/rakazo.sh | sh
#
# Installs `promptli-rakazo` into its own virtualenv (~/.local/share/promptli-rakazo/venv) and links it to
# ~/.local/bin. It never asks for or stores an API key: run `promptli-rakazo setup` afterwards.
#
# Environment overrides:
#   PROMPTLI_RAKAZO_SOURCE  pip requirement or local path (default: promptli-rakazo from PyPI, else GitHub main)
set -eu

DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/promptli-rakazo"
VENV="$DATA_DIR/venv"
BIN_DIR="$HOME/.local/bin"

say() { printf '\033[1;38;5;202m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

case "$(uname -s)" in
  Darwin) ;;
  Linux) ;;
  *) die "unsupported OS: $(uname -s)" ;;
esac

if ! command -v uv >/dev/null 2>&1; then
  if [ -x "$HOME/.local/bin/uv" ]; then
    PATH="$HOME/.local/bin:$PATH"
  else
    say "Installing uv (Python package manager from astral.sh)"
    curl -LsSf https://astral.sh/uv/install.sh | sh >/dev/null
    PATH="$HOME/.local/bin:$PATH"
  fi
fi
command -v uv >/dev/null 2>&1 || die "uv is required: https://docs.astral.sh/uv/"

say "Creating $VENV"
mkdir -p "$DATA_DIR" "$BIN_DIR"
uv venv --quiet --allow-existing --python ">=3.11" "$VENV"

say "Installing promptli-rakazo"
if [ -n "${PROMPTLI_RAKAZO_SOURCE:-}" ]; then
  uv pip install --quiet --python "$VENV/bin/python" "$PROMPTLI_RAKAZO_SOURCE"
else
  uv pip install --quiet --python "$VENV/bin/python" "promptli-rakazo>=0.1.1" \
    || uv pip install --quiet --python "$VENV/bin/python" "git+https://github.com/promptli-dev/promptli-rakazo-plugin@main"
fi

ln -sf "$VENV/bin/promptli-rakazo" "$BIN_DIR/promptli-rakazo"
"$BIN_DIR/promptli-rakazo" --help >/dev/null || die "install failed: promptli-rakazo does not run"

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) warn "$BIN_DIR is not on your PATH. Add it: echo 'export PATH=\"$BIN_DIR:\$PATH\"' >> ~/.zshrc" ;;
esac

say "Installed promptli-rakazo"
cat <<'EOF'

Next:
  1. In Rakazo, add the Promptli Comms plugin (Integrations -> + -> From GitHub ->
     https://github.com/promptli-dev/promptli-rakazo-plugin), sign in, and run `/promptli-setup`
     to create your webhook routine.
  2. Run `promptli-rakazo setup` (browser login to Promptli Comms, then paste the webhook URL and key).
  3. Run `promptli-rakazo doctor` to verify everything is working.
EOF
