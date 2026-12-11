#!/usr/bin/env bash
set -euo pipefail
export PATH="${HOME}/.gem/ruby/2.6.0/bin:${HOME}/flutter/bin:${PATH}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if ! command -v pod >/dev/null || [[ "$(pod --version 2>/dev/null)" < "1.10.0" ]]; then
  echo "Installing CocoaPods 1.10.2 (user gem, Ruby 2.6)…"
  gem install zeitwerk -v 2.6.18 -N --user-install || true
  gem install i18n -v 1.14.8 -N --user-install || true
  gem install cocoapods -v 1.10.2 -N --user-install
  export PATH="${HOME}/.gem/ruby/2.6.0/bin:${PATH}"
fi

flutter pub get
cd ios
pod install
cd "$ROOT"

echo ""
echo "Open in Xcode:"
echo "  open ios/Runner.xcworkspace"
echo "Then Runner scheme → simulator → ⌘R"