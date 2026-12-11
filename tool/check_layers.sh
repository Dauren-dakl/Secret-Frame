#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
bad_http=$(grep -rl 'package:http/' lib/ | grep -vE '^lib/core/api/|_repository\.dart$' || true)
bad_ui=$(grep -rl 'package:flutter/material' lib/ | grep -E '_model\.dart$|_repository\.dart$|^lib/core/api/' || true)
for paths in "$bad_http" "$bad_ui"; do
 if [ -n "$paths" ]; then echo "$paths"; fi
done
[ -z "$bad_http$bad_ui" ]
