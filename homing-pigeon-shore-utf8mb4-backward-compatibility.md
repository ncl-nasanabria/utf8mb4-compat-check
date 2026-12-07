# homing-pigeon-shore `database/004`: backward compatibility evidence

**Change** ([nclh-dex/homing-pigeon-shore#8](https://github.com/nclh-dex/homing-pigeon-shore/pull/8), `database/004-alter-outbound-message-body-utf8mb4.sql`):

```sql
ALTER TABLE outbound_message
  MODIFY body MEDIUMTEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL;
```

**Repository:** [ncl-nasanabria/utf8mb4-compat-check](https://github.com/ncl-nasanabria/utf8mb4-compat-check) (this report and the reproducible test).

**Conclusion:** existing messages are unchanged byte for byte, and messages that were rejected before are now stored. No application change or restart is needed (`homing-pigeon-shore` stays `0.1.17`).

## 1. The problem

`database/001` creates `outbound_message` as `utf8` (= `utf8mb3`): at most 3 bytes per character.

| Example | Character | Bytes | `utf8mb3` | `utf8mb4` |
|---|---|---|---|---|
| `Hawaï` | `ï` | `C3 AF` | stored | stored |
| `Free at Sea Plus™` | `™` | `E2 84 A2` | stored | stored |
| `Free at Sea Plus🅪` | `🅪` (U+1F16A) | `F0 9F 85 AA` | **rejected** | stored |

A message with a 4-byte character is refused with `ERROR 1366 (HY000): Incorrect string value: '\xF0\x9F\x85\xAA c...' for column 'body'`. That message is never relayed to the ships; the relay continues with the next one. In QA1 this dropped 134 of 603 Packages & Gifts records (their fr-CA text contains 🅪). CMS content never hit it: it has no 4-byte characters.

## 2. How the test works

- A **throwaway MySQL 8.4** container (QA1's RDS runs 8.4), default strict `sql_mode`, started and removed by the script. No real database is involved.
- The table is built and changed with the **repository's own files**: `database/001` + `003` (old table) and `database/004` (the change).
- The messages are inserted the way the relay does: a `utf8mb4` connection, one message per `INSERT`.
- A **baseline copy** of the old table is taken before the change and compared with the table after it.

Run it from a clone of this evidence repository, passing a checkout of `homing-pigeon-shore`:

```bash
git clone git@github.com:ncl-nasanabria/utf8mb4-compat-check.git
cd utf8mb4-compat-check/docker
./run.sh <path to the homing-pigeon-shore repository>
```

Set `MYSQL_BIN` if the `mysql` client is not on the `PATH`. Needs Docker.

## 3. Steps, verification and output (run on 2026-12-07)

**Server**

```
| mysql_version | sql_mode                                                                                                              |
| 8.4.13        | ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION |
```

### Step 00: messages to relay (`steps/00-seed-source-messages.sql`)

Nine messages: four CMS messages and five Salsify Packages & Gifts messages, three of them with the fr-CA sign 🅪.

```
| source  | messages | with_4byte_char |
| cms     |        4 |               0 |
| salsify |        5 |               3 |
```

### Step 01: the old table (repository `database/001` + `003`)

**Verification:** the `body` column is the one in production before the change.

```
| COLUMN_TYPE | CHARACTER_SET_NAME | COLLATION_NAME     | IS_NULLABLE |
| mediumtext  | utf8mb3            | utf8mb3_general_ci | NO          |
```

### Step 02: store the messages without a 4-byte character (`steps/02-load-before.sql`)

**Verification:** all six are stored, including text with `™`, `®` and accents. ✅

```
| offset | topic                                                      | body                                                                                                                 |
|      1 | DIGI.NCL.SHORE-QA1.CMS-AmenityContent                      | {"code":"MSB01","title":"More At Sea™ Beverage Package","category":"Beverage Packages"}                              |
|      2 | DIGI.NCL.SHORE-QA1.CMS-AmenityContent                      | {"code":"CH150","title":"More At Sea™ Wi-Fi Package: 150 mins","category":"Internet Packages"}                       |
|      3 | DIGI.NCL.SHORE-QA1.CMS-AmenityContent                      | {"code":"3DIN","title":"More At Sea® Specialty Dining: 3 Meals","category":"Dining Packages"}                        |
|      4 | DIGI.NCL.SHORE-QA1.CMS-DiningContent                       | {"name":"Le Bistro","description":"Cuisine française – crème brûlée"}                                                |
|      5 | DIGI.NCL.SHORE-QA1-PACKAGE-GIFT-V2-AGG.RefreshNotification | {"entityId":"MORE_AT_SEA.MSB01","eventType":"STORE","payload":{"fr-CA":"Forfait boissons More At Sea™"}}             |
|      6 | DIGI.NCL.SHORE-QA1-PACKAGE-GIFT-V2-AGG.RefreshNotification | {"entityId":"3_MEAL_SPECIALTY.3DIN","eventType":"STORE","payload":{"fr-CA":"Forfait repas de spécialité : 3 repas"}} |
```

### Step 03: store a message with 🅪 in the old table (`steps/03-error-before.sql`)

**Verification:** rejected with the same error QA1 logged. ✅ (reproduces the problem)

```
ERROR 1366 (HY000) at line 3: Incorrect string value: '\xF0\x9F\x85\xAA c...' for column 'body' at row 1
```

### Step 04: baseline copy of the old table (`steps/04-backup.sql`)

A copy of the table as it is before the change, to compare with afterwards.

```
| rows_backed_up |
|              6 |
```

### Step 05: the change (repository `database/004`)

The `ALTER` from the pull request, unchanged.

### Step 06: compare with the baseline (`steps/06-compare.sql`)

**Verification:**

- The column is now `utf8mb4` and still `MEDIUMTEXT NOT NULL`. ✅
- Same number of rows, none missing. ✅
- **0 rows changed**: every row has the same bytes in `body` (binary comparison), the same character length, topic and `received_at`. ✅
- Same indexes: `PRIMARY` (`offset`) and `idx_topic_offset` (`topic`, `offset`). ✅

```
| COLUMN_TYPE | CHARACTER_SET_NAME | COLLATION_NAME     | IS_NULLABLE |
| mediumtext  | utf8mb4            | utf8mb4_unicode_ci | NO          |

| rows_before | rows_after |
|           6 |          6 |

| rows_missing |
|            0 |

| rows_changed |
|            0 |

| INDEX_NAME       | SEQ_IN_INDEX | COLUMN_NAME |
| idx_topic_offset |            1 | topic       |
| idx_topic_offset |            2 | offset      |
| PRIMARY          |            1 | offset      |
```

### Step 07: store the messages with 🅪 (`steps/07-load-after.sql`)

**Verification:** the three messages rejected before are stored, and each one is byte-for-byte equal to its source. ✅

```
| with_4byte_char_stored | identical_to_source |
|                      3 |                   3 |

| offset | body                                                                                                                                           |
|      8 | {"entityId":"INTERNET_PACKAGE_100.CHI100","eventType":"STORE","payload":{"fr-CA":"Chaque réservation Free at Sea🅪 comprend des minutes Wi-Fi"}} |
|      9 | {"entityId":"FREE_AT_SEA.HSBVSXIN","eventType":"STORE","payload":{"fr-CA":"Free at Sea Plus🅪","en-US":"Free at Sea Plus™"}}                     |
|     10 | {"entityId":"FAS_UNLIMITED_OPEN_BAR","eventType":"STORE","payload":{"fr-CA":"Forfait Bar ouvert à volonté Free At Sea🅪 (21 ans et plus)"}}      |
```

Offset 7 is missing because the rejected insert of step 03 used it up; MySQL does not reuse auto-increment values. The real relay behaves the same way, and offsets stay unique and increasing.

## 4. Summary

| Step | Check | Result |
|---|---|---|
| 01 | Old table is `utf8mb3` | ✅ |
| 02 | Messages without 🅪 stored | ✅ 6 of 6 |
| 03 | Message with 🅪 rejected before the change | ✅ `ERROR 1366` |
| 06 | Existing rows unchanged after the change | ✅ 0 missing, 0 changed, same column type and indexes |
| 07 | Messages with 🅪 stored after the change | ✅ 3 of 3, identical to the source |

## 5. Seen in the real environments

- **QA1 shore relay:** `004` applied on 2026-11-25 on the live database, no deploy; 0 errors afterwards; the 134 records were relayed within a minute.
- **Ship relays** (labs and 18 of 20 ships checked): already `utf8mb4`; 🅪 stored intact.

## 6. Note

The `ALTER` rebuilds the table, so writes wait while it runs. Check the size first: `SELECT COUNT(*), ROUND(SUM(LENGTH(body))/1024/1024) FROM outbound_message;`.
