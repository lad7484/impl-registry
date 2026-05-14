#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$ROOT/build}"
mkdir -p "$OUT"

solc --version
solc --bin --abi --optimize --output-dir "$OUT" "$ROOT/contracts/ImplementationRegistry.sol"

ls -1 "$OUT"
