#!/usr/bin/env bash
set -euo pipefail
"$(dirname "$0")/setup_ios.sh"
open "$(cd "$(dirname "$0")/.." && pwd)/ios/Runner.xcworkspace"