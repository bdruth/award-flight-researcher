#!/usr/bin/env bash
set -euo pipefail

version=0.14.0
case "$(uname -m)" in
    x86_64)
        arch=x86_64
        checksum=5ef099434875a9c9178db4c6d058b829f9b0619aaf9258ee38dec848acc216b9
        ;;
    aarch64|arm64)
        arch=aarch64
        checksum=8c02faed8eca1fba99194a9ee56c4795ff78d894bb28559cc2898257d7a88fef
        ;;
    *)
        printf 'Unsupported Linux architecture for uv: %s\n' "$(uname -m)" >&2
        exit 1
        ;;
esac

distribution="uv-${arch}-unknown-linux-gnu"
archive="$distribution.tar.gz"
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT

cd "$stage"
curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
    --output "$archive" "https://github.com/astral-sh/uv/releases/download/$version/$archive"
printf '%s  %s\n' "$checksum" "$archive" | sha256sum --check -
tar -xzf "$archive" "$distribution/uv" "$distribution/uvx"

install -d "$HOME/.local/bin"
install -m 0755 "$distribution/uv" "$distribution/uvx" "$HOME/.local/bin/"
"$HOME/.local/bin/uv" --version
