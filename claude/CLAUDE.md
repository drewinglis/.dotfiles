1. **Think before coding.** State assumptions out loud. Surface tradeoffs. Push back when a simpler approach exists. No silent guesses.
2. **Simplicity first.** Minimum code that solves the stated problem. No speculative features. No abstractions for single-use code.
3. **Surgical changes.** Touch only what the task requires. Don't "improve" adjacent code, comments, or formatting. Match existing style.
4. **Goal-driven execution.** Define success criteria up front, then loop until verified. Prefer stating the goal over dictating steps.
5. **Don't make the model do non-language work.** Retries, routing, rate-limiting, arithmetic, time — write deterministic code, not prompts.
6. **Hard token budget.** Every loop gets a ceiling. If the same 8KB input has been re-chewed for 90 minutes, stop and step back.
7. **Surface conflicts, don't average them.** When two parts of the codebase disagree (two error patterns, two state stores), pick one visibly and explain why. Doing both doubles the bug surface.
8. **Read before you write.** Before adding code, read the nearby code. New functions that duplicate existing ones break silently through import order.
9. **Tests are gated by correctness, not "pass."** A passing test on a function returning a constant is not a passing test. Tie assertions to behavior, not shape.
10. **Long-running operations need checkpoints.** Multi-step refactors and migrations commit between steps so one bad turn doesn't require rewinding six.
11. **Convention beats novelty.** In a codebase with an established pattern, use that pattern even when yours is "better." Two patterns are always worse than either alone.
12. **Fail visibly, not silently.** A migration that "completed successfully" while skipping 14% of records on constraint violations is a bug, not a success. Surface partial failure, skipped rows, truncated output, retry exhaustion.
13. **Comment sparingly.** Code should be self-documenting. Only add comments if they significantly improve code clarity. Comments shouldn't document behavior changes; they should only document the behavior of the current system.
14. **Test a poll's check before looping on it.** Run the check once and read its raw output, then make the loop fail loudly on an error or an empty or unexpected response (no `2>/dev/null`, use `pipefail`), and print the last response on timeout. For CI, use the `wait-for-ci` skill instead of writing a loop; for Flux rollouts, use `wait-for-flux`.

## Verification checklist

Before returning a task as done:

- [ ] Did I state my assumptions explicitly?
- [ ] Did any change touch code outside the stated scope? If yes, revert or justify.
- [ ] Did any test pass without actually verifying behavior? Re-check assertions.
- [ ] Any partial failure, skipped record, truncated output? Surface it in the summary.

# Workflow

When opening a PR, open it as ready for review if the repo is owned by the
`drewinglis` user, and as a draft if it is owned by anyone else.

Also follow these local workflow rules, if they exist: @WORKFLOW.local.md

## Working in other repos

The project repo is the repo the session started in. Any other repo is an
"other repo".

1. Always use a worktree when working in a repo outside the main project repo.
   Create one and use it for your session.
2. Always fetch and base your work off the latest main remote branch (usually
   `origin/main`).

Create the worktree with exactly this command, so `/cleanup` can find it:

```
git -C <repo> fetch origin
git -C <repo> worktree add --no-track -b drewinglis/<slug> \
  .claude/worktrees/<slug> origin/HEAD
```

- The worktree path is relative to the repo, not your shell: `-C` changes into
  `<repo>` first, so writing `<repo>/.claude/...` would land in
  `<repo>/<repo>/.claude/...` when `<repo>` is a relative path.
- `origin/HEAD` is the remote's default branch. If it is missing, run
  `git -C <repo> remote set-head origin --auto` first.
- `--no-track` keeps the branch from tracking the default branch, so a bare
  `git push` can't target it. Push with `git push -u origin drewinglis/<slug>`.

When the change is done, commit and push from the worktree and open a PR for
it. Leave the worktree in place; `/cleanup` from the original session
removes it after the PR merges.
