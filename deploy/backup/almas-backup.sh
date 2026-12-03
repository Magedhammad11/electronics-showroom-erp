#!/usr/bin/env bash
# Nightly backup of the ALMAS database and uploaded files, with 14-day rotation.
# Install:  sudo install -m 750 almas-backup.sh /usr/local/bin/almas-backup
# Cron:     30 2 * * * /usr/local/bin/almas-backup >> /var/log/almas-backup.log 2>&1
# DB credentials come from /root/.my.cnf ([mysqldump] user=... password=...), never from this file.
set -euo pipefail

APP_DIR=/var/www/almas/backend
DEST=/var/backups/almas
DB_NAME=almas
KEEP_DAYS=14
STAMP=$(date +%Y%m%d-%H%M%S)

mkdir -p "$DEST/db" "$DEST/files"
chmod 700 "$DEST"

# Consistent InnoDB snapshot without locking the tables.
mysqldump --single-transaction --quick --routines --triggers --default-character-set=utf8mb4 "$DB_NAME" \
  | gzip -9 > "$DEST/db/almas-$STAMP.sql.gz"

# Product images (public disk) + delivery proofs (private disk).
tar -czf "$DEST/files/storage-$STAMP.tar.gz" -C "$APP_DIR/storage/app" public private 2>/dev/null \
  || tar -czf "$DEST/files/storage-$STAMP.tar.gz" -C "$APP_DIR/storage/app" .

find "$DEST/db" -name '*.sql.gz' -mtime +$KEEP_DAYS -delete
find "$DEST/files" -name '*.tar.gz' -mtime +$KEEP_DAYS -delete

# Optional off-site copy (configure rclone first):  rclone copy "$DEST" remote:almas-backups
echo "[$STAMP] backup ok"
