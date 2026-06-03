# Deployment checklist

## Preflight

- Confirm the compiler version satisfies `pragma solidity ^0.8.20`.
- Compile with `./scripts/compile.sh` and keep the generated `.abi` and `.bin` files.
- Deploy the implementation contract and record its address.
- Confirm the implementation exposes the expected proxy-compatible surface.

## Registry deployment

1. Choose an administrator address controlled by the operations team.
2. Deploy `ImplementationRegistry` with the administrator and implementation addresses.
3. Call `impl()` and confirm it returns the implementation address.
4. Call `entry(implementation)` and confirm `active` is true.
5. Call `implementationCodeHash(implementation)` and compare it with the deployed bytecode hash.

## Handover

- Transfer admin control with `transferAdmin`.
- Confirm the old admin can no longer call `setImpl`.
- Record the registry address, implementation address, and compiler version in the release notes.
- Keep `docs/GAS.md` and this checklist with the deployment artifacts.

## Rollback

- Prepare a known-good implementation before changing the active pointer.
- Use `setImpl` to return to the known-good implementation.
- Use `revoke` only after the active pointer has been moved away from the target.
