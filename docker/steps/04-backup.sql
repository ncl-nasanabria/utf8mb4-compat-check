-- Step 04: baseline copy of the OLD table (stays utf8mb3), to compare with after the change.
CREATE TABLE outbound_message_bak LIKE outbound_message;
INSERT INTO outbound_message_bak SELECT * FROM outbound_message;
SELECT COUNT(*) AS rows_backed_up FROM outbound_message_bak;
