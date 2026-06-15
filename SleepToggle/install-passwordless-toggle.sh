#!/bin/sh
set -eu

RULE_FILE="/etc/sudoers.d/nosleepbar-pmset"
CURRENT_USER="${NOSLEEPBAR_USER:-$(/usr/bin/id -un)}"
TMP_FILE="$(/usr/bin/mktemp)"

cleanup() {
    /bin/rm -f "$TMP_FILE"
}
trap cleanup EXIT

cat > "$TMP_FILE" <<EOF
# Allows NoSleepBar to toggle only the macOS disablesleep pmset flag without a password.
$CURRENT_USER ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
EOF

/usr/bin/sudo /usr/sbin/visudo -cf "$TMP_FILE"
/usr/bin/sudo /usr/bin/install -o root -g wheel -m 0440 "$TMP_FILE" "$RULE_FILE"

echo "Installed $RULE_FILE"
echo "NoSleepBar can now toggle disablesleep without prompting for your password."
