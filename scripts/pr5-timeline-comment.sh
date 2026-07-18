#!/usr/bin/env bash
set -euo pipefail

PR=5
REPO=chAwater/oc-reply-test

run_baseline() {
  gh api repos/$REPO/issues/$PR/comments \
    -f body="/ocrg [release baseline] Do not modify any files. Reply confirming this timeline comment was received."
}

run_fixed() {
  gh api repos/$REPO/issues/$PR/comments \
    -f body="/ocsg [source fixed] Do not modify any files. Reply confirming this timeline comment was received."
}

case "${1:-}" in
  baseline) run_baseline ;;
  fixed)    run_fixed ;;
  *)        echo "Usage: $0 {baseline|fixed}"; exit 1 ;;
esac
