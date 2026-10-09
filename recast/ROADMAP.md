# Recast Roadmap

## Shipped

### Lookup-first pass (October 2026, `reference/plans/ux-pass-2026-10.md`)

- **Title pages for looking things up**: where to watch, cast and key crew come first;
  one request per page; facts, collections, "More Like This" and a scroll-linked title.
- **Search**: people as well as titles, Movies / TV / People scopes, list rows with year,
  type and score, and recent searches plus recently viewed above the suggestions.
- **People**: filmography by role (Acting, Directing, …) grouped by year, ranked
  "Known For", and how you got there ("In Friends as Chandler Bing").
- **Cast & Crew screen**, episode pages with guest stars, and "Next episode" for
  ongoing shows.
- **Spoilers**: a Settings section, and tap to reveal any hidden detail.
- **Lists tab**: lists as rows with counts and dates; create, rename, delete, sort,
  filter and remove from the Lists tab.
- **Poster quick actions**: long-press any poster to add it to your Watchlist or
  Favorites, with haptics.
- **Bookmark save button** and an exact 0.5–10 rating sheet for signed-in users.
- **Setup and sign-in**: guided key setup that checks keys as you type, and one
  sign-in that also grants list access.
- **Language and region**: titles, overviews and release dates follow the device;
  "Now Playing" and "Upcoming" match your country.
- **About**: version, TMDB and JustWatch credits, and TMDB's notice.
- **Offline banner** when screens show saved data.
- **Artwork fallbacks**: title cards for missing posters, initials for missing photos.
- **Dynamic Type, light mode and iPad**: headers grow with text, contrast fixes in
  light mode, adaptive poster grids and a readable column on wide screens.

### Earlier

- **Person details & filmography**: biography, profile photo, and a "Known For" list linking back to titles.
- **Video gallery**: trailers, teasers, clips and featurettes, ordered trailers-first.
- **Watch providers**: stream / rent / buy / free / ads, for the device's region (data from JustWatch).
- **Pagination**: See All, search results and custom lists load more as you scroll.
- **Offline fallback**: cached results are shown when TMDB can't be reached.
- **Share** from the ⋯ menu on title pages, with IMDb, Wikipedia and website links.
- **Accessibility**: VoiceOver labels throughout, adjustable star rating, Dynamic Type support.

## Ideas under consideration

- Open `themoviedb.org` links in the app.
- Discover: a featured backdrop row and context lines ("Opening Friday"). This would
  restyle Discover, so it needs its own proposal.
- Cast names on search rows (costs one request per row).
- Direct Wikipedia article links (needs a Wikidata lookup).
- The official TMDB logo in the About section.
- An app-level key or proxy, if TMDB's terms or pricing ever allow it.

## Not planned

- **iOS 26 search tab and a shrinking tab bar**: the tab bar keeps its three tabs, in
  order, with Discover as the landing tab.
- **"Trending today" widget**: people don't glance at trending. If there's ever a
  widget, it should be "your Watchlist: new on streaming or coming this week".
- Episode tracking, social features, "For You", an in-app player, release
  notifications, an iPad sidebar, per-show spoiler boundaries and themes (see
  `UX_AUDIT.md` §7).
