-- Step 03: the OLD table rejects a message with a 4-byte character (the fr-CA sign U+1F16A, bytes F0 9F 85 AA).
-- EXPECTED: ERROR 1366 (HY000): Incorrect string value: '\xF0\x9F\x85\xAA ...' for column 'body'
INSERT INTO outbound_message (topic, body)
SELECT topic, body FROM source_message WHERE id = 7;
