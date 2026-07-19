#!/usr/bin/env bash
set -euo pipefail

export GH_PAGER=cat

PR=3
REPO=chAwater/oc-github-test
HEAD=$(gh api repos/$REPO/pulls/$PR --jq .head.sha)
FILE_PATH=thread-reply.txt

post_root_and_reply() {
  local mention="$1" tag="$2" line="$3"
  local root
  root=$(gh api repos/$REPO/pulls/$PR/comments \
    -f body="thread root [$tag]" \
    -f commit_id="$HEAD" \
    -f path="$FILE_PATH" \
    -F line="$line" \
    -f side=RIGHT \
    --jq .id)

  gh api repos/$REPO/pulls/$PR/comments \
    -f body="$mention [$tag] Do not modify any files. Reply inside this thread." \
    -F in_reply_to="$root" \
    --jq .html_url
}

run_baseline()     { post_root_and_reply /ocrg "release baseline" 1; }
run_fixed()        { post_root_and_reply /ocsg "source fixed" 2; }
run_baseline_app() { post_root_and_reply /ocra "release baseline app" 3; }
run_fixed_app()    { post_root_and_reply /ocsa "source fixed app" 4; }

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
