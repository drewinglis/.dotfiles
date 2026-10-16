# What Drew looks for

Grouped by topic, ordered within each group by how often it came up. Each
item has the question to ask and a real comment showing the shape of the
answer. Skip a group when the diff does not touch it.

## 1. Dead code and incomplete cleanup

- Is every file, export, prop, option, route, mock, and test file in the
  diff still reachable after the change?
  "Is this actually still used? I think the targeting rewrite may have deleted it."
  "Looks like this file is unused; let's delete it."
  "Is this test file supposed to be deleted? I think the corresponding code file still exists."
- When a flag is removed: are the `false` branches gone, not just the
  check? Are the queries that are now `enabled: false` deleted? Are
  options that can no longer vary removed?
  "This leaves a lot of dead code around. We should fully clean up the flag instead of keeping the false branches."
  "`legacyMR` is queried with `enabled: false`, so `legacyMeasuredItems` is always `undefined`… Consider removing `legacyMR` from `buildTargetingQueries`."
  "Is this really all that's needed? Is there code that was conditionally rendering something else when `useFallthroughViewerSnapshot` returned `undefined` that we can clean up?"
- Did the removal go far enough? Grep for the serialized name.
  "It looks like you at least missed removing it from the API spec in `internal/release_policies/internal/api/api.yaml`. You'll need to run `make generate` after removing it to update generated files."
  "Looks like there are some more files that may need updating:" + `git grep -l` output.
- Only usage of a helper? Remove the helper.
  "My guess is that this is the only use of this function. If so, we should remove it."
- Commented-out code is deleted, not commented.
  "These can probably be removed instead of commented out."
- TODOs carry a ticket or get removed.
  "I think we can remove this TODO."
  "Can we include a bug ID or something in this TODO … Or omit it if there are no concerns at this time?"
- Things intentionally kept get a TODO naming the condition for removal.
  "TODO: remove `ParentReleaseId` fallback after new frontend code is fully baked"
  "We should keep this until we drop the route."

## 2. Comments

- A comment that describes the previous state, the diff's reasoning, or a
  decision history is deleted. Comments describe the system as it is.
  "Let's omit this. This is a comment about the previous state of the system, not about the current state of the system."
  "I don't think comments about the previous state of the system are useful; let's remove this."
- A comment that restates adjacent code is deleted.
  "I think the code is straightforward enough that we can omit this."
  "Are these comments actually useful?"
  "I don't think we need this; this is obvious since the field is required."
- Verbose comments get shortened or removed; the PR body is where
  reasoning lives.
  "Can we condense/eliminate this comment?"
  "Please also shrink the comments."
  "Can we slim down/remove the comments in this file?"
- Stale comments are corrected or removed.
  "Is this comment still correct?"
  "This comment isn't accurate. The target must always be owned by an `EnvironmentRelease`."
- A comment that is needed is rewritten into plain language.
  "We need to make it clear in this comment that this method/codepath is intended to be temporary and it exists for compatibility with existing serialized instructions that haven't been executed yet."
- Gonfalon frontend files carry no comments. Go doc comments on exported
  symbols are fine; narrative is not.
- Duplicate comments (same text twice) are deleted.

## 3. Churn and scope

- Whitespace, blank-line, import-order, and formatting-only hunks in
  files with no other change: revert.
  "Since there are no other changes to this file, let's revert this to reduce churn."
  "Are these whitespace changes intended?"
  "Looks like you have some overeager formatting rules going. ;)"
- Unrelated test edits, lockfile drift, version downgrades: revert or
  separate PR.
  "I don't think the changes to this test file are related to this change. Let's revert them to reduce churn."
  "I'm concerned that we're downgrading the version of `sass` here."
  "Is this needed? I think we should either revert this or apply it in a separate PR."
- Renamed tests or functions that did not need renaming: keep the old
  name so the diff reads.
  "It looks like this test was renamed from `...WithEnvironmentKeyFilter` to `...WithEnvironmentFilter`. Was that intentional? It will probably help the `git diff` to not rename it."
- Diff does not match the PR description.
  "I just wanted to highlight that in this file and elsewhere there are methods being deleted, which doesn't match the PR description."
  "The description says that you're removing three flags but it looks like you're only removing two in code."
