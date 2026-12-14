#!/bin/bash
set -Eeuo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUN_DATE="${1:-$(date +%F)}"

LOG_DIR="$PROJECT_DIR/logs"
LOG_FILE="$LOG_DIR/pipeline.log"

RAW_FILE="$PROJECT_DIR/data/raw/$RUN_DATE/currency.json"
CLEAN_DIR="$PROJECT_DIR/data/clean/$RUN_DATE"
LATEST_DIR="$PROJECT_DIR/data/clean/latest"

mkdir -p "$LOG_DIR"

exec >> "$LOG_FILE" 2>&1

echo ""
echo "========================================"
echo "PIPELINE START: $(date '+%F %T')"
echo "========================================"

# 1. Extract
echo "[1/3] Extracting data..."
bash "$PROJECT_DIR/script/extract.sh" "$RUN_DATE"

# 2. Memastikan JSON tersedia
if [ ! -s "$RAW_FILE" ]; then
    echo "[ERROR] JSON tidak ditemukan atau kosong"
    exit 1
fi

# 3. Transform
echo "[2/3] Transforming data..."
bash "$PROJECT_DIR/script/transform.sh" "$RUN_DATE"

# 4. Memeriksa hasil transformasi
if [ ! -s "$CLEAN_DIR/exchange_rates.csv" ]; then
    echo "[ERROR] CSV tidak tersedia"
    exit 1
fi

if [ ! -s "$CLEAN_DIR/statistics.txt" ]; then
    echo "[ERROR] Statistics tidak tersedia"
    exit 1
fi

# 5. Load ke direktori latest
echo "[3/3] Loading data for dashboard..."

mkdir -p "$LATEST_DIR"

cp "$CLEAN_DIR/exchange_rates.csv" \
   "$LATEST_DIR/exchange_rates.csv.tmp"

mv "$LATEST_DIR/exchange_rates.csv.tmp" \
   "$LATEST_DIR/exchange_rates.csv"

cp "$CLEAN_DIR/statistics.txt" \
   "$LATEST_DIR/statistics.txt"

cp "$CLEAN_DIR/cleaning_report.txt" \
   "$LATEST_DIR/cleaning_report.txt"

echo "[SUCCESS] Pipeline berhasil"
echo "CSV: $LATEST_DIR/exchange_rates.csv"
echo "PIPELINE FINISHED: $(date '+%F %T')"
echo "========================================"

#6. Push tiap update ke github
git add data/clean/latest/
git commit -m "Update exchange rates"
git push -u origin data-engineer
