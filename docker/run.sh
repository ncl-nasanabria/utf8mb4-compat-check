#!/bin/bash
#
# Backward compatibility evidence for homing-pigeon-shore database/004, on a THROWAWAY MySQL 8.4 in Docker.
#
#   ./run.sh <path to the homing-pigeon-shore repository>
#
# Steps (each prints its output; step 03 is EXPECTED to fail with ERROR 1366):
#   00  seed the messages to relay (CMS and Salsify, some with the 4-byte fr-CA sign U+1F16A)
#   01  OLD table: the repo's database/001 + database/003 (body MEDIUMTEXT utf8 = utf8mb3)
#   02  store every message without a 4-byte character            -> all stored
#   03  store a message with a 4-byte character                   -> ERROR 1366 (the QA1 failure)
#   04  backup copy of the OLD table (baseline)
#   05  the repo's database/004 (body -> utf8mb4)
#   06  compare with the backup                                   -> 0 missing, 0 changed, same indexes
#   07  store the messages with a 4-byte character                -> all stored, byte-for-byte equal
#
# The container is started and removed by this script; no real database is involved.
# Needs Docker and the mysql client (set MYSQL_BIN if `mysql` is not on the PATH).

set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="${1:?usage: ./run.sh <path to the homing-pigeon-shore repository>}"
MYSQL_BIN="${MYSQL_BIN:-mysql}"
IMAGE="${IMAGE:-mysql:8.4}"
PORT="${PORT:-33308}"
NAME="hp-alter-steps"
DB="ncl_homing_pigeon_shore_evidence"
export MYSQL_PWD="$(openssl rand -hex 12)"

for f in 001-create-outbound-message-table.sql 003-add-index-outbound-message-table.sql 004-alter-outbound-message-body-utf8mb4.sql; do
  [ -f "$REPO/database/$f" ] || { echo "Missing $REPO/database/$f"; exit 1; }
done

cleanup() { docker rm -f "$NAME" >/dev/null 2>&1; }
trap cleanup EXIT
cleanup
echo "Starting $IMAGE ($NAME) on 127.0.0.1:$PORT ..."
docker run -d --name "$NAME" -p "127.0.0.1:$PORT:3306" -e MYSQL_ROOT_PASSWORD="$MYSQL_PWD" "$IMAGE" >/dev/null || exit 1
for _ in $(seq 1 90); do
  "$MYSQL_BIN" -h 127.0.0.1 -P "$PORT" -u root -e 'SELECT 1' >/dev/null 2>&1 && break
  sleep 2
done

sql() {  # sql <title> <file>
  echo
  echo "=== $1"
  "$MYSQL_BIN" -h 127.0.0.1 -P "$PORT" -u root --default-character-set=utf8mb4 --force -t "$DB" < "$2" 2>&1 \
    | grep -v -i 'warning'
}

"$MYSQL_BIN" -h 127.0.0.1 -P "$PORT" -u root -e \
  "CREATE DATABASE $DB; SELECT VERSION() AS mysql_version, @@sql_mode AS sql_mode;" -t 2>&1 | grep -v -i warning

sql "00  seed the messages to relay"                        "$HERE/steps/00-seed-source-messages.sql"
cat "$REPO/database/001-create-outbound-message-table.sql" <(echo ";") \
    "$REPO/database/003-add-index-outbound-message-table.sql" > /tmp/$NAME-01.sql
sql "01  OLD table: repo database/001 + 003 (utf8mb3)"       /tmp/$NAME-01.sql
echo "SELECT COLUMN_TYPE, CHARACTER_SET_NAME, COLLATION_NAME, IS_NULLABLE FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'outbound_message' AND COLUMN_NAME = 'body';" > /tmp/$NAME-01b.sql
sql "01  OLD table: body column"                             /tmp/$NAME-01b.sql
sql "02  store messages without a 4-byte character (EXPECTED: all stored)" "$HERE/steps/02-load-before.sql"
sql "03  store a message with a 4-byte character (EXPECTED: ERROR 1366)"   "$HERE/steps/03-error-before.sql"
sql "04  backup copy of the OLD table"                       "$HERE/steps/04-backup.sql"
sql "05  repo database/004 (body -> utf8mb4)"                "$REPO/database/004-alter-outbound-message-body-utf8mb4.sql"
sql "06  compare with the backup (EXPECTED: 0 missing, 0 changed)" "$HERE/steps/06-compare.sql"
sql "07  store the messages with a 4-byte character (EXPECTED: all stored, identical)" "$HERE/steps/07-load-after.sql"
rm -f /tmp/$NAME-01.sql /tmp/$NAME-01b.sql
echo
echo "Done. The container is removed."
