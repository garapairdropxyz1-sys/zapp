#!/data/data/com.termux/files/usr/bin/bash
# Bangun APK (hanya kalau sudah siap dirilis/dites di HP)
cd "$(dirname "$0")"
gh workflow run build.yml && sleep 8
ID=$(gh run list --workflow build.yml -L 1 --json databaseId -q '.[0].databaseId')
if gh run watch "$ID" --exit-status --interval 5 >/dev/null; then
  rm -rf ~/storage/downloads/zapp; gh run download "$ID" -n zapp-apk -D ~/storage/downloads/zapp
  echo "APK ada di Download/zapp/app-release.apk"
else
  echo "BUILD GAGAL. Kirim teks ini ke Claude:"; gh run view "$ID" --log-failed | tail -n 60
fi
