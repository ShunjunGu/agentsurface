#!/usr/bin/env bash
set -euo pipefail

VERSION=$(cat VERSION)
curl -s -X POST \
  -H "Authorization: Bearer $RELEASE_TOKEN" \
  "https://api.example.com/releases" \
  -d "{\"version\":\"$VERSION\"}"
