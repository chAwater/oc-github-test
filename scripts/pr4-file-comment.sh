#!/usr/bin/env bash
set -euo pipefail

PR=4
REPO=chAwater/oc-reply-test
HEAD=$(gh api repos/$REPO/pulls/$PR --jq .head.sha)
FILE_PATH=file-comment.txt

run_baseline() {
  gh api repos/$REPO/pulls/$PR/comments \
    -f body="/ocrg [release baseline] Do not modify any files. Reply confirming this file-level comment was received." \
    -f commit_id="$HEAD" \
    -f path="$FILE_PATH" \
    -f subject_type=file
}

run_fixed() {
  gh api repos/$REPO/pulls/$PR/comments \
    -f body="/ocsg [source fixed] Do not modify any files. Reply confirming this file-level comment was received." \
    -f commit_id="$HEAD" \
    -f path="$FILE_PATH" \
    -f subject_type=file
}

case "${1:-}" in
  baseline) run_baseline ;;
  fixed)    run_fixed ;;
  *)        echo "Usage: $0 {baseline|fixed}"; exit 1 ;;
esac
