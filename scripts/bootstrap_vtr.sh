#!/usr/bin/env bash
set -euo pipefail

# Installs VTR 9.0.0 into ./tools/vtr-verilog-to-routing.
# Requires git, a supported Ubuntu/Debian environment, sudo privileges for
# package installation, and network access.
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLS_DIR="$ROOT_DIR/tools"
VTR_DIR="$TOOLS_DIR/vtr-verilog-to-routing"

mkdir -p "$TOOLS_DIR"
if [[ ! -d "$VTR_DIR/.git" ]]; then
  git clone --branch v9.0.0 --depth 1 --recurse-submodules \
    https://github.com/verilog-to-routing/vtr-verilog-to-routing.git "$VTR_DIR"
fi

cd "$VTR_DIR"
./install_apt_packages.sh
make -j"$(nproc)"
printf '\nVTR ready. Run:\n  export VTR_ROOT=%q\n  make vtr\n' "$VTR_DIR"