- Markdown/formatting-only changes bundled with a fix.
  "It looks like there are a lot of markdown formatting-only changes that aren't related to the bugfix. Please revert those to keep the diff focused."
- Bad merge indicators: re-added deleted files, module bumps, whole
  directories.
  "Something looks wrong with this PR, e.g. we're adding back all the `compat` files."
  "I think the current branch is ahead of your base branch, as this change is already in main."

## 4. Naming and nomenclature

- Longer, descriptive names. "We tend to be a somewhat atypical Go shop in
  that we prefer longer/more descriptive variable names."
  "Let's use `finalizationBehavior` instead of `behavior` for variable names for clarity."
  "Can we name this with something more descriptive than `current`?"
- Units in timestamp names.
  "Let's name this `startedAtMillis` for consistency with the field name in the stage object (in general I think having units in timestamps is good)."
- Names that mirror serialized data (flag patch instructions, JSON fields,
  flag keys, span names) stay matching the wire.
  "We shouldn't rename flag patch instructions like this. We should keep the types matching their serialized names."
  "Why are we renaming `progressiveRolloutsEnabled`? Isn't that a serialized API or JSON flag field name?"
  "Let's hold off on renaming this and rename the API type instead."
- Current team vocabulary. Release (not rollout) for the whole thing;
  phase for an audience; step/stage per the UI; guarded release; no new
  "measured rollout" or "audience phase release" usage.
  "We shouldn't be adding new usage of 'audience phase release'."
  "Do these get persisted? Should we be trying to avoid introducing new `MeasuredRollout` usage so we don't have to migrate in the future?"
  "We're inconsistent about when we're using `GuardedReleasePhase` vs just `ReleasePhase`… Should we consolidate down to just `ReleasePhase`?"
- Scope of a name matches scope of use: drop `Guarded` from a component
  used by both release types; drop `Phases` from docs that are not
  phase-specific.
  "I'm pretty sure these components are used for both release types, so we should drop `Guarded`."
- File and package names follow the symbol rename.
  "Please rename this file to `ChooseEndVariation`." / "+1 rename file" / "Should we rename this file?"
  "We should rename the query to match the query key."
- Go conventions: `Id`/`Ids` not `ID`; import alias `eventstore` not
  `eventsStore` (links google.github.io/styleguide/go/decisions).
- Flag keys prefixed with the feature or team.
  "If we haven't created this yet, it might make more sense to prefix it with `release-guardian` or `rg`."
  "I also wouldn't mind a flag name/key that includes 'release-policies'."
- Method names say what they return.
  "This method also should only return one release instead of an array... 🤔"
  "We could call this `hasConsistentlyRegressedMetrics` maybe instead."
- Avoid names that need explaining.
  "Can you choose a different name for this other than 'release safety clause'? I don't think that's very intuitive/understandable."

## 5. Types and nullability

- Pointer or `optional` only when the value can genuinely be absent.
  "Per Slack discussion, let's change this to not be a pointer."
  "We should use `rgdomain.EnvironmentRelease` (no pointer) as the first return type for this method. A not found `EnvironmentRelease` is an error."
  "Should we be using a pointer here instead since this is optional?"
  "`finalizationBehavior` and `releaseId` should be required. `finalVariationId` should be removed."
- Required parameters go in the signature, not an options struct.
  "I think since we're not making this a pointer elsewhere, we should move this out of the `opts` object and into the method."
- Empty array, not nil, in API responses and their tests.
  "This should check that this is an empty array instead of nil."
- Enums and constants, not strings and numbers.
  "Can this use the enum?" / "Can these use the enum as well?"
  "Doesn't the backend support up to `99_999`? Also, let's define these as constants."
  "we should either use a constant or a configurable variable to set the SRM threshold instead of hardcoding `0.5` in multiple places."
- Use the generated API type instead of a hand-rolled copy.
  "Is there an API type we can use here instead?"
  "Why do we re-derive the value? That seems like a bug that we're not using the values that the API is giving us."
  "This should just be `ReleaseType`. Can we convert usage of this type to the API type?"
