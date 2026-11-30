#!/bin/sh
# Fake agent whose result file is not JSON (a CLI that wrote its log there).
cat > /dev/null
echo "thinking…"
printf 'Here is your list: {"version": 1, "items": [' > watchlist.json
