# oc-github-test

End-to-end test ground for the [opencode](https://github.com/anomalyco/opencode) GitHub Action.
Everything here is disposable: every PR, comment, and workflow run exists only to verify how opencode replies to different kinds of GitHub comments.

## What is being tested

Two independent dimensions, giving four run configurations:

| Dimension | Values |
|---|---|
| Code under test | `release` (published CLI, via the official action) vs `source` (a dev branch of `chAwater/opencode`, built from source) |
| Auth | `app` (default path: OIDC → opencode App installation token) vs `ght` (`use_github_token: true`, the workflow's `GITHUB_TOKEN`) |

All four run configurations are active under `.github/workflows/`:

| Workflow | Code | Auth | Trigger mention |
|---|---|---|---|
| `oc-test-release-ght` | release (`anomalyco/opencode/github@latest`) | `GITHUB_TOKEN` | `/ocrg` |
| `oc-test-source-ght` | source (`chAwater/opencode@review-thread-reply`) | `GITHUB_TOKEN` | `/ocsg` |
| `oc-test-release-app` | release (`anomalyco/opencode/github@latest`) | App token (OIDC) | `/ocra` |
| `oc-test-source-app` | source (`chAwater/opencode@review-thread-reply`) | App token (OIDC) | `/ocsa` |

The App-token workflows require the opencode GitHub App to be installed on this repo.

### Unified workflow: `/oct`

`oc-test.yml` is a single workflow that can run any of the four configurations above, selected by the comment itself. It is intended to eventually replace the four `oc-test-*` workflows.

Comment format:

```
/oct <mode> <auth> [ref=<branch>] [stage tag] <prompt>
```

- `mode`: `release` (official action `anomalyco/opencode/github@latest`) or `source` (build from `chAwater/opencode`)
- `auth`: `ght` (`GITHUB_TOKEN`) or `app` (OIDC App token)
- `ref=<branch>`: source mode only, the `chAwater/opencode` branch to build (default `dev`)

Example: `/oct source ght ref=fix-eyes-reaction [source fixed eyes] Do not modify any files...`

Trigger rules:

- A workflow only runs when a comment **starts with** its mention (e.g. `/ocsa fix this`).
- Mentions are intentionally not substrings of each other, so one comment triggers exactly one workflow.
- The mention is stripped from the prompt by opencode itself.

## Test PRs

One PR per behavior under test. Naming: branches `test/<behavior>`, PR titles `test: <behavior>`.

| PR | Verifies | How to run |
|---|---|---|
| `test: reply to a line-level review comment` | A `/oc` on a diff line must produce a reply **inside the review thread**, not on the timeline | 1. `scripts/pr2-line-comment.sh baseline` 2. Wait for workflow completion 3. `scripts/pr2-line-comment.sh fixed` 4. Compare timeline vs thread replies |
| `test: reply from within a review thread` | Triggering from a reply inside a thread must still attach to the thread root (`in_reply_to_id ?? id`) | 1. `scripts/pr3-thread-reply.sh baseline` 2. Wait for workflow completion 3. `scripts/pr3-thread-reply.sh fixed` 4. Verify both replies land in the thread |
| `test: reply to a file-level comment` | "Add comment on file" (`subject_type: file`) threads behave like line threads | 1. `scripts/pr4-file-comment.sh baseline` 2. Wait for workflow completion 3. `scripts/pr4-file-comment.sh fixed` 4. Compare file-level replies |
| `test: regular timeline comment stays top-level` | `issue_comment` events must keep posting top-level comments (unchanged behavior) | 1. `scripts/pr5-timeline-comment.sh baseline` 2. Wait for workflow completion 3. `scripts/pr5-timeline-comment.sh fixed` 4. Both should be top-level timeline comments |
| `test: eyes reaction lifecycle` | 👀 is added to the triggering comment and removed afterwards. Known bug: with `GITHUB_TOKEN` auth the removal targets `opencode-agent[bot]` and misses, leaving the reaction behind. Candidate fix: `chAwater/opencode@fix-eyes-reaction` (captures the reaction id at creation time instead of filtering by username) | 1. `scripts/pr6-reaction-cleanup.sh baseline` 2. Wait for workflow completion 3. `scripts/pr6-reaction-cleanup.sh fixed-eyes` 4. `scripts/pr6-reaction-cleanup.sh check` to inspect reactions after each run |

### Why run in two stages?

`release` (`/ocrg`) is the baseline and may post the reply to the wrong place (timeline for review comments). `source` (`/ocsg`) is the fix and should post the reply in the correct location. Running them sequentially means the PR timeline/thread shows a clear **before** then **after** sequence, making it easy to compare. Each prompt also tags itself as `[release baseline]` or `[source fixed]` so replies are identifiable even if the workflows run in parallel.

To cover the App-token workflows as well, repeat each stage with the `*-app` variants (`baseline-app` → `/ocra`, `fixed-app` → `/ocsa`). Comment placement rules are identical; only the auth path differs. App-variant prompts tag themselves `[release baseline app]` / `[source fixed app]`.

### Rerunning a single test

You do not need to rerun all PRs. To rerun one stage of one behavior, run the matching script with the desired stage:

```bash
# Only rerun the fixed stage for the line-comment test
bash scripts/pr2-line-comment.sh fixed
```

If a run failed, clean the PR first, then rerun the script for that stage:

```bash
# Delete all comments on PR #2, then trigger the fixed run again
bash scripts/pr2-line-comment.sh clean
bash scripts/pr2-line-comment.sh fixed
```

The workflow is triggered by comment creation, so a new comment starts a new run.

## Expected results (current state, GITHUB_TOKEN mode)

| Scenario | `release` (baseline, `/ocrg`) | `source` (fix, `/ocsg`) |
|---|---|---|
| Review comment trigger (line / thread / file) | Reply posted as top-level timeline comment | Reply lands in the triggering review thread |
| Timeline comment trigger | Top-level comment | Top-level comment (unchanged) |
| 👀 cleanup | Left behind (known bug) | Left behind (known bug, not yet fixed) |

### Pass / fail criteria for each test

| PR | Baseline expected | Fixed expected |
|---|---|---|
| `test: reply to a line-level review comment` | Baseline reply appears as a top-level timeline comment on the PR | Fixed reply appears inside the review thread on the diff line |
| `test: reply from within a review thread` | Baseline reply appears as a top-level timeline comment | Fixed reply appears inside the same review thread |
| `test: reply to a file-level comment` | Baseline reply appears as a top-level timeline comment | Fixed reply appears inside the file-level thread |
| `test: regular timeline comment stays top-level` | Baseline reply appears as a top-level timeline comment | Fixed reply appears as a top-level timeline comment (unchanged) |
| `test: eyes reaction lifecycle` | 👀 reaction appears on the triggering comment during the run; it may be left behind after the run (known bug) | `/oct source ght ref=fix-eyes-reaction`: 👀 is removed after the run (fix verified). `/oct release ght`: 👀 left behind (same as baseline; also validates the unified workflow's release path) |

## Scripts

All trigger scripts live in [`scripts/`](scripts/):

| Script | PR | Behavior |
|---|---|---|
| [`scripts/pr2-line-comment.sh`](scripts/pr2-line-comment.sh) | #2 | Line-level review comment reply |
| [`scripts/pr3-thread-reply.sh`](scripts/pr3-thread-reply.sh) | #3 | Thread-internal reply |
| [`scripts/pr4-file-comment.sh`](scripts/pr4-file-comment.sh) | #4 | File-level comment reply |
| [`scripts/pr5-timeline-comment.sh`](scripts/pr5-timeline-comment.sh) | #5 | Timeline comment stays top-level |
| [`scripts/pr6-reaction-cleanup.sh`](scripts/pr6-reaction-cleanup.sh) | #6 | Eyes reaction lifecycle |

Each script accepts `baseline`, `fixed`, `baseline-app`, `fixed-app`, or `clean` as its first argument. The plain variants trigger the `GITHUB_TOKEN` workflows (`/ocrg`, `/ocsg`); the `*-app` variants trigger the App-token workflows (`/ocra`, `/ocsa`). `clean` deletes **all** existing comments on the PR (review threads, thread roots, timeline comments, and any leftover 👀 reactions on them), giving a fresh slate before a rerun.

`scripts/pr6-reaction-cleanup.sh` additionally accepts `fixed-eyes` (triggers `/oct source ght ref=fix-eyes-reaction`), `baseline-oct` (triggers `/oct release ght`), and `check` (lists every comment on the PR with its current reactions, for pass/fail inspection).

Example:

```bash
# Trigger the baseline run on PR #2
bash scripts/pr2-line-comment.sh baseline

# After the workflow completes, trigger the fixed run
bash scripts/pr2-line-comment.sh fixed

# Same stages via the App-token workflows
bash scripts/pr2-line-comment.sh baseline-app
bash scripts/pr2-line-comment.sh fixed-app
```

If the scripts are not executable in your checkout, run them with `bash` as shown above.

## Maintenance

[`scripts/clean-workflow-runs.sh`](scripts/clean-workflow-runs.sh) deletes old GitHub Actions run records. It is a dry-run by default (lists matches only); pass `--yes` to actually delete:

```bash
# Delete all runs with conclusion "skipped"
bash scripts/clean-workflow-runs.sh skipped --yes

# Delete all completed runs created more than 7 days ago
bash scripts/clean-workflow-runs.sh older-than 7 --yes
```

Deletion is irreversible (logs are removed with the run).

## Setup (one-time, repo owner)

1. Add repository secret `DEEPSEEK_API_KEY` (Settings → Secrets and variables → Actions).
2. Model is pinned to `deepseek/deepseek-v4-flash` in all workflows.

### App-token workflows (`/ocra` and `/ocsa`)

The App-token workflows are active. They exchange an OIDC token for an opencode App installation token at runtime, so the opencode GitHub App must be installed on this repo: https://github.com/apps/opencode-agent

## Extending

- New run configuration → copy a workflow, rename it `oc-test-<code>-<auth>[-<variant>]`, pick a fresh mention that is not a substring of existing ones, and add a row to the matrix above.
- New behavior → create branch `test/<behavior>`, open PR `test: <behavior>`, add a row to the PR table with expected results, and add a matching `scripts/pr<N>-<behavior>.sh` script.

## Notes

- `SHARE=false` everywhere: sessions must not be published to opencode.ai.
- The `source` workflows checkout `chAwater/opencode` branch `review-thread-reply`. Update the `ref` when the fix branch changes.
- Workflows use `startsWith` matching on the mention; do not put the mention mid-sentence.
- The scripts require the [GitHub CLI](https://cli.github.com/) (`gh`) to be authenticated and the repo to be your working directory.
- Keep commits in this repo minimal and signed. When making several changes, group them into a single commit instead of committing each file individually.
