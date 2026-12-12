#!/bin/bash

set -euo pipefail

# Menentukan direktori proyek
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Waktu pengambilan data
DATE="${1:-$(date +%F)}"

# Menentukan folder penyimpanan
RAW_DIR="$PROJECT_DIR/data/raw/$DATE"

mkdir -p "$RAW_DIR"

# Konfigurasi API
API_URL="https://open-rates.currencyfreaks.com/rates?base=IDR"

OUTPUT="$RAW_DIR/kurs_raw.json"

echo "=================================="
echo "DATA INGESTION"
echo "Tanggal: $DATE"
echo "=================================="

# 1. Cek konektivitas menggunakan ping
if ping -c 5 -W 8 open-rates.currencyfreaks.com >/dev/null 2>&1; then
    echo "[OK] Koneksi jaringan tersedia"
else
    echo "[WARNING] Ping gagal"
fi

# 2. Cek port HTTPS
if ! nc -z -w 5 open-rates.currencyfreaks.com 443; then
    echo "[ERROR] Port HTTPS tidak dapat diakses"
    exit 1
else
    echo "[OK] Port tersedia"
fi

# 3. Mengambil data dari API
echo "[INFO] Mengambil data currency..."

curl --fail --location --silent --show-error \
     --retry 3 \
     --max-time 60 \
     "$API_URL" \
     -o "$OUTPUT"

# 4. Memvalidasi JSON
if ! jq -e 'type == "array"' "$OUTPUT" >/dev/null; then
    echo "[ERROR] Format JSON tidak valid"
    exit 1
fi

echo "[OK] Data berhasil diambil"

# 5. Menampilkan jumlah data
TOTAL=$(jq 'length' "$OUTPUT")

echo "Jumlah record: $TOTAL"

# 6. Mengambil access log Apache
APACHE_LOG="/var/log/apache2/access.log"

if [ -r "$APACHE_LOG" ]; then
    cp "$APACHE_LOG" "$RAW_DIR/access.log"
    echo "[OK] Access log berhasil disimpan"
else
    echo "[WARNING] Access log belum tersedia atau tidak dapat dibaca"
fi

echo "Data tersimpan di: $RAW_DIR"
