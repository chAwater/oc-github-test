#!/usr/bin/env bash
set -euo pipefail

export GH_PAGER=cat

PR=6
REPO=chAwater/oc-github-test
HEAD=$(gh api repos/$REPO/pulls/$PR --jq .head.sha)
FILE_PATH=reaction-cleanup.txt

post_line_comment() {
  local mention="$1" tag="$2" line="$3"
  gh api repos/$REPO/pulls/$PR/comments \
    -f body="$mention [$tag] Do not modify any files. Just reply with one sentence confirming this comment was received." \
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
run_fixed_eyes()   { post_line_comment "/oct source ght ref=fix-eyes-reaction" "source fixed eyes" 5; }
run_baseline_oct() { post_line_comment "/oct release ght" "release baseline via oct" 6; }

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

run_check() {
  echo "== review comments =="
  gh api --paginate repos/$REPO/pulls/$PR/comments \
    --jq '.[] | [.id, .path + ":" + (.line|tostring), (.body | split("\n")[0])] | @tsv' |
    while IFS=$'\t' read -r id loc body; do
      reactions=$(gh api repos/$REPO/pulls/comments/"$id"/reactions --jq '[.[] | .user.login + ":" + .content] | join(", ")')
      echo "$id $loc [$body] reactions: ${reactions:-none}"
    done
  echo "== timeline comments =="
  gh api --paginate repos/$REPO/issues/$PR/comments \
    --jq '.[] | [.id, (.body | split("\n")[0])] | @tsv' |
    while IFS=$'\t' read -r id body; do
      reactions=$(gh api repos/$REPO/issues/comments/"$id"/reactions --jq '[.[] | .user.login + ":" + .content] | join(", ")')
      echo "$id [$body] reactions: ${reactions:-none}"
    done
}

case "${1:-}" in
  baseline)     run_baseline ;;
  fixed)        run_fixed ;;
  baseline-app) run_baseline_app ;;
  fixed-app)    run_fixed_app ;;
  fixed-eyes)   run_fixed_eyes ;;
  baseline-oct) run_baseline_oct ;;
  check)        run_check ;;
  clean)        run_clean ;;
  *)            echo "Usage: $0 {baseline|fixed|baseline-app|fixed-app|fixed-eyes|baseline-oct|check|clean}"; exit 1 ;;
esac
