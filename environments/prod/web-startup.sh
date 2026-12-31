#!/bin/bash
# Installs nginx with a simple page. Runs at every start, so it must be safe to repeat.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
command -v nginx >/dev/null || { apt-get update -q; apt-get install -yq --no-install-recommends nginx; }
echo '<!doctype html><title>It works</title><h1>Web server created with Terraform</h1>' > /var/www/html/index.html
