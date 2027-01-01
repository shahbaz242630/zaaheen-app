#!/bin/bash
# Installs one exact Maestro release, checked against its published SHA-256.
set -euo pipefail
version=2.14.0
sha256=8ec4d45b57d8fe1cabac5063fba93fe8badd1b0768a01918be2c192b28b96500

curl -fsSL --retry 3 -o maestro.zip \
  "https://github.com/mobile-dev-inc/maestro/releases/download/cli-${version}/maestro.zip"
echo "${sha256}  maestro.zip" | shasum -a 256 --check
unzip -q maestro.zip -d "$HOME/maestro-cli"
rm maestro.zip
dirname "$(find "$HOME/maestro-cli" -type f -name maestro | head -1)" >> "$GITHUB_PATH"
