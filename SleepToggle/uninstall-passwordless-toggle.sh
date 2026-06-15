#!/bin/sh
set -eu

RULE_FILE="/etc/sudoers.d/nosleepbar-pmset"

if [ -e "$RULE_FILE" ]; then
    /usr/bin/sudo /bin/rm "$RULE_FILE"
    echo "Removed $RULE_FILE"
else
    echo "$RULE_FILE is not installed"
fi
