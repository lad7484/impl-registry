# impl-registry

Compile and inspect the registry in one command:

```sh
solc --bin --abi contracts/ImplementationRegistry.sol
```

Expected shape:

```text
======= contracts/ImplementationRegistry.sol:ImplementationRegistry =======
Binary:
6080604052...
Contract JSON ABI
[...]
```

## What it does

impl-registry is a small Solidity registry for delegate-proxy implementations. An administrator registers implementation addresses, activates one at a time, and can revoke a registration without deleting historical records. The proxy forwards unknown calls with `delegatecall` and exposes `setImpl(address)` and `impl()`.

## How it works

- The constructor accepts an administrator and an optional initial implementation.
- `setImpl(address)` registers and activates a contract with deployed bytecode.
- `impl()` returns the active implementation or the zero address when none is active.
- `registerBatch(address[])` accepts up to 32 addresses and rejects duplicates.
- `revoke(address)` deactivates a record and clears the active pointer when needed.
- `knownPage(offset, limit)` and `implementationCodeHash(address)` support operational checks.

## API

| Function | Access | Purpose |
| --- | --- | --- |
| `setImpl(address)` | admin | Register and activate an implementation |
| `impl()` | public | Read the active implementation |
| `registerBatch(address[])` | admin | Register up to 32 implementations |
| `revoke(address)` | admin | Deactivate a registered implementation |
| `transferAdmin(address)` | admin | Move admin control |
| `entry(address)` | public | Read implementation metadata |
| `knownPage(uint256,uint256)` | public | Page through registered addresses |

Custom errors include `NotAdmin`, `ZeroAddress`, `NoCode`, `UnknownImplementation`, `AlreadyRegistered`, `BatchTooLarge`, and `NoImplementation`.

## Build and verify

```sh
git clone https://github.com/lad7484/impl-registry.git
cd impl-registry
./scripts/compile.sh
```

The compile script writes `.bin` and `.abi` files into `build/`. The contract uses `pragma solidity ^0.8.20` and has no external imports.

## Sample deployment session

```sh
solc --version
solc --bin --abi --optimize --output-dir build contracts/ImplementationRegistry.sol
ls build
```

```text
build/ImplementationRegistry.abi
build/ImplementationRegistry.bin
```

## Deployment

1. Deploy the implementation contract first.
2. Deploy `ImplementationRegistry` with the admin address and implementation address.
3. Verify `impl()` returns the expected implementation.
4. Transfer admin control to the operational multisig if needed.

See `docs/DEPLOYMENT.md` for the full checklist and `docs/GAS.md` for storage notes.

## Tests and limitations

There is no Foundry or Hardhat test harness in this repository. Compile checks are performed with `solc --bin --abi`, and integration tests should be run against the target chain or a local EVM. The proxy intentionally exposes no upgrade authorization beyond the admin functions in the registry contract.
