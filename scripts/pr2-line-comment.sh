#!/usr/bin/env bash
set -euo pipefail

export GH_PAGER=cat

PR=2
REPO=chAwater/oc-github-test
HEAD=$(gh api repos/$REPO/pulls/$PR --jq .head.sha)
FILE_PATH=line-comment.txt

post_line_comment() {
  local mention="$1" tag="$2" line="$3"
  gh api repos/$REPO/pulls/$PR/comments \
    -f body="$mention [$tag] Do not modify any files. Just reply with one sentence confirming this line-level comment was received." \
    -f commit_id="$HEAD" \
    -f path="$FILE_PATH" \
    -F line="$line" \
    -f side=RIGHT \
    --jq .html_url
}

run_baseline()     { post_line_comment /ocrg "release baseline" 1; }
run_fixed()        { post_line_comment /ocsg "source fixed" 2; }
run_baseline_app() { post_line_comment /ocra "release baseline app" 3; }
run_fixed_app()    { post_line_comment /ocsa "source fixed app" 4; }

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
