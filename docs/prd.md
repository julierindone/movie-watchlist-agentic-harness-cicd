# Product Requirements Document
version: 1.6.0

## Description
Make each streaming-provider badge on a watchlist card (`.streaming-providers` row, rendered by `generateStreamingProvidersHtml()` / `generateStreamingProviderBadgeHtml()` in `src/render.js`) a link that opens the movie's page on that platform in a new browser tab, so the user can go from "available to stream" to watching in one click.

## Trigger
A developer invokes the orchestrator with this PRD. The workflow is initiated manually; there is no automated hook.

## Actions
1. Read `src/render.js` (the two streaming-badge functions), `src/streamingFetch.js` (`fetchStreamingProviders()` and its TMDb `/find` + `/{movieOrTv}/{id}/watch/providers` calls), `src/watchlist.js` (where `streamingProviders` is fetched at add time, backfilled for legacy items, and used by the streaming filter), and `src/normalize.js` before changing anything. Follow `.memory/knowledge/` conventions and `decisions/decision-009.md`.
2. Add a static provider-to-URL-template map (for example in a new `src/streamingLinks.js`) keyed by TMDb `provider_name`. Each template builds a title-search URL on that platform from the movie title (URL-encoded). Cover the major US flatrate providers TMDb returns (at minimum Netflix, Hulu, Max, Disney Plus, Amazon Prime Video, Apple TV Plus, Paramount Plus, Peacock); the exact list and template strings are for the Implementer to confirm against each platform's current search URL format.
3. Extend `fetchStreamingProviders()` to also capture the region-level `link` TMDb returns in `results.US.link` (the TMDb/JustWatch page listing all providers for that title). Keep its contract: it never throws and normalizes every failure to an empty result.
4. Change the stored shape so each streaming option carries what its link needs. Keep the stored data compatible with the existing streaming-availability filter (`streaming-filter-select`, `src/watchlist.js`), which only checks whether any provider exists, and with legacy watchlist items that store `streamingProviders` as an array of name strings (see the backfill in `src/watchlist.js`). Legacy name-only items must render without error, falling back as in Decision Events below.
5. Render each badge as an `<a>` inside the existing `.tag-chip` styling with `target="_blank"` and `rel="noopener noreferrer"`, link text equal to the provider name. Build the `href` from the map (or fallback) and escape every interpolated value with the existing `escapeHtml()` (and URL-encode the title) so provider names and titles cannot break out of the attribute.
6. Update `watchlist.html` / CSS only as needed so the linked badges are visibly clickable (focus and hover states) without changing the layout of the card.

## Decision Events
- Confirmed with the human 2026-12-29: links are platform title-search URLs built from a static per-provider map, not exact title-page deep links. TMDb's watch-providers response provides no per-platform movie URL, only one region-level link. A third-party deep-link API was considered and rejected (new dependency, key, and limits).
- Fallback: a provider not in the map links to the TMDb region link (`results.US.link`) when it is available. If neither a template nor a region link exists (including legacy name-only items), the badge renders as plain, unlinked text exactly as today. Never render a broken or empty `href`.
- Region stays `US` (`DEFAULT_REGION`). Subscription/ad-supported (`flatrate`) offerings only, as today; rent/buy stays excluded.
- Existing watchlist items are not re-fetched or migrated in bulk. Linked badges appear for items added after this change; older items keep working with unlinked badges.

## Non-goals / Future plans
- No exact per-platform title-page deep links and no third-party deep-link API.
- No rent/buy links and no region selector.
- No bulk re-fetch or backfill of links for existing watchlist items.
- No change to the streaming-availability filter's behavior or to the "Not currently available to stream." message.
- No change to the search page (`index.html`) results.

## Acceptance Criteria
- Each streaming option on a watchlist card is a link to that platform's search results for the movie title (or the TMDb region link per the fallback rule), opening in a new tab.
- Every such link has `target="_blank"` and `rel="noopener noreferrer"`.
- Movie titles and provider names are escaped and URL-encoded; a title containing quotes, `&`, or spaces produces a valid link and cannot inject markup.
- Legacy items and providers with no template and no region link render as plain unlinked badges with no errors.
- The streaming-availability filter and the "Not currently available to stream." message behave exactly as before.
- Linked badges are keyboard-focusable and have a visible focus state (per CLAUDE.md accessibility rules).
- Existing tests continue to pass, and new tests cover: link generation for a mapped provider, the region-link fallback, the unlinked fallback for legacy name-only items, escaping/encoding of an unsafe title, and capture of the region link in `fetchStreamingProviders()` (including failure paths still returning an empty result without throwing). Note that mcp__coursetools__test_runner is a dummy; only the human-in-the-loop has permission to run `npx run vitest` when prompted by the main agent.
