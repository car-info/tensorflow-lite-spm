#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

for dest in 'generic/platform=iOS' 'generic/platform=iOS Simulator'; do
  echo "=== $dest ==="
  xcodebuild -scheme TensorFlowLite -destination "$dest" build
done
echo "OK — both destinations built"
