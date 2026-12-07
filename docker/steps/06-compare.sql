-- Step 06: backward compatibility. EXPECTED: same counts, 0 missing, 0 changed, same column NOT NULL and indexes.
SELECT COLUMN_TYPE, CHARACTER_SET_NAME, COLLATION_NAME, IS_NULLABLE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'outbound_message' AND COLUMN_NAME = 'body';
SELECT (SELECT COUNT(*) FROM outbound_message_bak) AS rows_before,
       (SELECT COUNT(*) FROM outbound_message) AS rows_after;
SELECT COUNT(*) AS rows_missing
FROM outbound_message_bak b LEFT JOIN outbound_message t ON t.offset = b.offset
WHERE t.offset IS NULL;
SELECT COUNT(*) AS rows_changed
FROM outbound_message_bak b JOIN outbound_message t ON t.offset = b.offset
WHERE CAST(t.body AS BINARY) <> CAST(b.body AS BINARY)
   OR CHAR_LENGTH(t.body) <> CHAR_LENGTH(b.body)
   OR t.topic <> b.topic OR t.received_at <> b.received_at;
SELECT INDEX_NAME, SEQ_IN_INDEX, COLUMN_NAME
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'outbound_message'
ORDER BY INDEX_NAME, SEQ_IN_INDEX;
