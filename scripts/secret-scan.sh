#!/usr/bin/env bash
# Run from the root of the repo being checked. Fails when a tracked file holds
# something that looks like a live key or a private key.
#
# Each literal below is broken with a one-character class so the pattern does
# not match this file. Without that the scan flags itself on every run. The
# classes change nothing about what is detected — a regex character class
# matches the single character inside it — so real Stripe live keys, Google
# API keys, PEM private keys and service-account JSON are all still caught.
# Keep those literals out of the comments here for the same reason.
#
# Allow list: a project may commit `.secret-scan-allow` at its root, one exact
# value per line (# starts a comment). A match is ignored only when its line
# contains one of those exact values. Meant for keys that are public by design,
# such as the Firebase web API key that every visitor's browser receives.
# Entries shorter than 30 characters are ignored so a fragment such as the key
# prefix can never switch the scan off. The allow file itself is not scanned.
ALLOW_FILE=.secret-scan-allow
PATTERN='(sk[_]live[_]|AI[z]a[0-9A-Za-z_-]{20,}|-----BEGIN (RSA )?PRIVATE[ ]KEY-----|"type": "service[_]account")'

matches=$(git grep -nIE "$PATTERN" -- ':!*.example' ':!**/*.md' ":!$ALLOW_FILE")

if [ -n "$matches" ] && [ -f "$ALLOW_FILE" ]; then
  allowed=$(sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e 's/^[[:space:]]*//' "$ALLOW_FILE" | awk 'length($0) >= 30')
  short=$(sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e 's/^[[:space:]]*//' "$ALLOW_FILE" | awk 'length($0) > 0 && length($0) < 30' | wc -l | tr -d ' ')
  if [ "$short" != "0" ]; then
    echo "::warning::$short entr(y/ies) in $ALLOW_FILE ignored: shorter than 30 characters"
  fi
  if [ -n "$allowed" ]; then
    matches=$(printf '%s\n' "$matches" | grep -vF -- "$allowed" || true)
  fi
fi

if [ -n "$matches" ]; then
  printf '%s\n' "$matches"
  echo "::error::Possible secret found in tracked files"
  exit 1
fi
echo "No secrets found in tracked files"
