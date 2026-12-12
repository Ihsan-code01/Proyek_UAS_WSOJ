#!/bin/bash
set -euo pipefail

# ==========================================
# DATA INSPECTION (Baca Data)
# ==========================================

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUN_DATE="${1:-$(date +%F)}"

RAW_DIR="$PROJECT_DIR/data/raw/$RUN_DATE"
JSON_FILE="$RAW_DIR/currency.json"

REPORT_DIR="$PROJECT_DIR/data/inspection/$RUN_DATE"
REPORT_FILE="$REPORT_DIR/inspection_report.txt"

mkdir -p "$REPORT_DIR"

# Menampilkan hasil ke terminal sekaligus menyimpan laporan
exec > >(tee "$REPORT_FILE") 2>&1

echo "=========================================="
echo "       DATA INSPECTION REPORT"
echo "=========================================="
echo "Tanggal pemeriksaan : $(date)"
echo "Tanggal folder      : $RUN_DATE"
echo ""

# 1. Memeriksa keberadaan file
echo "1. FILE INFORMATION"
echo "------------------------------------------"

if [ ! -f "$JSON_FILE" ]; then
    echo "[ERROR] File JSON tidak ditemukan!"
    echo "Lokasi: $JSON_FILE"
    exit 1
fi

echo "Nama file : $(basename "$JSON_FILE")"
echo "Ukuran    : $(du -h "$JSON_FILE" | cut -f1)"
echo "Lokasi    : $JSON_FILE"

# 2. Memeriksa validitas JSON
echo ""
echo "2. JSON VALIDATION"
echo "------------------------------------------"

if ! jq empty "$JSON_FILE" >/dev/null 2>&1; then
    echo "[ERROR] JSON tidak valid!"
    exit 1
fi

echo "[OK] JSON valid"

# 3. Memeriksa struktur JSON
echo ""
echo "3. JSON STRUCTURE"
echo "------------------------------------------"

echo "Tipe data utama:"
jq -r 'type' "$JSON_FILE"

echo ""
echo "Daftar key utama:"
jq -r 'keys[]' "$JSON_FILE"

echo ""
echo "Tipe setiap elemen utama:"
jq -r 'to_entries[] |
       "\(.key) : \(.value | type)"' "$JSON_FILE"

# 4. Informasi umum data
echo ""
echo "4. DATA OVERVIEW"
echo "------------------------------------------"

echo "Tanggal data:"
jq -r '.date // "Tidak tersedia"' "$JSON_FILE"

echo "Base currency:"
jq -r '.base // "Tidak tersedia"' "$JSON_FILE"

echo "Jumlah mata uang:"
jq -r '.rates | length' "$JSON_FILE"

# 5. Menampilkan sampel data
echo ""
echo "5. DATA SAMPLE (10 RECORDS)"
echo "------------------------------------------"

jq -r '
.rates |
to_entries |
.[:10][] |
"\(.key) : \(.value)"
' "$JSON_FILE"

# 6. Memeriksa tipe data nilai kurs
echo ""
echo "6. DATA TYPE CHECK"
echo "------------------------------------------"

jq -r '
.rates |
to_entries |
group_by(.value | type) |
.[] |
"\(.[0].value | type) : \(length) data"
' "$JSON_FILE"

# 7. Memeriksa missing dan invalid values
echo ""
echo "7. DATA QUALITY CHECK"
echo "------------------------------------------"

echo "Missing / null values:"
jq '
[
    .rates | to_entries[] |
    select(.value == null)
] | length
' "$JSON_FILE"

echo ""
echo "Non-numeric values:"
jq '
[
    .rates | to_entries[] |
    select(
        (.value | type) != "number"
    )
] | length
' "$JSON_FILE"

echo ""
echo "Zero or negative values:"
jq '
[
    .rates | to_entries[] |
    select(
        (.value | type) == "number" and
        .value <= 0
    )
] | length
' "$JSON_FILE"

# 8. Memeriksa format kode mata uang
echo ""
echo "8. CURRENCY CODE CHECK"
echo "------------------------------------------"

echo "Kode mata uang dengan format tidak sesuai:"
jq -r '
.rates |
to_entries[] |
select(
    (.key | test("^[A-Z]{3}$")) | not
) |
.key
' "$JSON_FILE"

# Menghitung jumlah kode yang tidak sesuai
INVALID_CODES=$(jq '
[
    .rates | keys[] |
    select(
        (test("^[A-Z]{3}$")) | not
    )
] | length
' "$JSON_FILE")

echo "Jumlah kode tidak sesuai: $INVALID_CODES"

# 9. Statistik nilai kurs
echo ""
echo "9. RATE STATISTICS"
echo "------------------------------------------"

jq '
[
    .rates[] |
    select(
        type == "number" and . > 0
    )
] |
if length > 0 then
    {
        total_valid_data: length,
        minimum: min,
        maximum: max,
        average: (add / length)
    }
else
    "Tidak ada nilai kurs valid"
end
' "$JSON_FILE"

# 10. Kesimpulan awal
echo ""
echo "10. INSPECTION SUMMARY"
echo "------------------------------------------"

TOTAL=$(jq '.rates | length' "$JSON_FILE")

NULL_COUNT=$(jq '
[
    .rates[] |
    select(. == null)
] | length
' "$JSON_FILE")

INVALID_COUNT=$(jq '
[
    .rates[] |
    select(
        (type != "number") or
        (type == "number" and . <= 0)
    )
] | length
' "$JSON_FILE")

echo "Total data          : $TOTAL"
echo "Missing / null      : $NULL_COUNT"
echo "Invalid rate        : $INVALID_COUNT"
echo "Invalid currency    : $INVALID_CODES"

echo ""
echo "=========================================="
echo "DATA INSPECTION SELESAI"
echo "Laporan disimpan di:"
echo "$REPORT_FILE"
echo "=========================================="
