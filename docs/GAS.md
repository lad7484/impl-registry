# Gas and storage notes

The registry keeps a compact record for every known implementation and one active pointer.

## Storage layout

| Slot | Value | Notes |
| --- | --- | --- |
| 0 | `admin` | 20-byte address |
| 1 | `_activeImplementation` | 20-byte address |
| 2 | `_entries` mapping | One record per implementation |
| 3 | `_known` mapping | Registration flag |
| 4 | `_knownList` array | Append-only registry index |

`Entry` packs into one slot when the timestamp fits in 64 bits: address, uint64, bool.

## Hot paths

- `setImpl` writes one new registry entry when needed, updates the active pointer, and emits two events.
- `registerBatch` performs one storage write per new implementation and rejects batches above 32 entries.
- `revoke` clears the active pointer only when the revoked address is active.
- `knownPage` reads from the append-only list and allocates a return array bounded by the requested limit.

## Operational guidance

- Keep batch sizes well below `MAX_BATCH` when calldata or block gas limits are tight.
- Prefer `registerBatch` for preloading candidates and `setImpl` for the actual switch.
- Use `implementationCodeHash` before and after deployment to confirm bytecode identity.
- The proxy fallback forwards all gas and bubbles revert data from the implementation.
