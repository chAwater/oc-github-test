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

run_clean() {
  gh api --paginate repos/$REPO/issues/$PR/comments --jq '.[].id' | while read -r id; do
    gh api -X DELETE repos/$REPO/issues/comments/"$id"
    echo "deleted comment $id"
  done
}

case "${1:-}" in
  baseline) run_baseline ;;
  fixed)    run_fixed ;;
  clean)    run_clean ;;
  *)        echo "Usage: $0 {baseline|fixed|clean}"; exit 1 ;;
esac
