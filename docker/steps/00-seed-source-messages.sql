-- Step 00: the messages to relay (what nclh-add-on-aggregator and the CMS producers send), in a utf8mb4 staging table.
-- CMS messages: no 4-byte characters (their symbols such as ™ and ® are 3 bytes).
-- Salsify messages: fr-CA text, some with the 4-byte sign U+1F16A, as in the real Packages & Gifts data.
CREATE TABLE source_message (
    id INT PRIMARY KEY,
    source VARCHAR(10) NOT NULL,
    topic VARCHAR(255) NOT NULL,
    body MEDIUMTEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL
);
INSERT INTO source_message VALUES
 (1, 'cms', 'DIGI.NCL.SHORE-QA1.CMS-AmenityContent', '{"code":"MSB01","title":"More At Sea™ Beverage Package","category":"Beverage Packages"}'),
 (2, 'cms', 'DIGI.NCL.SHORE-QA1.CMS-AmenityContent', '{"code":"CH150","title":"More At Sea™ Wi-Fi Package: 150 mins","category":"Internet Packages"}'),
 (3, 'cms', 'DIGI.NCL.SHORE-QA1.CMS-AmenityContent', '{"code":"3DIN","title":"More At Sea® Specialty Dining: 3 Meals","category":"Dining Packages"}'),
 (4, 'cms', 'DIGI.NCL.SHORE-QA1.CMS-DiningContent',  '{"name":"Le Bistro","description":"Cuisine française – crème brûlée"}'),
 (5, 'salsify', 'DIGI.NCL.SHORE-QA1-PACKAGE-GIFT-V2-AGG.RefreshNotification', '{"entityId":"MORE_AT_SEA.MSB01","eventType":"STORE","payload":{"fr-CA":"Forfait boissons More At Sea™"}}'),
 (6, 'salsify', 'DIGI.NCL.SHORE-QA1-PACKAGE-GIFT-V2-AGG.RefreshNotification', '{"entityId":"3_MEAL_SPECIALTY.3DIN","eventType":"STORE","payload":{"fr-CA":"Forfait repas de spécialité : 3 repas"}}'),
 (7, 'salsify', 'DIGI.NCL.SHORE-QA1-PACKAGE-GIFT-V2-AGG.RefreshNotification', '{"entityId":"INTERNET_PACKAGE_100.CHI100","eventType":"STORE","payload":{"fr-CA":"Chaque réservation Free at Sea🅪 comprend des minutes Wi-Fi"}}'),
 (8, 'salsify', 'DIGI.NCL.SHORE-QA1-PACKAGE-GIFT-V2-AGG.RefreshNotification', '{"entityId":"FREE_AT_SEA.HSBVSXIN","eventType":"STORE","payload":{"fr-CA":"Free at Sea Plus🅪","en-US":"Free at Sea Plus™"}}'),
 (9, 'salsify', 'DIGI.NCL.SHORE-QA1-PACKAGE-GIFT-V2-AGG.RefreshNotification', '{"entityId":"FAS_UNLIMITED_OPEN_BAR","eventType":"STORE","payload":{"fr-CA":"Forfait Bar ouvert à volonté Free At Sea🅪 (21 ans et plus)"}}');
SELECT source, COUNT(*) AS messages,
       SUM(LENGTH(body) <> LENGTH(CONVERT(body USING utf8mb3))) AS with_4byte_char
FROM source_message GROUP BY source;
