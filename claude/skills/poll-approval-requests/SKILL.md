---
name: poll-approval-requests
description: Poll LaunchDarkly approval requests in the background until a reviewer approves or declines them, then report, and apply the approved ones if the user asked for that. Use this skill whenever the user wants to wait on approval requests instead of checking by hand — phrases like "poll the approval requests", "watch these requests and apply them when approved", "apply it once it's approved", "let me know when that request is reviewed", or any variation that ties a next step to an approval request being reviewed. Works for one request or many, on Catamorphic by default.
---

# poll-approval-requests

Poll one or more LaunchDarkly approval requests in a detached background
script. The script exits as soon as at least one of them stops awaiting review.
You then report what happened, apply the approved ones if the user asked for
that, and relaunch the script for whatever is still waiting.

One request is read with the get endpoint. Two or more are read with one list
call per tick (the requests their requestor created whose change is still
pending), so the cost per tick does not grow with the number of requests.

## Workflow

1. **Collect the approval request IDs.**
   - Use the IDs the user gave, or the ones in approval request URLs
     (`.../approvals/<id>?selected-env=...`).
   - "The requests" with no IDs means the ones created earlier in this
     conversation; take their IDs from the create results.
   - If you cannot tell which requests are meant, ask. Never widen the set to
     other pending requests you happen to find.

2. **Decide whether to apply.** Apply approved requests only if the user asked
   for that ("and apply them", "apply when approved"). Otherwise only report.

3. **Resolve the maximum wait.** Parse a duration argument (`30m`, `2h`,
   `8hr`). Default to `28800` seconds (8 hours).

4. **Launch the poll script** — `poll.sh`, a sibling of this SKILL.md — with
   the Bash tool and `run_in_background: true`:

   ```bash
   <path-to-this-skill-directory>/poll.sh <MAX_SECONDS> <ID> [<ID>...]
   ```

   It uses `ldcli` against `https://app.ld.catamorphic.com`. Set `LD_BASE_URI`
   for another instance. It polls every 120 seconds (`INTERVAL`).

5. **Report to the user** in one or two sentences: how many requests are being
   polled, how often, the give-up deadline (clock time), and whether approved
   ones will be applied. Then end the turn — do NOT sleep, poll the task, or
   schedule wakeups; the harness re-invokes you when the script exits.

6. **When the completion notification arrives**, read the script output. It
   has one line per watched request, then `REMAINING <seconds>`:

   | Line | Meaning | What to do |
   |---|---|---|
   | `REVIEWED approved <id> <resource>` | approved, not applied | apply it if step 2 said to; otherwise report it |
   | `REVIEWED declined <id> <resource>` | declined | read the reviewer's comment and report it; never apply |
   | `DONE <status> <reviewStatus> <id> <resource>` | no longer pending | report it: `completed` means someone already applied it, `failed` and `scheduled` need the user's attention |
   | `WAITING <id> <resource>` | still awaiting review | keep polling |

   - **Apply** with the LaunchDarkly MCP `apply-approval-request` (`projectKey`
     from the resource's `proj/<key>`, the `id`, `confirm: true`). Then read
     the flag back in that environment and confirm the change took effect
     before saying it did.
   - **Declined:** read the reviews with the MCP `get-approval-requests` and
     the `id`.
   - **Relaunch** the script with only the `WAITING` IDs, passing the
     `REMAINING` value as `MAX_SECONDS`. If none are waiting, you are done.
   - Report the outcome in a few sentences: what was applied and confirmed,
     what was declined and why, and what is still waiting.

   Other exits:
   - exit `3`: the deadline passed with nothing reviewed. Report which
     requests are still waiting and stop; relaunch only if the user asks.
   - exit `2`: the API failed 10 ticks in a row. Report it; check that `ldcli`
     is authenticated for the instance before relaunching.
   - exit `4`: bad input. `UNKNOWN <id>` means no such request.
     `DIFFERENT_REQUESTOR <id>` means that request was created by someone
     other than the first ID's requestor; run a separate poll for it.

## Notes

- Polling happens inside the deterministic script; the model is only involved
  at launch and at exit.
- After the first change the script waits 45 seconds (`SETTLE`) and reads
  again, so a reviewer working through a batch produces one wakeup, not one
  per request.
- In list mode every watched request must share a requestor, because the list
  endpoint filters by requestor. A watched ID that is missing from the list is
  read once with the get endpoint to find out whether it was applied or belongs
  to someone else.
- The script never approves, declines or applies anything. Only a human can
  approve; applying is the model's step, and only when the user asked for it.
- The poll stops when the session that launched it ends.
