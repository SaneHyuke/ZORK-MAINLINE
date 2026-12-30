#!/usr/bin/env bash
# gpg/sign.sh
# Signs all build artifacts (debs, ISO, SHA256SUMS, Packages index)
# with the ZORK release GPG key.
#
# Usage:
#   ./gpg/sign.sh [dir-with-artifacts]
#
# Expects the GPG key to be already imported in the user's keyring
# (from build/gpg/zork-release-secret.gpg, in CI via the secret).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
DIR="${1:-$ROOT/build}"

# Key to sign with (the ZORK release key, by fingerprint)
FPR_FILE="$ROOT/gpg/zork-release.fpr"
if [ -f "$FPR_FILE" ]; then
  SIGN_KEY="$(head -n1 "$FPR_FILE")"
else
  SIGN_KEY="team@zork-mainline.dev"
fi

# Batch file for non-interactive signing in CI
BATCH_FILE="$(mktemp)"
cat > "$BATCH_FILE" <<EOF
%no-autorun
allow-loopback-pinentry
pinentry-mode loopback
passphrase \$ZORK_GPG_PASSPHRASE
EOF
export GNUPGHOME

echo "==> Signing artifacts in $DIR with key $SIGN_KEY"
trap 'rm -f "$BATCH_FILE"' EXIT

sign() {
  local f="$1"
  [ -f "$f" ] || return 0
  if [ -f "$f.asc" ] && [ "$f.asc" -nt "$f" ]; then
    echo "  [skip] $(basename "$f") (already signed)"
    return 0
  fi
  gpg --batch --yes --pinentry-mode loopback \
      --passphrase "\${ZORK_GPG_PASSPHRASE:-}" \
      --local-user "$SIGN_KEY" \
      --armor --detach-sign "$f"
  echo "  [ok]   $(basename "$f") -> $(basename "$f").asc"
}

# 1. All .deb packages
find "$DIR" -name '*.deb' -print0 | while IFS= read -r -d '' deb; do
  sign "$deb"
done

# 2. The ISO
find "$DIR" -name '*.iso' -print0 | while IFS= read -r -d '' iso; do
  sign "$iso"
done

# 3. SHA256SUMS (so users can verify the checksums themselves)
if [ -f "$DIR/SHA256SUMS" ]; then
  # Re-generate the SHA256SUMS to include the new .asc files
  ( cd "$DIR" && find . -maxdepth 1 -type f \( -name '*.deb' -o -name '*.iso' -o -name 'SHA256SUMS' \) -exec sha256sum {} \; > SHA256SUMS.new && mv SHA256SUMS.new SHA256SUMS )
  sign "$DIR/SHA256SUMS"
fi

# 4. Packages index (if a zork-repo/ exists)
if [ -d "$ROOT/zork-repo" ]; then
  ( cd "$ROOT/zork-repo" && find . -name 'Packages' -exec sign {} \; )
fi

echo "==> All artifacts signed."
echo ""
echo "Public key (import on the consumer side):"
echo "  gpg --import $ROOT/gpg/zork-release.gpg"
echo "Verify:"
echo "  gpg --verify <file>.asc <file>"
