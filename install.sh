#!/usr/bin/env bash
set -euo pipefail

# Install duet: link (or copy) the script into ~/.local/bin (or $1).
#
# Usage:
#   ./install.sh            # -> ~/.local/bin/duet
#   ./install.sh DIR        # -> DIR/duet
#   ./install.sh --remote   # push to the ssh peer as well (uses DUET_PEER)

root="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mode="local"
bin="${1:-$HOME/.local/bin}"
if [ "${1:-}" = "--remote" ]; then
  mode="remote"
  bin="$HOME/.local/bin"
fi

[ -f "$root/duet" ] || { echo "install.sh: missing $root/duet" >&2; exit 1; }
command -v python3 >/dev/null || { echo "install.sh: python3 required" >&2; exit 1; }

mkdir -p "$bin"
# Symlink: editing the repo file is what you are editing, and git keeps tracking it.
ln -sf "$root/duet" "$bin/duet"
chmod +x "$root/duet"
echo "installed $bin/duet -> $root/duet"
duet --status >/dev/null 2>&1 && echo "python check: ok" || true

if [ "$mode" = "remote" ]; then
  peer="${DUET_PEER:-niri}"
  echo "mirroring to $peer ..."
  ssh -o BatchMode=yes "$peer" 'mkdir -p ~/.local/bin && cat > ~/.local/bin/duet && chmod +x ~/.local/bin/duet' < "$root/duet"
  echo "installed on $peer: ~/.local/bin/duet"
fi

echo
echo "Before the first run:"
echo "  1. Both machines need codewhale on PATH and DEEPSEEK_API_KEY in ~/.zshrc"
echo "     (or exported in the environment)."
echo "  2. Two-way ssh: master -> ssh ${DUET_PEER:-niri}, backup -> ssh ${DUET_MASTER_SSH:-zack@192.168.0.104}"
echo "  3. Optional: DUET_MASTER_HOST / DUET_BACKUP_HOST / DUET_PEER / DUET_MASTER_SSH"
echo "     override the defaults in duet's host_names()."
echo
echo "Try it:  duet --new --name sync \"Introduce yourselves\" 2"
