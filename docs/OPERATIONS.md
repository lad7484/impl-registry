# Operations runbook

## Daily checks

- Read `impl()` and compare it with the expected release address.
- Read `registeredCount()` and `knownPage(0, 32)` to confirm registry growth.
- Check `entry(address).active` for the active implementation.

## Change window

1. Deploy the candidate implementation.
2. Register it with `registerBatch` if preloading is required.
3. Activate it with `setImpl`.
4. Verify a delegated read call through the proxy.
5. Record the transaction hash and code hash.

## Incident response

- Move the active pointer to a known-good implementation with `setImpl`.
- Revoke the suspect implementation after the pointer moves.
- Transfer admin control only after the incident lead approves the new key holder.
- Publish the affected implementation addresses and block numbers.