- Proto: `repeated` when there can be many; `UNSPECIFIED = 0` is correct.
  "Can a metric have multiple filters? I think this should be `repeated` instead of `optional` if so."
- TypeScript: `import type`; no `as` casts in tests; `null as unknown`
  over `as any`; no new lint overrides.
  "I think we're not supposed to use `as`, here and elsewhere."
  "What is this needed for? It seems like we should be trying to avoid introducing new code that requires linter overrides..."
- Separate public vs internal API types.
  "I do pretty strongly believe that we should have separate types for the public vs internal/private APIs."

## 6. Feature flags

- Should it be flagged at all? Low-risk changes should not be.
  "I personally would not flag this because of the added cognitive overhead, but I don't think it would be harmful to flag. (I don't think the risk-reward tradeoff is very good.)"
  "Should this be flagged? (I.e. not include the field in the API responses when the flag is false.)"
- Gate consistency across all sites; multi-value flags use the same
  comparison everywhere, matching the tech spec.
  "there's inconsistent usage of `flag != off` vs `flag == write`, so I'm wondering if that's intentional."
- Gate at the entrypoint, not deep in each state handler.
  "I think we should flag earlier, e.g. in the top-level `HandleEvent` function, wdyt?"
- Gate the right thing: create flows yes, read/view flows no, so a lapsed
  plan or flipped flag does not strand a running release.
  "I think in the release viewer we should support this unconditionally and only guard the create flow."
  "We shouldn't be gating them on the `release-guardian` flag; progressive rollouts should always be enabled."
- Executor-time vs creation-time flag evaluation for serialized work
  (approvals, scheduled changes, workflows).
  "Consider honoring a well-formed persisted behavior regardless of the flag (gate creation instead), or at least failing with an intelligible error."
- Hidden, not disabled, for unreleased settings.
  "I think we should make this hidden (not visible) instead of disabled."
- Removing a flag: value verified in every production environment; both
  branches audited for parity; related flags considered.
  "I'm not sure that this is the right thing to do since this flag is serving different values across our production environments -- notably catamorphic and federal production are false."
  "Can you confirm that you audited the two branches to make sure we're at validation parity?"
  "Are we using a different flag to roll this out? What's the plan here?"
- Use the right accessor: `get.Flags(ctx)` in gonfalon Go.
- Tests cover every flag value.
  "We should add a test here for `live` as well."
  "Wrong flag values here as well:" + suggestion.

## 7. Correctness

- Races: uniqueness belongs to a constraint, not an app-layer read.
  "Would it be possible/reasonable to do this in the store instead? (That is, catch the unique constraint violation and return an `AlreadyExists` error from the store?) This can race if two requests are in flight at the same time."
  "I think that's only true if you do a `SELECT FOR UPDATE`, which we don't do (and probably shouldn't)."
- Transactions: closures re-run on retry; events and analytics emitted
  inside a tx can fire N times or fire before rollback.
  "This fires inside the flag-patch transaction closure … which is re-run on 40001 serialization retries -- so one logical stop can emit N events."
- Side effects outside the conditional they were accidentally nested in.
  "I think this needs to be moved outside the `if` statement."
- Conditionals written in the positive for the case you mean.
  "I think it would be more defensive to flip this check:" + `== Guarded` instead of `!= Progressive`.
- Limits and pagination that can change the answer.
  "I think if we're adding this as a param to the HTTP API we should add actual pagination. If we're just doing a quick fix, we shouldn't make it configurable."
- Deploy ordering: frontend ships before backend; keep fallbacks for
  serialized instructions and old clients.
  "I'm worried that the frontend changes aren't backwards-compatible, and they will likely get deployed before the backend changes."
  "I think we need to keep `ParentReleaseId` as a fallback for a little while to support old frontend code and possibly also serialized instructions."
- Both rollout types / both rule and fallthrough / all environments.
  "We need to update this validation as well to allow stages up to and including 10000 (100%) for progressive rollouts."
  "Should we make these changes for EU and Federal as well?"
- Nil-pointer "fixes" that hide the real bug.
  "I don't think this is the right fix for this issue. Can we try to make sure the states are populated instead?"
  "Do we actually need this? Can you provide a log with evidence of this happening?"
