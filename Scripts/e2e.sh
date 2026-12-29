#!/bin/bash
# Mints real NFTs from the app on a throwaway local chain, then checks they appear.
# Usage: Scripts/e2e.sh [extra xcodebuild arguments]. Needs Xcode and Bun (https://bun.sh).
set -euo pipefail
cd "$(dirname "$0")/.."

(cd contracts && bun install --frozen-lockfile >/dev/null)
info=$(mktemp)
(cd contracts && exec bun chain.js) >"$info" 2>/dev/null &
chain=$!
trap 'kill $chain 2>/dev/null; rm -f "$info"' EXIT

for _ in $(seq 30); do
  grep -q NFTSEA_TEST_KEY "$info" && break
  kill -0 $chain 2>/dev/null || { echo "The local chain did not start. Is port ${PORT:-8545} in use?" >&2; exit 1; }
  sleep 1
done

# xcodebuild hands variables that start with TEST_RUNNER_ to the tests, without the prefix.
while IFS= read -r line; do
  [[ $line == NFTSEA_* ]] && export "TEST_RUNNER_$line"
done <"$info"

xcodebuild test -project NFTSea.xcodeproj -scheme NFTSea \
  -destination "${DESTINATION:-platform=iOS Simulator,name=iPhone 17}" \
  -only-testing:NFTSeaUITests/NFTSeaUITests/testMintingShowsTheNewNFT "$@"
