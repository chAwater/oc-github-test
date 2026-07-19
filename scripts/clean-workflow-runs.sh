#!/usr/bin/env bash
set -euo pipefail

export GH_PAGER=cat

REPO=chAwater/oc-github-test

to_epoch() {
  date -u -d "$1" +%s 2>/dev/null || date -u -j -f "%Y-%m-%dT%H:%M:%SZ" "$1" +%s
}

list_runs() {
  gh api -X GET --paginate repos/$REPO/actions/runs -f per_page=100 \
    --jq '.workflow_runs[] | select(.status == "completed") | [.id, .conclusion, .created_at, .name] | @tsv'
}

collect_skipped() {
  list_runs | while IFS=$'\t' read -r id conclusion created_at name; do
    [ "$conclusion" = "skipped" ] && printf '%s\t%s\t%s\n' "$id" "$created_at" "$name"
  done
}

collect_older_than() {
  local days="$1"
  local cutoff=$(( $(date -u +%s) - days * 86400 ))
  list_runs | while IFS=$'\t' read -r id conclusion created_at name; do
    [ "$(to_epoch "$created_at")" -lt "$cutoff" ] && printf '%s\t%s\t%s\n' "$id" "$created_at" "$name"
  done
}

delete_runs() {
  local yes="$1" count=0
  while IFS=$'\t' read -r id created_at name; do
    count=$((count + 1))
    if [ "$yes" = "1" ]; then
      gh api --silent -X DELETE repos/$REPO/actions/runs/"$id"
      echo "deleted $id ($created_at, $name)"
    else
      echo "would delete $id ($created_at, $name)"
    fi
  done
  if [ "$count" -eq 0 ]; then
    echo "no matching runs"
  elif [ "$yes" = "0" ]; then
    echo "$count run(s) matched; rerun with --yes to delete"
  fi
}

case "${1:-}" in
  skipped)
    YES=$([ "${2:-}" = "--yes" ] && echo 1 || echo 0)
    [ "$YES" = "0" ] && echo "DRY RUN"
    collect_skipped | delete_runs "$YES"
    ;;
  older-than)
    DAYS="${2:-}"
    [[ "$DAYS" =~ ^[0-9]+$ ]] || { echo "Usage: $0 older-than <days> [--yes]"; exit 1; }
    YES=$([ "${3:-}" = "--yes" ] && echo 1 || echo 0)
    [ "$YES" = "0" ] && echo "DRY RUN"
    collect_older_than "$DAYS" | delete_runs "$YES"
    ;;
  *)
    echo "Usage: $0 {skipped|older-than <days>} [--yes]"
    exit 1
    ;;
esac
