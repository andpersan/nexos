#!/bin/bash
# Make build/dev, the small system Nexos is compiled in.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
strip(){ grep -v '^#' "$1" | tr -s ' \n' '\n' | grep . | paste -sd, ; }
mmdebstrap --mode=root --variant=minbase --keyring=/usr/share/keyrings/debian-archive-keyring.gpg --aptopt='APT::Install-Recommends "false"' \
  --include="$(strip packages/runtime.list),$(strip packages/dev.list)" trixie build/dev build/sources.list
