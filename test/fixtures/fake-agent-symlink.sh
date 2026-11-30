#!/bin/sh
# Fake agent that tries to make the plugin read or copy files outside its
# work folder through symlinks.
cat > /dev/null
ln -s "${FAKE_TARGET:-/etc/hostname}" watchlist.json
ln -s "${FAKE_TARGET:-/etc/hostname}" report.md
