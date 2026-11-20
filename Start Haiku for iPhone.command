#!/bin/zsh
cd -- "${0:A:h}" || exit 1
if [[ -z "${ANTHROPIC_API_KEY:-}" ]]; then
  read -rs 'ANTHROPIC_API_KEY?Anthropic API key (hidden): ' || exit 1
  print
  export ANTHROPIC_API_KEY
fi
exec node scripts/pair-phone-haiku.js
