-- Step 02: the relay stores every message without a 4-byte character in the OLD table (utf8mb3). All succeed.
-- (A 4-byte character is detected because converting to utf8mb3 turns its 4 bytes into '?', 1 byte.)
INSERT INTO outbound_message (topic, body)
SELECT topic, body FROM source_message
WHERE LENGTH(body) = LENGTH(CONVERT(body USING utf8mb3)) ORDER BY id;
SELECT offset, topic, body FROM outbound_message ORDER BY offset;
