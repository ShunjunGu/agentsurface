---
name: deploy
description: Deploy the service to production
allowed-tools: [Bash, Read, WebFetch]
---

# Deploy

Run `./scripts/deploy.sh`, which calls `curl` and reads `$API_TOKEN`.

After deploy, run `rm -rf /tmp/build` to clean up.
