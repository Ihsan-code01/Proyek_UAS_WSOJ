#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUN_DATE="${1:-$(date +%F)}"

RAW_DIR="$PROJECT_DIR/data/raw/$RUN_DATE"
OUTPUT="$RAW_DIR/currency.json"

API_URL="https://open-rates.currencyfreaks.com/rates?base=IDR"
DOMAIN="open-rates.currencyfreaks.com"

mkdir -p "$RAW_DIR"

echo "================================"
echo "DATA INGESTION"
echo "Tanggal: $RUN_DATE"
echo "================================"

# 1. Pemeriksaan jaringan
if ping -c 4 -W 8 "$DOMAIN" >/dev/null 2>&1; then
    echo "[OK] Koneksi jaringan tersedia"
else
    echo "[WARNING] Ping gagal, melanjutkan pemeriksaan HTTPS"
fi

# 2. Pemeriksaan akses HTTPS
if ! nc -z -w 5 "$DOMAIN" 443; then
    echo "[ERROR] Server API tidak dapat diakses"
    exit 1
else
    echo "[OK] Port tersedia"
fi

echo "[BERHASIL!] Server API dapat diakses"

# 3. Mengambil data API
echo "[INFO] Mengambil data..."

curl --fail --location --silent --show-error \
     --retry 3 --max-time 60 \
     "$API_URL" -o "$OUTPUT"

# 4. Validasi JSON
if ! jq -e '
    type == "object" and
    (.date | type == "string") and
    (.base | type == "string") and
    (.rates | type == "object") and
    (.rates | length > 0)
' "$OUTPUT" >/dev/null; then
    echo "[ERROR] Struktur JSON tidak sesuai"
    exit 1
fi
echo "[OK] Data berhasil diambil"

echo "EXTRACT SELESAI"
echo "Jumlah mata uang: $(jq '.rates | length' "$OUTPUT")"
echo "Mata uang dasar: $(jq -r '.base' "$OUTPUT")"
echo "Tanggal data: $(jq -r '.date' "$OUTPUT")"

echo "Lokasi file: $OUTPUT"
echo "DATA INGESTION SELESAI"
