#!/bin/sh
# Fake agent that wraps the JSON in a Markdown fence (contract §6.1: reject).
cat > /dev/null
printf '```json\n{"version":1,"name":"x","items":[]}\n```\n' > watchlist.json
