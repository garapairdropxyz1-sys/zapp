#!/data/data/com.termux/files/usr/bin/bash
# Unduh hasil web dari build terbaru yang sukses, lalu buka di localhost
set -e
cd "$(dirname "$0")"
ID=$(gh run list --status success -L 1 --json databaseId -q '.[0].databaseId')
rm -rf ~/zapp-web
gh run download "$ID" -n zapp-web -D ~/zapp-web
echo "Buka http://localhost:8080 (Ctrl+C untuk berhenti)"
python -m http.server 8080 --bind 127.0.0.1 -d ~/zapp-web
