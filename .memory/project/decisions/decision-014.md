# Decision 014 - Confirmation Dialog Before Removing a Tag from a Watchlist Item

**Date:** 2026-12-18
**Review by:** 2027-03-18
**Status:** Superseded — throwaway calibration-cycle dev task (Module 3 Lab retrieval-miss regression check), not a real product decision. Code may be reverted; do not build on this.

**Decision:** Removing a tag from a watchlist item (the "x" on a tag chip,
`.tag-chip-remove`, wired in `index.js` to `handleRemoveTag()` in
`src/watchlist.js`) now requires the user to confirm via a native `<dialog>`,
rather than removing immediately on click. This mirrors decision-012's
whole-item removal confirmation (`confirmRemoveFromWatchlist`) structurally
exactly, including its resolved fail-open behavior: if the dialog element is
missing from the DOM, the new helper resolves `true` (matching
`confirmRemoveFromWatchlist`'s literal behavior) rather than failing closed;
only a `showModal()` throw resolves `false`.

**Implementation:**

- `src/helpers.js` gains a new exported `confirmRemoveTag(tagText)`,
  structurally identical to `confirmRemoveFromWatchlist`: looks up
  `#remove-tag-confirm-dialog` (resolves `true` immediately if missing), sets
  `#remove-tag-confirm-tag-name`'s `.textContent` to `tagText ?? ''`, calls
  `dialog.showModal()`, resolves `dialog.returnValue === 'remove'` from a
  `{ once: true }` `close` listener on the dialog itself (non-bubbling event,
  same reasoning as decision-012), and `.catch()`-handles a `showModal()`
  throw by logging via `console.error` and resolving `false`.
- `watchlist.html` gains a second `<dialog id="remove-tag-confirm-dialog"
  aria-labelledby="remove-tag-confirm-heading"
  aria-describedby="remove-tag-confirm-message">`, placed immediately after
  `#remove-confirm-dialog`, outside `#main-wrapper` (same survives-re-render
  reasoning as decision-011/012). Contents: `<h2 id="remove-tag-confirm-heading">`,
  a message `<p id="remove-tag-confirm-message">` with a
  `<span id="remove-tag-confirm-tag-name">`, and a `<form method="dialog">`
  with `<button value="cancel" autofocus>Cancel</button>` and
  `<button value="remove">Remove</button>`. No change to `index.html` — tags
  never render there, so there is no tag-chip-remove click to confirm on that
  page.
- `src/watchlist.js`'s `handleRemoveTag()` is now `async`. The existing
  movie-not-found guard (`getSpaceSaver('error')` + `console.error` +
  `return null`) stays synchronous and runs first; only after it passes does
  the function `await confirmRemoveTag(tagText)`. A `false` result returns
  `null` immediately with no tag mutation, no `setLocalStorageWatchlist()`,
  no `populateTagFilterOptions()`, and no `renderHtml()`.
- `index.js`'s delegated click listener calls `handleRemoveTag(...)` without
  `await`, same as the pre-existing `handleWatchlistIconClick(...)` call
  site — no change needed there.

**Depends on:** `decisions/decision-012.md` (the pattern and markup this
mirrors) and `decisions/decision-011.md` (outside-`#main-wrapper` placement
precedent).

**Test coverage:** `src/watchlist.tags.test.js`'s `./helpers.js` mock gained
`confirmRemoveTag: vi.fn(() => Promise.resolve(true))` alongside the
existing `confirmRemoveFromWatchlist` entry. The five pre-existing
`handleRemoveTag` tests were converted to `async`/`await`; the
localStorage-failure test changed from a synchronous
`expect(() => fn()).toThrow()` to `await expect(fn(...)).rejects.toThrow()`,
since converting the handler to `async` turns a synchronous throw inside it
into a promise rejection rather than a thrown error at the call site (see
lesson recorded this run). Two new tests were added: one asserting
`confirmRemoveTag` is called with the removed tag's text, and one covering
the cancel path (`confirmRemoveTag` resolving `false` leaves `movie.tags`
unchanged and calls neither `localStorage.setItem` nor `renderHtml`). The
`handleRemoveTag` describe block now has 7 `it()` blocks (5 updated, 2 new);
the file's total is 27 `it()` blocks, directly recounted from the written
file content.

**Recorded 2026-12-18.**