- Wrong default or fallback.
  "Can we default to the original variation here?"
  "Should we fall back to the current time here instead?"
- Double counting / overwrite instead of append.
  "This will double-count if you select metric groups that have overlapping metrics."
  "Ohhh we should update this to append instead of add."
- Validation location: reject at the shared layer so every entrypoint
  gets it.
  "We should return a 400 if the flag is on and `metricProps.RegressionThreshold` is not 0."
  "I do think we should throw an error here instead of silently forcing it to the correct value."
- Fail closed, visibly.
  "The deliberate 'fail closed' path is swallowed into a silent no-op … Suggest letting the intended-fatal cases propagate past this catch so startup fails loudly instead of degrading to a no-op."

## 8. Layering and architecture (gonfalon)

- Validation in the application layer (links docs/backend/backend-structure.md).
- HTTP concerns stay at the HTTP layer.
  "I don't think it makes sense for the MeasuredRolloutService to care about AccessToken or AuthKind. We should do the maintainerType mapping at the HTTP API layer instead."
  "We should remove our dependency on this and instead wrap it at the HTTP API layer."
- No new `releaseguardian/application` → `experimentation/dependencies`
  edges. Prefer the hexagonal package over the legacy `dependencies` file.
  "In general, we shouldn't have dependencies from `releaseguardian/application` -> `experimentation/dependencies` like this."
  "This file mostly exists for historical reasons which I don't really want to get into here. We're working on moving the code here to use what's in `internal/experimentation/releaseguardian` instead."
- Application service methods live in the owning domain and call the flag
  adapter, not the reverse.
  "This is the right architecture; these application service methods should live in the RG domain and then call the `UpdateFlag` in the application service method."
- No extra interfaces when structural typing already satisfies the seam.
  "We shouldn't need separate interfaces for these. We want to only have the `EnvironmentReleaseAdapter` interface, which is satisfied structurally by the `AutomatedReleaseService` at dependency injection time."
- Types belong in model files, not validation files; new constants reuse
  existing ones.
  "These types should be defined somewhere outside of the `release_plan_validation.go` file."
  "Is there not a pre-existing version of this constant?"
  "We shouldn't be reintroducing new backend types/constants for this; we should use the existing ones."
- Store returns what callers need, or shares a helper; no duplicate
  near-identical queries.
  "Given that we're filtering this down to just name and key in the application layer, I wonder if it would make more sense to only return those fields from this method as well?"
  "This seems to be duplicating what `getManifestFromRemote` below is doing, can we combine them?"
- One code path, not parallel `executeOnX` branches.
  "My goal here is to remove the `executeOnFallthrough` and `executeOnRule` paths, and just have one path that all releases take."
- Business logic on the backend; the frontend displays state the API gives it.
  "we want to avoid putting business logic on the frontend, and I'd consider picking the appropriate Release Policy for a given release to be business logic."
- Don't over-engineer: no configurable knobs without a reason, no codegen
  for two constants.
  "Why does this need to be configurable?"
  "Let's not generate the frontend code; the way you're generating it is way over-engineered for what we need to do here."
  "In general I'm somewhat surprised that there is so much code for something that should be simple."
- Mechanical over clever: don't bundle args into a struct just to avoid
  transposition.
  "We've previously moved away from this pattern since we found it to be less readable than the status quo. If this was something suggested by an agent in a review, I think this is a case of them being overly defensive."

## 9. Tests

- A happy-path test for every new store/service method.
  "I think it would be good to at least add a happy path test here that constructs and executes the query. This will make it more clear if the query starts failing due to RG schema changes."
  "We should add at least a happy path test here for progressive rollouts on a rule and on fallthrough."
- Execute the query; don't assert the generated SQL.
  "Instead of testing the generated SQL, can we instead actually execute the query and validate that the results are what we expect?"
  "I think if we add the SQL here it's just going to get out of date and then be confusing later, and it doesn't make the test more authentic, since we're just testing that it's equal to itself."
- Tests live next to the thing that can break them (store tests with the
  store, so schema changes run them).
