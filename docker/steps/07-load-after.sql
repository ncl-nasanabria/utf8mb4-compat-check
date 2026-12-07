-- Step 07: the NEW table stores the messages with a 4-byte character. EXPECTED: all stored, byte-for-byte equal.
INSERT INTO outbound_message (topic, body)
SELECT topic, body FROM source_message
WHERE LENGTH(body) <> LENGTH(CONVERT(body USING utf8mb3)) ORDER BY id;
SELECT COUNT(*) AS with_4byte_char_stored,
       SUM(EXISTS (SELECT 1 FROM source_message s WHERE CAST(s.body AS BINARY) = CAST(o.body AS BINARY))) AS identical_to_source
FROM outbound_message o WHERE LENGTH(o.body) <> LENGTH(CONVERT(o.body USING utf8mb3));
SELECT offset, body FROM outbound_message WHERE LENGTH(body) <> LENGTH(CONVERT(body USING utf8mb3)) ORDER BY offset;
