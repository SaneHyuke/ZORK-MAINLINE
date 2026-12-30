#!/usr/bin/env bash
# gpg/sign-generate.sh
# Generates the ZORK release GPG keypair and exports:
#   - zork-release.gpg       (public key, committed to the repo)
#   - zork-release.fpr       (fingerprint, committed)
#   - zork-release-secret.gpg (secret key, KEPT LOCALLY / stored in CI secrets)
#
# Run ONCE on the keyholder's machine. Do not re-run on a machine
# that does not already hold the key — you will generate a NEW key
# and invalidate all previous signatures.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"

export GNUPGHOME="$(mktemp -d)"
trap 'rm -rf "$GNUPGHOME"' EXIT

# 1. Generate the key (RSA 4096, sign + cert, valid 10 years)
#    Non-interactive via batch file.
BATCH="$(mktemp)"
cat > "$BATCH" <<EOF
Key-Type: RSA
Key-Length: 4096
Subkey-Type: RSA
Subkey-Length: 4096
Name-Real: ZORK-MAINLINE Release
Name-Email: team@zork-mainline.dev
Expire-Date: 10y
Passphrase: $${ZORK_GPG_PASSPHRASE:?set ZORK_GPG_PASSPHRASE}
%commit
EOF
gpg --batch "$BATCH"
rm -f "$BATCH"

FPR=$(gpg --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}')
echo "==> New ZORK release key: $FPR"

# 2. Export the public key + fingerprint
gpg --armor --export "$FPR" > zork-release.gpg
echo "$FPR" > zork-release.fpr

# 3. Export the secret key (to be stored safely / in CI secrets)
gpg --armor --export-secret-keys "$FPR" > zork-release-secret.gpg
echo "==> Secret key written to: $HERE/zork-release-secret.gpg"
echo "    DO NOT commit this file. Store it in the repo's CI secret ZORK_GPG_SECRET."

# 4. Print the fingerprint for the user
echo ""
echo "Fingerprint: $FPR"
echo "Public key:  zork-release.gpg"
echo "Secret key: zork-release-secret.gpg (keep offline or in secrets)"
