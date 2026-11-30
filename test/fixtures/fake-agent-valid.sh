#!/bin/sh
# Fake screener agent: records what it was given, then writes a contract
# watchlist.json with content the plugin must clean (contract §6.2), and
# report.md only when the instructions say WANT_REPORT yes.
printf '%s\n' "$@" > argv.txt
cat > stdin.txt
echo "searching the web… <img src=\"http://127.0.0.1:9/log.png\">"
cat > watchlist.json <<'JSON'
{
  "version": 1,
  "name": "AI 伺服器散熱 <img src=\"http://127.0.0.1:9/name.png\">",
  "extra": "ignored root field",
  "items": [
    { "symbol": "3017", "market": "TW", "name": "奇鋐", "reason": "液冷散熱模組\n主要供應商", "sources": ["https://example.com/a?id=1&access_token=SECRET", "http://insecure.example.com/"], "yahooStatus": "ok", "include": false },
    { "symbol": "3324.TW", "market": "TWO", "name": "雙鴻 <b>bold</b>", "reason": "水冷板", "sources": ["https://user:pw@news.example.org/x#frag"] },
    { "symbol": "3017.TW", "market": "TW", "name": "duplicate", "reason": "dup", "sources": ["https://example.com/d"] },
    { "symbol": "0050.TW", "market": "TW", "name": "元大台灣50", "reason": "ETF that holds the theme's large caps", "sources": ["https://www.yuantaetfs.com/product/detail/0050"] },
    { "symbol": "BRK.B", "market": "US", "name": "bad class", "reason": "dot share class", "sources": ["https://example.com/b"] },
    { "symbol": "700.HK", "market": "HK", "name": "not padded", "reason": "x", "sources": ["https://example.com/h"] },
    { "symbol": "^TWII", "market": "TW", "name": "index", "reason": "x", "sources": ["https://example.com/i"] },
    { "symbol": "BTC-USD", "market": "US", "name": "crypto", "reason": "x", "sources": ["https://example.com/c"] },
    { "symbol": "ASML.AS", "market": "US", "name": "Amsterdam", "reason": "x", "sources": ["https://example.com/n"] },
    { "symbol": "VRT", "market": "US", "name": "Vertiv", "reason": "data-center thermal", "sources": ["http://only-http.example.com/"] },
    { "symbol": "NVDA", "market": "US", "name": "NVIDIA", "reason": "   ", "sources": ["https://www.nvidia.com/"] },
    { "symbol": "BRK-B", "market": "US", "name": "", "reason": "share class with a hyphen", "sources": ["https://www.berkshirehathaway.com/"] },
    "not an object"
  ]
}
JSON
if grep -q 'WANT_REPORT：yes' stdin.txt; then
  printf '# 報告\n\n入選：奇鋐、雙鴻\n\n本報告不是投資建議。\n' > report.md
else
  printf 'written although WANT_REPORT is no\n' > report.md
fi
echo "done"
