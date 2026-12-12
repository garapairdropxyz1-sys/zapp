#!/data/data/com.termux/files/usr/bin/bash
# Pakai: bash sql.sh file.sql  -> menjalankan SQL di Supabase tanpa membuka dashboard
[ -f ~/.zapp_env ] && . ~/.zapp_env
[ -n "$SUPABASE_TOKEN" ] || { echo "Belum ada token. Jalankan: bash setup.sh"; exit 1; }
[ -f "$1" ] || { echo "File tidak ada: $1"; exit 1; }
REF=ydadqaqmmdhktbwwizug
OUT=$(jq -Rs '{query: .}' "$1" | curl -sS -X POST \
  "https://api.supabase.com/v1/projects/$REF/database/query" \
  -H "Authorization: Bearer $SUPABASE_TOKEN" -H "Content-Type: application/json" \
  -d @- -w '\n%{http_code}')
CODE=${OUT##*$'\n'}
case "$CODE" in
  2??) echo "OK: $1" ;;
  *) echo "GAGAL ($CODE): $1"; echo "${OUT%$'\n'*}"; exit 1 ;;
esac
