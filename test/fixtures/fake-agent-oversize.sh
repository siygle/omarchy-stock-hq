#!/bin/sh
# Fake agent that ignores MAX_ITEMS: 201 distinct US-shaped symbols.
cat > /dev/null
{
  printf '{"version":1,"name":"too many","items":['
  i=0
  for a in A B C D E F G H I; do for b in A B C D E F G H I J K L M N O P Q R S T U V W X Y Z; do
    i=$((i + 1)); [ "$i" -gt 201 ] && break 2
    [ "$i" -gt 1 ] && printf ','
    printf '{"symbol":"Q%s%s","market":"US","name":"n","reason":"r","sources":["https://example.com/%s"]}' "$a" "$b" "$i"
  done; done
  printf ']}'
} > watchlist.json
