# utf8mb4 compatibility check: homing-pigeon-shore `outbound_message.body`

Evidence that `database/004` of `homing-pigeon-shore` (`outbound_message.body` from `utf8mb3` to `utf8mb4`) is backward compatible: existing messages stay byte-for-byte identical, and messages with 4-byte characters (the fr-CA sign 🅪) are stored instead of being rejected.

- Full report, steps, verification and results: [homing-pigeon-shore-utf8mb4-backward-compatibility.md](homing-pigeon-shore-utf8mb4-backward-compatibility.md)
- Reproduce on a throwaway MySQL 8.4 (Docker):

  ```bash
  cd docker
  ./run.sh <path to the homing-pigeon-shore repository>
  ```
