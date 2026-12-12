#!/data/data/com.termux/files/usr/bin/bash
# Sekali saja: pasang alat dan simpan token Supabase (agar SQL bisa dijalankan dari Termux)
pkg install -y jq curl python git gh
echo
echo "Buat token di: supabase.com/dashboard/account/tokens (beri masa berlaku pendek, izin database_write)."
read -rsp "Tempel token (tidak tampil): " T; echo
printf 'SUPABASE_TOKEN=%s\n' "$T" > ~/.zapp_env
chmod 600 ~/.zapp_env
echo "Tersimpan di ~/.zapp_env. Jangan dibagikan ke siapa pun."
