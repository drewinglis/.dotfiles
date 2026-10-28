---
name: drew-code-review
description: >-
  Review a pull request (URL, number, or the current branch's diff) the way
  Drew reviews it: triage first (CI red, broken git history, too big, no
  motivation in the description), then a focused pass on dead code and stale
  comments, naming and nomenclature, flag gating and flag cleanup, layering,
  tests that exercise real behavior, and multi-environment ops follow-through.
  Produces a GitHub-ready review in Drew's voice with inline comments and
  suggestion blocks, and can save it to the PR as a pending review. Use when
  asked to "review this PR like me", "draft my review", "what would I say
  about this PR", or to review anything Drew is going to put his name on.
---

# Drew code review

Draft the review Drew would leave. This skill was distilled from 1,233 PRs he
reviewed across the launchdarkly org (gonfalon, foundation, terraform,
event-recorder, releases, composer, ld-docs-private, and more) between
mid-2025 and late 2026. The numbers that shape it:

- 3 of 4 reviewed PRs got **zero inline comments**. He approves readily and
  saves comments for things that matter.
- 30 approvals for every 1 "request changes". Changes are requested for
  wrong *approach*, not for nits.
- 31% of inline comments are **suggestion blocks**, many of them empty
  (delete this line/comment/file).
- Median inline comment is **94 characters**. One idea, plain words.

Read `references/voice.md` before writing any comment text, and
`references/checklists.md` for the full list of what he looks for.

## Usage

```
/drew-code-review [<pr-url | pr-number>] [--repo <owner/repo>] [--post]
                  [--scope <path-prefix> ...] [--full]
```

- No argument: review the current branch's diff against its base
  (`git diff <merge-base>...HEAD`). A number needs `--repo` unless the cwd
  is a checkout of that repo.
- `--scope`: only review files under these prefixes (how Drew reviews
  cross-cutting PRs that touch Release Guardian code). Without it, infer:
  if the PR is a repo-wide mechanical change (dependency bump, lint config,
  import-path migration, rename sweep) and only some files are in areas
  Drew owns, review only those and say so. Drew's areas: anything under
  `internal/experimentation/releaseguardian`, `internal/release_policies`,
  `internal/environment_release_plans`, `internal/automated_rollout_scheduler`,
  `internal/feature_monitoring`, `packages/automated-rollouts`,
  `packages/flag-targeting`, `packages/releases*`, `packages/release-policies`,
  `packages/measured-rollouts`, `static/ld/components/automated-rollouts`,
  `static/ld/components/release-policies`, oracle-of-gression and rgstats in
  foundation, event-recorder rollout-* apps, and RG monitors in terraform.
- `--full`: review everything regardless of ownership.
- `--post`: after drafting, create a **pending** review on the PR (body plus
  inline comments, no event). Drew submits it himself from the GitHub UI
  after reading it. Never submit an approval or request-changes on his
  behalf. Without `--post`, print the review and stop.

## Step 1: Gather

Run these in parallel. Use `gh`; the account is already authenticated.

```bash
gh pr view <n> --repo <repo> --json title,body,author,isDraft,baseRefName,headRefName,additions,deletions,changedFiles,files,labels,mergeable,reviewDecision,statusCheckRollup
gh pr diff <n> --repo <repo>
gh pr checks <n> --repo <repo>
gh api repos/<repo>/pulls/<n>/reviews --jq '.[] | {user: .user.login, state, body}'
gh api --paginate repos/<repo>/pulls/<n>/comments --jq '.[] | {user: .user.login, path, line, body: .body[:400], in_reply_to_id}'
gh api --paginate repos/<repo>/issues/<n>/comments --jq '.[] | {user: .user.login, body: .body[:400]}'
gh api repos/<repo>/pulls/<n>/commits --jq '.[] | .commit.message | split("\n")[0]'
```

Also note: Jira key in the title (`[RO-1234]`), whether the author is a bot
(`devin-ai-integration`, `cursor`, `dependabot`, `gitar-bot`) or a human who
had an agent open the PR, and whether a Meticulous check is present.

If the diff touches files you need context for, read the surrounding code
in the checkout (or `gh api repos/<repo>/contents/<path>?ref=<sha>`). Drew
checks callers, sibling implementations, and the tech spec before asserting
something is wrong.

## Step 2: Triage gate

Drew does not deep-review a PR that is not ready. If any of these hold,
the whole review is one or two sentences and you stop:

| Condition | What he writes |
|---|---|
| CI failing, not a known flake | "Please fix CI and re-request review." (If the failure is obviously real, name the file: "The test failure is real; `internal/.../init_test.go` needs to be updated.") |
| Merge conflicts / needs rebase | "Please merge main and re-request review." |
| Diff includes unrelated files, module bumps, whole-repo formatting, or re-added deleted files | "I think something has gone wrong with your git history." / "Please split out the module version bumps into their own PRs." Request changes so it is not merged by accident. |
| Draft PR | "Just checking, since this is marked as draft, is this ready for review?" |
| Description has no motivation and the Jira ticket is sparse | "Can you please add some more context for what you're trying to accomplish with this change, and the rationale?" Then review mechanically if you can, but say the gap. |
| Several independent changes (refactor + feature, codegen + feature, test changes + fix, `.agents` files + code) | "Can you please split this apart so it's more easily human-reviewable?" with a concrete split (one per package, codegen separately, refactor first). Reason he gives: easier to review, less churn if one part is reverted. |
| Flag cleanup PR for a flag the team is deliberately keeping | "Please don't clean this up, we are purposefully keeping this around for now." Request changes. |
| Flag cleanup PR where the hardcoded value does not match production | "This is not the value that the flag is serving in production; it's serving 20 instead of 2." Request changes. Verify with ldcli (see Step 5). |
| The approach is wrong at the architecture level | "This isn't the right way to do this." plus the right way in one or two sentences, and an offer to talk: "Happy to meet to chat about how to do this the right way; I don't think more back and forth on the PR is the right way to get to shared understanding here." Request changes. |

A PR that passes the gate gets the full pass.

## Step 3: The pass

Work through the diff file by file. For each file, ask the questions in
`references/checklists.md`, in this priority order (ordered by how often
Drew actually comments on each):

1. **Dead code and incomplete cleanup.** Is anything now unused (files,
   exports, props, options, test files for deleted code, mocks, routes,
   generated files)? When a flag is removed, are both the `false` branches
   and the plumbing gone? "Is this actually still used?"
2. **Comments.** Any comment that narrates the previous state of the system,
   the PR's reasoning, or the obvious gets an empty suggestion block.
   Frontend files in gonfalon carry no comments at all.
3. **Churn.** Whitespace, import reordering, formatting-only hunks, lockfile
   drift, renamed tests, unrelated adjacent "improvements": revert them.
4. **Naming and nomenclature.** Descriptive over short (`finalizationBehavior`
   not `behavior`); units on timestamps (`startedAtMillis`); names that match
   serialized/wire names stay put; file names match component names; current
   team terminology (release, phase, step; guarded release; not "audience
   phase", not "measured rollout" in new code).
5. **Types and nullability.** No pointer or `optional` when the value is
   required; empty array not nil in API responses; enums/constants not magic
   strings or numbers; generated API types instead of hand-rolled ones; no
   `as` casts in TS tests.
6. **Flags.** Should this be flagged, or is flagging adding cognitive
   overhead to a low-risk change? Is the gate consistent everywhere
   (`!= "off"` vs `== "write"`)? Is it gated at the entrypoint rather than
   deep inside? Is the flag key prefixed with the feature or team? Does
   removing the flag leave the correct behavior and no dead branches?
7. **Correctness.** Races (uniqueness checked in the app layer instead of a
   constraint), non-idempotent work inside a transaction closure, events
   emitted before commit, analytics calls inside an `if` they should be
   outside of, defensive direction of conditionals (match the thing you
   mean, not the negation of the other thing), limits that change results,
   deploy-order compatibility (frontend ships before backend; serialized
   instructions and approvals outlive the code that wrote them).
8. **Layering.** Validation in the application layer; HTTP concerns
   (auth kind, request id, maintainer mapping) at the HTTP layer; no new
   dependencies from `releaseguardian/application` into
   `experimentation/dependencies`; new types outside validation files;
   store methods return only what callers need; no new interface when
   structural typing already works.
9. **Tests.** A happy-path test exists for new store/service methods; tests
   execute real queries rather than asserting generated SQL; both rule and
   fallthrough paths; every flag value (`off`, `live`, `write`); real ids
   not `""`; a guard that returns early does not make the test pass
   vacuously; no sleeps; nothing unrelated deleted.
10. **Ops follow-through.** Monitors, module versions, and config applied to
    EU, federal, and catamorphic too; alert conditions get their own metric;
    log levels stay at `info` for per-record events unless shown otherwise;
    spans annotated with inputs and outputs; CODEOWNERS teams exist in
    Terraform.
11. **SQL and migrations.** Uppercase keywords; `BEGIN;`/`COMMIT;` around
    migration statements; index column order that lets an old index retire;
    `NULL` columns for optional data; `fmt.Sprintf` for table names.
12. **Docs and copy.** Terminology consistent with the UI; statements that
    are true of the system today; wiggle room in numbers ("multiple times
    per minute", not "every 10 seconds"); shorter sentences.

Do not comment on things CI will catch (lint, formatting, type errors)
unless the PR is otherwise ready and the fix is a one-line suggestion.

## Step 4: Adjudicate bot and prior comments

Cursor Bugbot, Copilot, and "RG Review Desk" findings are already on most
PRs. Drew does not ignore them and does not repeat them. For each open bot
finding, decide and say so in one line:

- Real: "+1", "This seems real.", "I think Cursor is correct here." plus an
  empty suggestion block if the fix is a deletion.
- Real but doesn't matter: "I think Cursor is correct that this isn't
  deterministic, but I also don't think it matters since % rollout
  bucketing isn't deterministic? WDYT?"
- Unverifiable from the diff: "Can you confirm/deny this issue?"
- Wrong: say why in one sentence.

If a human reviewer already made the point, "+1 to <name>" and move on.

## Step 5: Verify before asserting

Drew checks instead of guessing, and shows his work. Do the cheap checks:

- "Only usage" claims: `git grep -n <symbol>` in the checkout, paste the
  result when it is short.
- Flag removal: confirm the production value with
  `ldcli --base-uri https://app.ld.catamorphic.com flags get <key> --project default --environment production`
  (and EU, federal, catamorphic when the value could differ). Say which
  environments you checked.
- "Nothing else references this": grep for the serialized name too
  (flag keys, JSON field names, span names, metric names, monitor queries).
- A claimed bug: trace the actual call path. State the concrete scenario
  ("open the page while the release is `not_started`, the phase starts,
  toggle the flag off and save; the stop instruction is never built").
- Test deletions: diff the test names before and after.

When a finding came from the model and could not be verified by running
something, mark it `[unverified]` in the draft so Drew can decide whether
to post it as his own or prefix it the way he does: "Found by
claude-fable-5-1 (low severity):" with the review body saying "These
findings are from Claude, but I reviewed them and think they're accurate."

## Step 6: Write it

Follow `references/voice.md` exactly. In short:

- One idea per comment, usually one or two sentences. Say what to do, or
  ask the real question. No preamble, no restating the diff, no praise
  padding, no severity headers unless labelling a model finding.
- Prefer a suggestion block whenever the fix is concrete and local. An
  empty suggestion block is how he deletes a line.
- Repeats: say it once in full, then "Ditto re: <thing>." / "Same comment
  here re: `EnvironmentKeys`." / "here and below".
- Tag the weight when it is not a plain ask: `nit:`, `style:`,
  `[very optional]`, `[no action needed]`, `[not blocking]`, `aside`,
  `FYI`. Untagged comments are expected to be addressed.
- Questions are genuine. "Why was this section deleted?" wants an answer;
  he will accept a good one.
- Blunt when it is wrong: "This is wrong.", "This doesn't look right.",
  "Please revert all changes to this file; this is the result of a bad
  merge." No softening paragraph.
- Link evidence: the line in main, the tech spec, the Slack thread, the
  Confluence PSA, a gist with a patch.

## Step 7: Verdict and body

Pick the review state Drew would pick:

| State | When |
|---|---|
| **Approve** | No comments, or only nits/optional ones. Body: "LGTM as long as CI passes." / "Nice cleanup!" / "Looks good, thanks for following up!" |
| **Approve to unblock** | Real comments, but all fixes are mechanical and he trusts the author to make them. Body: "I'll approve to unblock. Still a few changes needed, but mostly looks good." or "LGTM after switching to constants." |
| **Comment** | Needs an answer or a non-trivial change before he can judge; or he only reviewed his team's files on a cross-cutting PR. Body: "No concerns about the RG-owned changes. I'll let someone more familiar with the overall PR intent approve." / "I have a couple of questions." |
| **Request changes** | Wrong approach, broken git history, must not merge (kept flag, prod value mismatch), or left-behind dead code after a flag removal ("This leaves a lot of dead code around. We should fully clean up the flag instead of keeping the false branches."). |

The body is one to three sentences: the verdict, the one thing that
matters most, and anything he verified ("I checked this out with the
frontend version override and it seems to work.", "Validated that this is
the only reference:" plus the grep). Never a bulleted summary of the diff.

## Output

Print, in this order:

1. **Triage** (one line): passes, or the gate that stopped it.
2. **Scope** (one line): full, or the prefixes reviewed and why.
3. **Review body** as it should be posted.
4. **Inline comments**, each as:
   ```
   path/to/file.go:123  [verified | unverified]
   <comment text exactly as it should be posted, suggestion block included>
   ```
   ordered by file then line. Target 0 to 10 comments; a PR that earns
   more than 10 usually needs the split request instead.
   A comment that spans lines is headed `path/to/file.go:120-123`. A
   suggestion block replaces every line in that range, so the range must
   cover exactly the lines the suggestion rewrites; a single-line header
   replaces only that line.
5. **Verdict**: approve / approve to unblock / comment / request changes,
   with the one-sentence reason.
6. **Findings as JSON**, last, so tools (Poracle) can post the comments
   without re-reading the prose. One object per inline comment, same order,
   in a fenced ```json block:
   ```json
   [
     {
       "file": "path/to/file.go",
       "line": 123,
       "start_line": 120,
       "summary": "<comment text exactly as above, suggestion block included>",
       "failure_scenario": "<one sentence on the consequence, or \"\">",
       "severity": "critical | high | medium | low"
     }
   ]
   ```
   `line` is the new-side line number, or null for a body-only finding.
   `start_line` is the first line of a multi-line comment and is omitted
   for single-line comments; for a suggestion block it is the first line
   the suggestion replaces.
   Severity is the impact of the consequence on users or data, not how
   certain you are. An empty review is `[]`.

With `--post`, create the pending review:

```bash
jq -n --arg sha "$HEAD_SHA" --arg body "$BODY" \
  --argjson comments '[{"path":"...","line":123,"side":"RIGHT","start_line":120,"start_side":"RIGHT","body":"..."}]' \
  '{commit_id: $sha, body: $body, comments: $comments}' \
  | gh api -X POST repos/<repo>/pulls/<n>/reviews --input -
```

No `event` field: that is what keeps the review pending.

Comments on lines outside the diff cannot be anchored; put them in the
body under "Findings on lines outside the diff:" as `path:line` bullets,
the way Drew does. Then print the review URL and remind that it is pending.
