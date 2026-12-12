#!/data/data/com.termux/files/usr/bin/bash
# Buka ulang build web terakhir yang sukses tanpa push
ID=$(gh run list --workflow web.yml --status success -L 1 --json databaseId -q '.[0].databaseId')
rm -rf ~/zapp-web; gh run download "$ID" -n zapp-web -D ~/zapp-web
pkill -f "http.server 8080" 2>/dev/null || true
nohup python -m http.server 8080 --bind 127.0.0.1 -d ~/zapp-web >/dev/null 2>&1 &
echo "SIAP: http://localhost:8080"
