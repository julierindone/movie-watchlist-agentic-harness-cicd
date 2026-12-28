# Decision 013 - Add `priority` Field, Backfilled Like notes/tags/userRating/streamingProviders

**Date:** 2026-12-18
**Review by:** 2027-03-18
**Status:** Superseded — throwaway calibration-cycle dev task (Module 3 Lab retrieval-miss exercise), not a real product decision. Code may be reverted; do not build on this.

**Decision:** Every watchlist item now carries a `priority` field,
defaulting to `null`, set in `createMovieObject()` (`src/normalize.js`)
on write and backfilled onto legacy items by
`backfillLegacyWatchlistFields()` (`src/watchlist.js`) on load, exactly
following the existing pattern for `notes`/`tags`/`userRating`/
`streamingProviders`.

**Rationale:** This project already has a settled, repeated pattern
for colocated optional per-item fields (decision-007, decision-009):
default in `createMovieObject()`, backfill in
`backfillLegacyWatchlistFields()`, persist immediately on backfill.
`priority` fits that pattern directly — there is no new UI, sort, or
filter behavior in this task's scope, only the field itself.

**Shape chosen:** `priority: null` mirrors `userRating`'s reasoning,
not `tags`'/`notes`'. `null` is a valid, meaningful "no priority"
value (not the same as "field absent"), so
`backfillLegacyWatchlistFields()` treats `movie.priority === undefined`
as the only "missing" condition — a legacy item that already has
`priority: null` is left alone, just like `userRating`.

**Resolved 2026-12-18:** Julie confirmed `priority: null` (and the
`=== undefined`-only backfill check, mirroring `userRating`) is the
correct shape for this fixture-breaking change. `src/watchlist.core.test.js`'s
`expectedWatchlist` fixture was updated accordingly. All 221 tests pass.

**Alternatives rejected:** No other default or shape was considered;
the existing field pattern made the shape self-evident for this task.

**Scope note:** No UI/sort/filter work was done for `priority` — the
request's own wording scoped this to the field only. A defensive scan
confirmed no other hand-built watchlist-item test fixtures (e.g.
`createFullMovie()` in `src/watchlist.dialog.test.js`,
`src/watchlist.filters.test.js`, `src/watchlist.sort.test.js`,
`src/watchlist.tags.test.js`) were touched — those intentionally model
legacy/incomplete items bypassing `createMovieObject`/backfill and are
out of this task's file scope.

**Depends on:** `src/watchlist.core.test.js`'s `initLocalStorageWatchlist`
"loads an existing, valid watchlist..." test's `expectedWatchlist`
fixture was updated to include `priority: null`, per the same pattern
decision-007 established (that test is expected to fail before this
edit, not after — see `lesson-legacy-backfill-broke-a-snapshot-test.md`
in storage).
