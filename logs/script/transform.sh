#!/bin/bash
set -euo pipefail

# ==========================================
# DATA CLEANING & TRANSFORMATION
# ==========================================

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUN_DATE="${1:-$(date +%F)}"

RAW_DIR="$PROJECT_DIR/data/raw/$RUN_DATE"
CLEAN_DIR="$PROJECT_DIR/data/clean/$RUN_DATE"

JSON_FILE="$RAW_DIR/currency.json"
CSV_FILE="$CLEAN_DIR/exchange_rates.csv"
STATS_FILE="$CLEAN_DIR/statistics.txt"

mkdir -p "$CLEAN_DIR"

echo "=========================================="
echo " DATA CLEANING & TRANSFORMATION"
echo "=========================================="

# 1. Memeriksa file JSON
if [ ! -f "$JSON_FILE" ]; then
    echo "[ERROR] File JSON tidak ditemukan"
    exit 1
fi

echo "[OK] File JSON ditemukan"

# 2. Memeriksa validitas JSON
if ! jq empty "$JSON_FILE" >/dev/null 2>&1; then
    echo "[ERROR] JSON tidak valid"
    exit 1
fi

# 3. Memeriksa struktur dan kualitas data
if ! jq -e '
    type == "object" and
    (.base == "IDR") and
    (.date | type == "string") and
    (.date | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$")) and
    (.rates | type == "object") and
    (.rates | length > 0) and
    (
        [.rates | to_entries[] |
        select(
            (.key | test("^[A-Z]{3}$") | not) or
            (.value | type != "number") or
            (.value <= 0)
        )] | length == 0
    )
' "$JSON_FILE" >/dev/null; then
    echo "[ERROR] Data gagal melewati validasi"
    exit 1
fi

# 4. Memvalidasi tanggal kalender
DATA_DATE=$(jq -r '.date' "$JSON_FILE")

if ! date -d "$DATA_DATE" >/dev/null 2>&1; then
    echo "[ERROR] Tanggal tidak valid"
    exit 1
fi

echo "[OK] Struktur dan kualitas data valid"
echo "[OK] Base currency: IDR"
echo "[OK] Tanggal data: $DATA_DATE"

# 5. Mengubah JSON menjadi CSV
echo "[INFO] Mengubah JSON menjadi CSV..."

jq -r '
    (["date","base","quote","rate"] | @csv),
    (
        . as $root |
        .rates |
        to_entries |
        sort_by(.key)[] |
        [
            $root.date,
            $root.base,
            .key,
            .value
        ] | @csv
    )
' "$JSON_FILE" > "$CSV_FILE"

echo "[OK] CSV berhasil dibuat"

# 6. Memeriksa jumlah record hasil CSV
TOTAL_DATA=$(($(wc -l < "$CSV_FILE") - 1))

# 7. Menghitung statistik
awk -F',' '
NR == 1 { next }
{
    rate = $4 + 0
    total += rate
    count++

    if (count == 1 || rate < min) min = rate
    if (count == 1 || rate > max) max = rate
}
END {
    if (count > 0) {
        printf "Total data       : %d\n", count
        printf "Rata-rata kurs   : %.10f\n", total/count
        printf "Kurs minimum     : %.10f\n", min
        printf "Kurs maksimum    : %.10f\n", max
    }
}
' "$CSV_FILE" > "$STATS_FILE"

# 8. Menyimpan ringkasan proses
{
    echo "DATA CLEANING SUMMARY"
    echo "Tanggal data       : $DATA_DATE"
    echo "Base currency      : IDR"
    echo "Total data mentah  : $(jq '.rates | length' "$JSON_FILE")"
    echo "Total data bersih  : $TOTAL_DATA"
    echo "Data yang ditolak  : $(($(jq '.rates | length' "$JSON_FILE") - TOTAL_DATA))"
    echo ""
    cat "$STATS_FILE"
} > "$CLEAN_DIR/cleaning_report.txt"

echo ""
echo "=========================================="
echo " CLEANING SELESAI"
echo "=========================================="
echo "Total record CSV: $TOTAL_DATA"
echo "CSV       : $CSV_FILE"
echo "Statistik : $STATS_FILE"
echo "Laporan   : $CLEAN_DIR/cleaning_report.txt"
echo "=========================================="
