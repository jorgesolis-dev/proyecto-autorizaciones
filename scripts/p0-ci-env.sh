#!/usr/bin/env bash
set -euo pipefail
[[ "${CI:-}" == true ]] || { echo 'CI only'; exit 1; }
umask 077
cp .env.example .env
chmod 600 .env
sed -i "s/^OIDC_SESSION_KEY=.*/OIDC_SESSION_KEY=$(openssl rand -hex 32)/" .env
sed -i "s/^RECEIPT_KEY=.*/RECEIPT_KEY=$(openssl rand -hex 32)/" .env
