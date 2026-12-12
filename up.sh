#!/data/data/com.termux/files/usr/bin/bash
# Satu perintah: pasang zip terbaru -> jalankan SQL baru -> push -> tunggu build web -> buka localhost:8080
main() {
  set -e
  cd "$(dirname "$0")"
  Z=$(ls -t ~/storage/downloads/zapp-*.zip 2>/dev/null | head -1 || true)
  if [ -n "$Z" ] && { [ ! -f .last_zip ] || [ "$Z" -nt .last_zip ]; }; then
    echo "Memasang $Z"; unzip -qo "$Z"; touch .last_zip
  fi
  if [ -f ~/.zapp_env ]; then
    touch .sql_done
    for f in supabase/migrations/*.sql; do
      grep -qx "$f" .sql_done && continue
      bash sql.sh "$f"; echo "$f" >> .sql_done
    done
  else
    echo "(Token Supabase belum diset, SQL dilewati. Jalankan: bash setup.sh)"
  fi
  git add -A
  git diff --cached --quiet || git commit -qm "${1:-update}"
  git push -q
  SHA=$(git rev-parse HEAD); ID=""
  for _ in $(seq 1 20); do
    ID=$(gh run list --workflow web.yml --commit "$SHA" -L 1 --json databaseId -q '.[0].databaseId' 2>/dev/null || true)
    [ -n "$ID" ] && break; sleep 3
  done
  [ -n "$ID" ] || { echo "Build tidak ditemukan. Coba: gh workflow run web.yml"; exit 1; }
  if ! gh run watch "$ID" --exit-status --interval 5 >/dev/null; then
    echo "BUILD GAGAL. Kirim teks ini ke Claude:"; gh run view "$ID" --log-failed | tail -n 60; exit 1
  fi
  rm -rf ~/zapp-web; gh run download "$ID" -n zapp-web -D ~/zapp-web
  pkill -f "http.server 8080" 2>/dev/null || true
  nohup python -m http.server 8080 --bind 127.0.0.1 -d ~/zapp-web >/dev/null 2>&1 &
  echo "SIAP: buka http://localhost:8080 lalu tekan Ctrl+Shift+R"
}
main "$@"; exit $?
