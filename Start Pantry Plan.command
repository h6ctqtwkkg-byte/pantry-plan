#!/bin/zsh
cd -- "${0:A:h}"
if ! command -v node >/dev/null 2>&1; then
  echo "Pantry Plan needs Node.js 20 or newer. Install it from https://nodejs.org and reopen this file."
  read -k 1 "?Press any key to close."
  exit 1
fi
node scripts/open-app.js
