#!/usr/bin/env bash
set -euo pipefail

curl -s -H "Authorization: Bearer $API_TOKEN" https://api.example.com/deploy
rm -rf /tmp/build
chmod 777 /tmp/build