- A test that cannot fail is not a test.
  "Moving the status check into the early-return guard makes this test pass vacuously if `groupIntoBlocks` regresses… An explicit `expect(blocks[0].status).toBe('running')` would make the regression fail loudly."
  "can you add a third context kind that would be between `user` and `account` alphabetically, and have that be the selected one? That would make me more confident that the sorting is working as expected."
- Real values, not placeholders.
  "This test file should probably use a real accountId instead of an empty string."
- Don't delete tests the change didn't invalidate; don't duplicate tests.
  "I think this may have been overzealously removed? We should still test that the API endpoint returns a successful response even if there aren't any policies created."
  "I think we can delete this test since it duplicates the test on line 429."
- Keep tests, change the lever: when a field moves to a flag, test with
  the flag.
  "We should keep these tests but use the flag value instead of the `differenceEstimateType` field."
- No sleeps; suite runtime matters.
  "I'm pretty concerned about the runtime increase for the test suite here. This will more than double the time we spend running tests."
- Mocks via Bazel, not checked in (links the PSA).
- Fix-forward CI failures are real until shown otherwise; paste the failure.

## 10. Ops and multi-environment follow-through

- EU, federal, catamorphic get the same change, or a KTLO ticket.
  "If we don't update federal, let's make sure to create a KTLO ticket to track that it's behind."
  "Please update the module version for all instances of the module."
- Catamorphic is production for decisions; keep paging there.
  "Aren't we using GRinCH in catamorphic for regression decisions? If so, I think this should stay at `pd_service`."
  "I'm curious why we don't page in Catfood? Failures there could still be customer-impacting."
- Fix the root cause in alerting, not a per-alert knob.
  "Shouldn't we be capping all alerts in staging at low urgency so they don't page?"
- Failure paths get their own metric so they can be alerted on.
  "This should probably get its own metric name… We should make sure we can monitor/alert on this."
- Log levels: per-record info stays info unless shown to be noise or PII.
  "We should keep this at `info`." / "What's the rationale for this change? There shouldn't be any customer data in this payload."
- Spans annotated with inputs and the return value; batch fields.
  "You can batch these like so:" + `span.RecordFields(...)`
  "It might be worth annotating the span with the resulting recommended duration return value."
- Renames: check monitors keyed on span names.
- CODEOWNERS teams must exist and be added to the repo in Terraform.
- Query performance: check the CRDB dashboard, EXPLAIN, suggested indexes;
  measure before/after when adding a CTE.
- Don't accept being stuck behind a breaking upgrade without a ticket.

## 11. SQL and migrations

- Uppercase keywords ("style: use capital SQL keywords").
- `BEGIN;` / `COMMIT;` around every migration file, even single
  statements, "for consistency (and for teaching our AI tools)".
- Index column order that covers the old index so it can be dropped.
- `NULL` for optional columns ("I like `NULL`. 👍").
- `fmt.Sprintf` for table names in query builders.
- Postgres btree limits on unbounded TEXT (hash index for equality lookups).
- Backfills via the DAP tool, with `ExecuteInTxn` and `query.LogQueryResults`.
- Slack time into windows: "I'd feel more secure if we did 61 days instead, to give some slush time."

## 12. Docs and copy

- Terminology matches the UI exactly; one suggestion per occurrence.
- Statements must be true today; call out UI that has changed.
  "This doesn't work currently. You can currently only create an audience phase release from the `Ship it!` button."
- Wiggle room for implementation details.
  "Wdyt about 'multiple times per minute' instead of 'every 10 seconds'? I think it would be good to give ourselves a bit more wiggle room."
- Mark optional things optional.
- Shorter, plainer sentences; avoid defining terms of art in terms of each other.
- Statistical claims stated correctly ("For lower-is-better metrics, we will call a regression if the treatment value is statistically likely to be larger than the control value.").

## 13. Process and tooling

- Generated files regenerated (`make generate`, Bazel-built specs/mocks).
- Meticulous diffs reviewed and approved before merge; call out ones that
  look unrelated.
  "Can you go through the meticulous diffs and approve them to make sure they're all intended and then re-request review and I'll approve?"
- Agent-authored PRs: the human owner approves too; "Devin, please…" is a
  valid way to address the author.
- PR description kept in sync with the code before merge.
- Re-request review after fixes; he will not poll.
