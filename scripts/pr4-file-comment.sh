#!/usr/bin/env bash
set -euo pipefail

export GH_PAGER=cat

PR=4
REPO=chAwater/oc-github-test
HEAD=$(gh api repos/$REPO/pulls/$PR --jq .head.sha)
FILE_PATH=file-comment.txt

post_file_comment() {
  local mention="$1" tag="$2"
  gh api repos/$REPO/pulls/$PR/comments \
    -f body="$mention [$tag] Do not modify any files. Reply confirming this file-level comment was received." \
    -f commit_id="$HEAD" \
    -f path="$FILE_PATH" \
    -f subject_type=file \
    --jq .html_url
}

run_baseline()     { post_file_comment /ocrg "release baseline"; }
run_fixed()        { post_file_comment /ocsg "source fixed"; }
run_baseline_app() { post_file_comment /ocra "release baseline app"; }
run_fixed_app()    { post_file_comment /ocsa "source fixed app"; }

run_clean() {
  gh api --paginate repos/$REPO/pulls/$PR/comments --jq '.[].id' | while read -r id; do
    gh api --silent -X DELETE repos/$REPO/pulls/comments/"$id"
    echo "deleted review comment $id"
  done
  gh api --paginate repos/$REPO/issues/$PR/comments --jq '.[].id' | while read -r id; do
    gh api --silent -X DELETE repos/$REPO/issues/comments/"$id"
    echo "deleted timeline comment $id"
  done
}

case "${1:-}" in
  baseline)     run_baseline ;;
  fixed)        run_fixed ;;
  baseline-app) run_baseline_app ;;
  fixed-app)    run_fixed_app ;;
  clean)        run_clean ;;
  *)            echo "Usage: $0 {baseline|fixed|baseline-app|fixed-app|clean}"; exit 1 ;;
esac
