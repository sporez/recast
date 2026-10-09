# Recast: Cold UX & Product Audit

*6 October 2026 · `main` at `a6e72f0` · Report only; no application code was changed.*

## How this was done

- I read every screen, component and view model in `recast/RecastPackage/Sources/RecastFeature/` (abbreviated to `RF/` below). I also read the models, to compare what TMDB data the app downloads with what it actually shows.
- I ran the app:
  - **Simulator** (iPhone 17, iOS 26.3, clean install): the first-launch setup screen, plus the error you get with an invalid stored key.
  - **Airy** (iPhone Air, iOS 26, dark mode, signed in, build 1.0 (3)): 20 screenshots taken on 6 October 2026, covering Discover, Settings, Account, Search (Dune, Fargo, Florence Pugh, Avengers: Secret Wars), *Thor: Ragnarok*, *Friends*, Matthew Perry, the save and ⋯ menus, and the Lists tab.
  - Downscaled copies are in [`ux-audit/`](ux-audit/) and referenced below as **[S01]–[S20]**. The Account screenshot is left out because it shows a personal profile.
- I also looked at the six older images in `rc2 screenshots/` (January 2026), for screens not re-shot: the Lists tab and the spoiler sheet.
- Findings confirmed on screen are marked **✓ Seen**. These screens have not been seen in the current build and rely on code: light mode, large text sizes, an empty list, list detail, Season, Where to Watch, the back-history menu, and a director's person page. Three findings that depend on rendering or TMDB behaviour remain **Verify on device**.
- Each finding covers what the user experiences, why it matters, how important it is, a concrete recommendation, and how confident I am.
  - **Importance:** **Critical** = blocks or breaks the core loop · **High** = materially degrades a core flow · **Medium** = noticeable friction or lost trust · **Low** = polish.
  - **Confidence:** **High** = clear from the code or from platform convention · **Subjective** = product judgment that reasonable people could weigh differently.

---

## Summary

Recast is a carefully engineered TMDB browser. Its failure handling is better than most apps in its category. The problem is aim: the work went into the wrong job.

Most of the investment is in Discover (configurable carousels, date ranges, a popularity threshold, per-category cache lifetimes) and in TMDB list management. Meanwhile, the job users bring to apps in Callsheet's territory is the thinnest part of the app. That job is *"who is that, what else have they been in, and what exactly is this thing I'm watching?"*

- **You can't search for a person.** TMDB returns people in search results, and Recast decodes them and throws them away.
- **On a title page the cast comes late.** Your own star rating, the tagline, the full synopsis, a trailer button and a video gallery all come first.
- **Crew is effectively invisible.** One director name is shown, and you can't tap it.
- **The person page is a wall of biography** followed by a single sideways strip of every acting credit, newest first, with no years.
- **Before any of that, there's a credential wall.** On first launch a modal you can't dismiss asks for a TMDB developer API key.

Running the app made the case sharper than the code did:
- **Searching "Florence Pugh"** returns *"No Results… Check the spelling or try a new search."* [S10]
- ***Thor: Ragnarok*'s "Similar Movies"** are *The Flintstones in Viva Rock Vegas*, *Cars* and *Dawn of the Dead*. [S14]
- **Matthew Perry's "Known For"** opens with three documentaries about him and an archive-footage credit, not *Friends*. His header says "Born: Aug 19, 1969" and nothing else, while the biography directly below says he died in 2023. [S19]
- **An unreleased film** shows a "0%" score and a runtime of "0h 0m". [S12]
- **Three "Dune"s and two "Fargo ★ 8.3"s** in the results can't be told apart. [S08, S09]

The good news is that most of the fix uses data Recast **already downloads and discards**: people in search results, crew in credits, death dates, collections, recommendations, next-episode dates. The five changes in §6 are mostly re-ranking and re-presenting, not new systems.

---

## 1. The app as a new user meets it

```
First launch → Account sheet (can't be dismissed): paste a TMDB v3 API key (+ optional v4 token)

Tabs:  Discover | Search | Lists
  Discover  toolbar: ⚙ Settings sheet · 👤 Account sheet (sign-in, API keys, create/delete lists, "Authorize List Access")
            rows of poster carousels (default: Trending Movies, Popular Movies, Trending TV, Popular TV); row title → See All grid
  Search    before typing: 3 random backdrop carousels · typing: 3-column poster grid (movies + TV only)
  Lists     signed out: "Log In" · signed in: Favorites / Watch Later / non-empty custom lists → grids

Title page  backdrop header · your 5 stars · tagline · overview · [Watch Trailer] · Videos ·
            facts + [Where to Watch] [Hide Spoilers] · (TV: Seasons) · Cast · Similar
            toolbar: ⊕ save menu · ⋯ (Share, IMDb Awards / Parental Guidance / Technical, Wikipedia, Website)
Season      episode rows (not tappable)
Person      photo · born · birthplace · department badge · full biography · "Known For" strip
```

---

## 2. What Recast does well (keep these)

1. **Failure handling is genuinely good.** If one section fails, the rest of Discover stays on screen with a Retry banner. Title pages get a full-page error with Try Again. Account actions update immediately, roll back if they fail, and confirm with a toast. Cached data is shown when TMDB is unreachable. Many TMDB clients spin forever or go blank. Keep this model while everything around it changes.
2. **Three tabs is the right number.** Discover / Search / Lists maps cleanly to browse / look up / keep. Don't add a fourth tab; fix what's inside these three.
3. **Spoiler controls exist, and the live preview is a nice touch.** Hiding character names and episode counts for TV is the kind of care that separates an enthusiast's app from a plain TMDB viewer. VoiceOver respects the redaction too (`RF/Views/Components/CastRowView.swift:75-85`). Relocate it (TTL-4); don't remove it.
4. **TV casts use aggregate credits**, with an episode count per person. That's the correct data source, and many clients get it wrong by showing only the latest season's cast.
5. **The save menu knows the current state.** One `MediaAccountModel` drives the ⊕ menu, the Add to List sheet and the rating, so the checkmarks are accurate everywhere.
6. **Native building blocks are used in the right places.** Each tab has its own navigation stack, so a deep exploration survives switching tabs. Empty and error states use `ContentUnavailableView`, sharing uses `ShareLink`, and sign-in uses `ASWebAuthenticationSession`. Search is live, debounced, and keeps its results when you leave the tab; tapping the Search tab again focuses the field.
7. **The accessibility groundwork is real.** Cards have combined labels ("Dune, Movie, rated 7.8 out of 10"). The rating control works with VoiceOver's adjust gesture. Headers carry header traits, some sizes scale with text, and the type badge moves under the title at accessibility sizes.
8. **Discover is data-driven.** Because rows are defined in `DiscoverListDefinition`, changing the defaults (DSC-2) is a one-line change. The architecture is sound even where the defaults aren't.
9. **The app is quiet.** No ads, no social feed, no engagement bait. Keep it that way.
10. **It looks good on the device.** In dark mode on iOS 26, Discover is poster-led and calm [S03]. Title headers make good use of the backdrop [S13, S17]. The toolbar buttons and the save and ⋯ menus use the system's glass and read as native [S15, S16]. Changes should keep this visual tone.
11. **Small things done right:** videos are ordered trailers first, official first, newest first. Where to Watch uses the device's region, has a distinct "not available in your region" state, and credits JustWatch.

---

## 3. Findings

### 3.1 First launch and onboarding

#### ONB-1 · The first screen is a developer credential form you can't dismiss
- **What the user experiences:** On first launch, the Account sheet opens over Discover. It shows "Setup Required", a key icon, and two password fields: "TMDB API Key (v3)" and "TMDB Access Token (v4)". Done is disabled and swipe-to-dismiss is blocked until a key is entered. The copy says to find the key "in your Account Settings on the TMDB website", with no link.
- **Why it matters:** A normal user has no TMDB account, let alone a developer API key. Getting one means creating an account, applying for API access and describing your "application". For that user, the app ends here. The users who do get through meet Recast as a developer tool before they've seen a single poster.
- **Importance:** **Critical** if Recast is meant for the public (it has a public TestFlight). Low if it is deliberately a bring-your-own-key tool.
- **Recommendation:** Ship an app-level read access token so browsing, search and title pages work with no setup. TMDB issues these per application, and the request code already prefers the read token over the v3 key. Make "Sign in with TMDB" an optional step that appears only when someone tries to save or rate. Keep custom credentials as an advanced setting for people building from source. If bring-your-own-key is a hard constraint (licensing or cost), turn it into a guided 60-second task: a "Get a free API key" button that opens TMDB's API page, one sentence explaining why, one field, and an immediate ✓ once the key is validated.
- **Confidence:** High that this blocks normal users. Whether to embed a token is a licensing and business decision.
- *Evidence:* `RF/Views/DiscoverView.swift:138`, `RF/Views/AccountView.swift:17-38, 189-214`. **✓ Seen** [S01]: on a clean install, this sheet is the first and only screen. The key fields sit below the explanation, and Done is greyed out.

#### ONB-2 · Custom lists need two credentials and two separate web authorizations, explained in API jargon
- **What the user experiences:** Signing in creates a TMDB session. Custom lists need more. First you paste a second credential into Account ("TMDB Access Token (v4)… required for mixed-media custom lists"). Only then does an "Authorize List Access" section appear, which opens a second TMDB approval page. Without the pasted token, the only mention of custom lists anywhere is that one footer.
- **Why it matters:** "v3", "v4", "mixed-media", "Access Token" and "Authorize" are API concepts, not user concepts. People will reasonably believe they're signed in and wonder why they can't make a list.
- **Importance:** High for anyone who wants lists.
- **Recommendation:** Make one "Sign in with TMDB" flow cover both. One approach: do the v4 approval, then convert it into a v3 session (TMDB provides `/authentication/session/convert/4`), so there's a single approval page. Never show version numbers in the UI.
- **Confidence:** High.
- *Evidence:* `RF/Views/AccountView.swift:81-144, 194-202`, `RF/Services/AuthManager.swift:155-190`.

#### ONB-3 · Error messages send users to "Settings", but credentials live in "Account"
- **What the user experiences:** A missing or invalid key produces "Please enter your TMDB API Key in Settings" or "Check your API key and access token in Settings." The gear icon opens Settings, which has no credential fields; they're behind the person icon. On top of that, the setup sheet only appears when the key is *empty*. With a mistyped or revoked key, the user lands on Discover's full-screen "Something Went Wrong", whose only button, Try Again, can never succeed.
- **Why it matters:** At the moment of failure, the app points the user to the wrong screen. A bad key is a dead end that sends the user looking in the wrong place.
- **Importance:** Medium–High.
- **Recommendation:** Treat a rejected key like a missing one: reopen the setup sheet, with the field highlighted and the reason shown ("TMDB didn't accept this key"). Move credentials into Settings (see NAV-1), or fix the wording, and give errors a button that opens the right sheet.
- **Confidence:** High.
- *Evidence:* `RF/Services/TMDBService.swift:194, 199`, `RF/Services/AuthManager.swift:194`, `RF/Views/DiscoverView.swift:138`. **✓ Seen** [S02]: the simulator still held the placeholder key the UI tests store, and the app showed exactly this dead end.

---

### 3.2 Navigation and information architecture

#### NAV-1 · Secondary features are scattered across four unrelated entry points
- **What the user experiences:**
  - **Settings** (gear icon, Discover tab only): appearance, which Discover rows to show, cache controls.
  - **Account** (person icon, Discover tab only): sign-in, API credentials, creating and deleting lists, authorizing list access.
  - **Spoiler settings:** only through a "Hide Spoilers" button on a title page.
  - **Lists:** browsed in the Lists tab, but created and deleted only in the Account sheet.
- **Why it matters:** People look for things where they use them. Someone in the Lists tab who wants a new list won't think of Discover → person icon. Someone who wants spoiler protection before starting a show won't find it in Settings. Two neighbouring toolbar icons (gear and person) for settings-like things forces a guess.
- **Importance:** High.
- **Recommendation:** Two homes.
  - **Settings**, one sheet: Appearance, Discover rows, Spoilers, Region, Advanced (custom credentials), and About with the TMDB credit.
  - **The Lists tab** owns everything about saved things: sign-in state and avatar in its toolbar, New List, rename/delete, removing items.

  Retire the separate Account sheet, or reduce it to profile and Sign Out, opened from Lists.
- **Confidence:** High that it's fragmented; the exact regrouping is subjective.
- **✓ Seen:** Settings [S05, S06] covers appearance, display toggles, a popularity slider, Advanced and the Discover rows. Account, seen on device but not reproduced, covers the profile, My Lists with Create New List, Log Out, and API Configuration fields that stay visible even when signed in.

#### NAV-2 · Movie and TV pages have no navigation title
- **What the user experiences:** Explore Movie → Actor → Movie → Actor, then long-press Back. The history menu lists every movie and TV page as a blank entry. Scroll down a title page and nothing in the navigation bar says which title you're on, while the cast and "Similar" rows look much the same on every title page.
- **Why it matters:** Deep sideways exploration is the app's best loop (§5.3). The back-history menu is the native tool for retracing it, and it's broken on exactly the screens that matter.
- **Importance:** Medium–High.
- **Recommendation:** Give title pages an inline navigation title that stays hidden while the header is visible and fades in once it scrolls away. Person pages already set a title; do the same scroll-linked fade there (PPL-5).
- **Confidence:** High.
- *Evidence:* there is no `.navigationTitle` in `RF/Views/MovieDetailView.swift` or `RF/Views/TVDetailView.swift`. **✓ Seen** [S14, S18]: once scrolled, the bar is just three glass buttons floating over video thumbnails and season posters. Nothing says you're on *Thor: Ragnarok* or *Friends*. (I didn't see the back-history menu itself.)

#### NAV-3 · You can browse full title pages inside a modal sheet
- **What the user experiences:** Account sheet → My Lists → a list → tap a poster, and a full title page opens inside the sheet. From there, Where to Watch opens a sheet on top of that sheet, and a trailer opens a third. "Done" at the root throws all of it away. Signed-out saving has a related problem: tapping Add to List on a poster opens the entire Account screen.
- **Why it matters:** Modals are for short, self-contained tasks. Browsing inside one breaks the user's sense of where they are and loses their place.
- **Importance:** Medium.
- **Recommendation:** Once lists live in the Lists tab (NAV-1), the sheet no longer needs list browsing. When a signed-out user tries to save, show a small, focused "Sign in to save" sheet.
- **Confidence:** High.
- *Evidence:* `RF/Views/AccountView.swift:93-109, 216-225`, `RF/Views/Components/PosterCard.swift:118-140`.

#### NAV-4 · "Similar Movies ›" has a chevron that does nothing
- **What the user experiences:** Section headers always draw a chevron. On Discover and Lists, tapping the header opens See All. On title pages, "Similar Movies" and "Similar Shows" draw the same chevron but aren't links.
- **Why it matters:** It teaches users that chevrons lie, which makes every other chevron less trustworthy.
- **Importance:** Medium.
- **Recommendation:** Draw the chevron only when the header is a link. Better still, make it a link: the See All screen can already page through `/recommendations`.
- **Confidence:** High.
- *Evidence:* `RF/Views/Components/SectionHeader.swift:13`, `RF/Views/MovieDetailView.swift:92`, `RF/Views/DiscoverView.swift:281-288`. **✓ Seen**: "Similar Movies ›" [S12, S14] and "Similar Shows ›" [S18] all draw the chevron.

#### NAV-5 · Discover can repeat your Favorites, Watchlist and custom lists from the Lists tab
- **What the user experiences:** Settings lets you add "My Favorites", "My Watchlist" and each custom list as Discover rows, so the same content appears in two tabs.
- **Why it matters:** Two places for the same thing dilutes both, and Discover's purpose drifts toward "everything". The effect is mild because it's opt-in.
- **Importance:** Low.
- **Recommendation:** Allow at most one "Your Watchlist" row on Discover (a reasonable "what should I watch?" shortcut) and drop the others from Discover settings.
- **Confidence:** Subjective.

---

### 3.3 Search

#### SRCH-1 · You can't search for a person
- **What the user experiences:** The field says "Search movies & TV shows". Type "Florence Pugh" and you get her films only where a title happens to match; otherwise you see "No Results for 'Florence Pugh'". TMDB's search does return her, and Recast decodes the person result and discards it.
- **Why it matters:** In this category, the person is the most common way in ("who's that actress from…?"). The empty state is actively misleading: it says TMDB has nothing. The only way to reach any person page is to find a title they appeared in first.
- **Importance:** **Critical.**
- **Recommendation:** Show people in results: a round headshot and a "Known for: Midsommar, Oppenheimer" line (taken from the `known_for` field already in the response). Add a scope control: All / Movies / TV / People. Keep TMDB's own ordering, which is by popularity and is usually right.
- **Confidence:** High.
- *Evidence:* `RF/ViewModels/SearchViewModel.swift:120-131`, `RF/Views/SearchView.swift:92`. **✓ Seen** [S10]: "No Results for 'Florence Pugh'. Check the spelling or try a new search." The system's default empty-state copy now blames the user's spelling for something the app filtered out.

#### SRCH-2 · Search results show no year and no type
- **What the user experiences:** Results are a three-column poster grid showing a title and a star score. The following pairs can only be told apart by their poster art:
  - "Dune" (1984) and "Dune" (2021)
  - "Fargo" the film and the series
  - "Shōgun" (1980) and (2024)
  - the UK and US versions of "The Office"
- **Why it matters:** Telling similar results apart is the first job of a results list. Posters are small, and remakes deliberately echo their originals.
- **Importance:** High.
- **Recommendation:** Show the year on every result, and mark TV ("TV · 2005–2013"). For search specifically, consider a list layout: small poster, title, year · type, and the top two names. It's denser and easier to scan than a poster grid, which is why lookup-focused apps tend to use it.
- **Confidence:** High for year and type; subjective for the list layout.
- *Evidence:* `RF/Views/SearchView.swift:57-77`. **✓ Seen**:
  - **"Dune"** [S08] returns three results titled just "Dune" (★ 7.8, ★ 6.2, ★ 7.4). *Dune: Prophecy*, a TV series, has no TV marker. *Anatomy of a Fall* appears with no hint why (it matches on the French original title, *Anatomie d'une chute*). The results that matched on an original or alternate title should show that title.
  - **"Fargo"** [S09] returns two results reading "Fargo ★ 8.3": the FX series and the 1997 TV pilot with Edie Falco. Only the poster art tells them apart.

#### SRCH-3 · Titles without posters are silently removed from search
- **What the user experiences:** Search for an obscure film, a festival short, a newly announced project or a foreign show without artwork, and you get "No Results", even though TMDB has it.
- **Why it matters:** Hiding poster-less titles is a reasonable curation choice for Discover. In search it's a correctness bug: users conclude the title doesn't exist.
- **Importance:** High.
- **Recommendation:** Keep poster-less results in search and give them a text placeholder (title on a tinted card). TMDB's ranking already pushes them toward the end.
- **Confidence:** High.
- *Evidence:* `RF/ViewModels/SearchViewModel.swift:122-124`. **Related, ✓ Seen** [S11]: a "poster" that is really a logo on a transparent background (*Avengers: Secret Wars*) renders with no card edge, so the title floats under empty space. A tinted card behind every poster would fix both cases.

#### SRCH-4 · Before you type, the Search tab is a second, random Discover
- **What the user experiences:** Search shows three carousels picked at random from ten (Trending, Popular, Now Playing…), in a different card style from Discover. They change on every launch, and their headers aren't tappable. There are no recent searches and no recently viewed items.
- **Why it matters:** People come to Search to look something up, often something they looked up before ("that actor from last night"). Random trending content is noise here and repeats Discover, and because it changes every time, there's nothing to build a habit around.
- **Importance:** Medium.
- **Recommendation:** Replace it with **Recently Viewed** (titles and people, the last 20 or so) and **Recent Searches** (tappable and clearable). Both are stored on the device, cheap to build, and directly support the exploration loop. Drop the random rows.
- **Confidence:** Subjective.
- *Evidence:* `RF/ViewModels/SearchViewModel.swift:61-115`. **✓ Seen** [S07]: the draw on the day was Upcoming Movies, Airing Today and Popular TV Shows.
  - **Airing Today** led with *Watch What Happens Live* and *The Tonight Show*: talk shows rated around 5.
  - **Popular TV Shows** led with a Hong Kong soap and an anime (TMDB's global popularity, with no region or language applied; DSC-4).
  - **Search's "Upcoming Movies"** isn't the same list as Discover's "Upcoming Movies": it includes *Resident Evil*, which Discover's Popular row dates September 16 and which already has a 7.3 rating. Two rows with the same name show different things on different tabs.

---

### 3.4 Title pages (movies and TV)

#### TTL-1 · The cast is more than a screen down; the page leads with media and your own rating
- **What the user experiences:** A movie page runs in this order:
  1. a 400-pt backdrop header
  2. your 5-star rating
  3. the italic tagline
  4. the full synopsis
  5. a full-width blue "Watch Trailer" button
  6. the Videos carousel
  7. Status / Budget / Revenue / Director, beside two small blue buttons
  8. **Cast**
  9. Similar Movies

  On a 6.1" iPhone, the cast starts well below the first screen; the January screenshot of *Psych* ends at "Videos". TV pages add Seasons above the cast.
- **Why it matters:** People open a title page with a predictable set of questions, roughly in this order:
  - Is this the right one (year, runtime, rating)?
  - Who's in it, and who made it?
  - Where can I watch it?
  - Is it any good?
  - What's it about?

  Recast's order serves someone browsing trailers instead. Everything above the cast is also the most skippable material: most users never rate on TMDB, taglines are marketing copy, and the trailer is reachable from anywhere on the page.
- **Importance:** High.
- **Recommendation:** Reorder the page:
  1. Header: title, year · runtime · content rating, genres, score
  2. One row of actions: Watchlist, Trailer, Share
  3. Where to Watch, inline
  4. Top-billed cast (about 10–15) with a "Cast & Crew" link
  5. A key-crew line: "Directed by…", "Written by…", or "Created by…" for TV
  6. Overview, cut to 3–4 lines with "more"
  7. Seasons (TV)
  8. Collection, if any
  9. Recommendations
  10. Videos
  11. Details: status, budget, revenue, original title and language, studios

  Move your own rating into the save menu, or to a small row next to the score.
- **Confidence:** High that the cast sits too low for this category; the exact order is subjective.
- *Evidence:* `RF/Views/MovieDetailView.swift:18-104`, `RF/Views/TVDetailView.swift:18-125`. **✓ Seen**:
  - **Movies** [S13, S14]: on *Thor: Ragnarok*, the first screen is backdrop, header, empty stars, tagline, overview, the blue "Watch Trailer" button, and the start of Videos. The cast begins about 1.4 screens down, and four faces fit across.
  - **TV** [S17, S18]: on *Friends*, the cast sits below Videos, the facts and the Seasons strip. Matthew Perry isn't among the four visible cast members, so you swipe to find him.
  - **Without a trailer** [S12]: on *Avengers: Secret Wars* the cast does reach the first screen, which shows how much the trailer block costs.

#### TTL-2 · Crew is nearly invisible, and what TV shows is wrong
- **What the user experiences:**
  - **Movies** show one crew fact, "Director: Name", as plain text you can't tap. Writers, composer, cinematographer and producers appear nowhere.
  - **TV pages** try to show a "Producer" row, chosen as the first crew member whose job is "Executive Producer". TV crew comes from aggregate credits, where each person has a `jobs` list rather than a single `job`, so this row most likely never appears. Even if it did, "the first executive producer" isn't the show's creator.
  - The show's creators (`created_by` in the details response) aren't read at all.
- **Why it matters:** "Who directed this? Who created this show? Who wrote it?" are core questions in the exploration loop, and director filmographies are how film fans navigate. The one crew name that is shown is a dead end.
- **Importance:** High.
- **Recommendation:** Read `created_by` for TV. Under the header, show a compact key-crew line where every name is tappable: director(s) and writer(s), or creators for TV. Put the full crew on the Cast & Crew screen, grouped by department (PPL-4). Every person name anywhere in the app should be a link.
- **Confidence:** High.
- *Evidence:* `RF/Views/MovieDetailView.swift:70-73`, `RF/Views/TVDetailView.swift:64-66`, `RF/Models/TVShow.swift` (no `created_by`). **✓ Seen**:
  - **TV** [S18]: *Friends* shows only "Status: Ended" and "Episodes: 228". There is no Producer row, as predicted, and no creators.
  - **Co-directors are dropped** [S12]: *Avengers: Secret Wars* shows "Director: Joe Russo" only. The code takes the *first* crew member whose job is Director, so the second director, Anthony Russo, disappears. The same thing will happen to every co-directed film (the Coens, the Daniels, Lord & Miller). Show all directors.

#### TTL-3 · Where to Watch is a small button next to the budget
- **What the user experiences:** "Where to Watch" is a 140-pt blue rectangle beside the facts block, below the video gallery, with the same visual weight as "Hide Spoilers". It opens a sheet of provider logos, which can't be tapped.
- **Why it matters:** "Can I watch this tonight, and where?" is one of the two most practical questions on the page, and it's the step from browsing to actually watching. Apps that own this question, such as Apple's TV app and JustWatch, answer it inline, near the top.
- **Importance:** High.
- **Recommendation:** Load providers together with the title details, in the same request (`append_to_response`), and show one inline row: "Stream on [logo][logo] · Rent or buy on [logo]". Tapping it opens the existing sheet. If nothing is available in the user's region, say so in one line rather than hiding the row.
- **Confidence:** High that it's buried; inline versus sheet is subjective.
- *Evidence:* `RF/Views/Components/MediaDetailComponents.swift:190-213`, `RF/Views/Components/WatchProvidersView.swift`. **✓ Seen** [S12, S14, S18]: two identical blue rectangles, "Where to Watch" and "Hide Spoilers", stacked beside Status and Budget. They're offered even for *Avengers: Secret Wars*, which comes out in December 2027. (I didn't see the sheet itself.)

#### TTL-4 · "Hide Spoilers" is an app-wide setting presented as a per-title action, with no way to peek
- **What the user experiences:** The button sits on every title page, next to Where to Watch. It opens "Spoiler Settings", which explains: "These settings apply to all movies and shows." Once redaction is on, nothing can be revealed; to read a single episode summary, you have to switch the setting off for the whole app.
- **Why it matters:** The label suggests "hide spoilers for this title", which would be a lovely feature for the one show you're midway through, but the reality is global. Giving a set-once preference the same weight as Where to Watch on every page over-promotes it. Without tap-to-reveal, the feature is punishing enough that people will turn it off.
- **Importance:** Medium.
- **Recommendation:** Move spoiler settings into Settings, and offer them once, in context, the first time someone opens a TV season. Make each redacted item tap-to-reveal. Per-show spoiler boundaries can come later, if ever (§7).
- **Confidence:** High.
- *Evidence:* `RF/Views/Components/MediaDetailComponents.swift:190-213`, `RF/Views/Components/SpoilerSettingsView.swift:15-21`.

#### TTL-5 · The star rating is prominent, imprecise, small, and can delete a rating by accident
- **What the user experiences:**
  - Five outlined stars sit directly under the header on every title page, whether or not you're signed in. Tapping them while signed out opens the Account sheet.
  - TMDB ratings run from 0.5 to 10 in half-point steps; Recast maps its 5 stars to 2/4/6/8/10.
  - A 7/10 given on the TMDB website therefore shows as 4 stars, and tapping the 4th star to "confirm" it deletes the rating.
  - Each star is a tap target of about 24 pt, roughly half the 44-pt minimum.
- **Why it matters:** Prime screen space goes to an action most users can't take and few will. The precision mismatch quietly corrupts real data.
- **Importance:** Medium.
- **Recommendation:** Move rating into the save menu ("Rate…" opening a sheet with a 10-point or half-star control), or into a compact row next to the TMDB score that appears only when signed in. Never delete on a repeat tap; provide an explicit "Remove Rating". Use 44-pt targets.
- **Confidence:** High.
- *Evidence:* `RF/Views/Components/InlineRatingView.swift:12-14, 21-27, 58-63`. **✓ Seen** [S12, S13, S17]: a grey capsule of five empty stars is the first thing under every header, including on an unreleased film nobody can have seen.

#### TTL-6 · Three scoring systems, and no indication of how many people voted
- **What the user experiences:**
  - The title header shows a ring reading "79%".
  - Poster cards show "★ 7.9" with an orange star; Search's suggestion cards show "★ 7.9" with a yellow star.
  - Your own rating is 1–5 stars, and list rows show no score at all.
  - A 10.0 from 3 votes looks identical to an 8.7 from 30,000.
- **Why it matters:** Mixed scales make scores harder to compare at a glance, and an unqualified score from a handful of votes misleads.
- **Importance:** Medium.
- **Recommendation:** Pick one format and use it everywhere: either TMDB's own percentage "User Score" or "★ 7.9", with one star colour. Hide or soften scores below roughly 50 votes ("Not enough ratings yet"), and show the vote count on title pages.
- **Confidence:** High on the inconsistency; the choice of format is subjective.
- *Evidence:* `RF/Views/Components/DetailHeaderView.swift:101-130`, `RF/Views/Components/PosterCard.swift:97-108`, `RF/Views/Components/BackdropCard.swift:80-89`. **✓ Seen**: a "76%" ring on *Thor: Ragnarok* [S13], then "★ 7.1" on its Similar row [S14], "★ 7.3" in yellow on Search's cards [S07], and five outline stars for your own rating.

#### TTL-7 · Missing data shows up as junk text
- **What the user experiences:** On unreleased, obscure or newly added titles you'll see:
  - "Unknown" as the date
  - runtime as "N/A", or "0h 0m" when TMDB reports 0, or "0h 45m" for short runtimes
  - "1 Seasons" and "0 Seasons"
  - "0 eps" on season cards
  - a red "0%" score ring on unrated titles (poster cards already hide 0.0 for exactly this reason; the header doesn't)
  - an "Overview" heading above an empty paragraph
- **Why it matters:** Each one is small. Together they make the data feel wrong, and for a reference app, trust is the product.
- **Importance:** Medium.
- **Recommendation:** Leave unknown fields out instead of printing placeholders. Format runtimes as "45m" or "2h 5m", and pluralize properly. For unrated titles, show "No ratings yet" or nothing. Hide empty sections. For unreleased movies, say "Coming 6 Mar 2027" rather than a date plus "N/A".
- **Confidence:** High.
- *Evidence:* `RF/Utilities/DateUtils.swift:33`, `RF/Views/MovieDetailView.swift:143-148`, `RF/Views/TVDetailView.swift:27, 99`, `RF/Views/Components/DetailHeaderView.swift:118`, `RF/Views/Components/MediaDetailComponents.swift:146-163`. **✓ Seen**:
  - *Avengers: Secret Wars* [S12] shows a "0%" ring next to "Dec 15, 2027" and "0h 0m". Read literally, the header says a film nobody has seen scores zero and lasts no time.
  - "1 items" appears under a custom list in both Settings [S06] and Account.

#### TTL-8 · Franchises and "what to watch next" are weak
- **What the user experiences:** A Harry Potter, Mission: Impossible or Marvel page doesn't say it belongs to a series, which entry it is, or link to the others. "Similar Movies" comes from TMDB's `/similar` endpoint, which matches on genre and keywords and often surfaces loosely related titles. TMDB's `/recommendations`, which is based on what viewers actually watch together and is noticeably better, is wired into the code but never used.
- **Why it matters:** "Which one is this, and what's the order?" is a top franchise question, and the answer is already in the movie details response (`belongs_to_collection`).
- **Importance:** High for franchise titles, which are a large share of what people look up.
- **Recommendation:** Read `belongs_to_collection` and show a "Part of the X Collection" card that opens the series in release order (one extra request). Switch the row to recommendations, falling back to similar titles when it's empty, and call it "More Like This".
- **Confidence:** High.
- *Evidence:* `RF/ViewModels/MovieDetailViewModel.swift:48`, `RF/ViewModels/TVDetailViewModel.swift:48`, `RF/Models/Movie.swift` (no collection field), `RF/Services/TMDBService.swift:29-30`. **✓ Seen** [S14]: "Similar Movies" for *Thor: Ragnarok* are *The Flintstones in Viva Rock Vegas* (★ 4.8), *Cars* and *Dawn of the Dead*. That's the strongest single argument for switching to recommendations. There's no link to the other Thor films or the MCU anywhere on the page.

#### TTL-9 · The trailer appears twice, and videos play as a web page
- **What the user experiences:** "Watch Trailer" plays the first video, which is also the first card in the Videos carousel directly below. Every video opens youtube.com in an in-app Safari sheet: mobile YouTube web, not the YouTube app, with no Picture in Picture and a separate sign-in.
- **Why it matters:** The duplicate wastes space near the top of the page, and the web player feels second-rate compared with the YouTube app most users already have.
- **Importance:** Medium.
- **Recommendation:** Offer one trailer control: a play button on the header backdrop, or "Trailer" in the action row. Start the Videos carousel at the second video and move it further down. Open videos through the system so the YouTube app handles them when it's installed (Safari otherwise).
- **Confidence:** High for removing the duplicate; subjective for how videos should open.
- *Evidence:* `RF/ViewModels/MovieDetailViewModel.swift:26-28`, `RF/Views/Components/MediaDetailComponents.swift:166-188`, `RF/Views/Components/SafariView.swift`. **✓ Seen** [S13, S17]: "Watch Trailer" sits directly above a Videos row whose first card is "Official Trailer" (*Thor*) and the series trailer (*Friends*). The full-width blue button is the most saturated element on the page.

#### TTL-10 · Useful facts are hidden in the ⋯ menu as web links
- **What the user experiences:** ⋯ holds Share, then IMDb "Awards", "Parental Guidance" and "Technical Details", a Wikipedia search, and the official website, all opened as web pages in a sheet. There is no content rating (PG-13, TV-MA) anywhere in the app.
- **Why it matters:** Content rating is one of the most-asked facts, especially by parents, and TMDB provides it. A Parental Guidance menu item that opens IMDb's mobile site is the opposite of a native answer. The Wikipedia link goes through a search URL, so it lands on a list of search results about as often as on the article.
- **Importance:** Medium.
- **Recommendation:** Show the content rating in the header line. Keep the IMDb and Wikipedia links, but group them in a "Links" section at the bottom of the page: easier to find than ⋯, and honest that they lead to the web. Give Share its own toolbar button.
- **Confidence:** Subjective.
- *Evidence:* `RF/Views/Components/MediaDetailComponents.swift:215-262`. **✓ Seen** [S16]: Share, then Awards, Parental Guidance, Technical Details, Wikipedia and Website, all in one menu. Nothing says that five of the six leave the app.

#### TTL-11 · Title pages wait for the slowest request and show only a spinner
- **What the user experiences:** A title page shows a spinner until the details, credits, videos and similar titles have all arrived (plus external IDs for TV), even though the card you tapped already had the title, poster and backdrop.
- **Why it matters:** Navigation in a reference app should feel instant. The first paint is held up by the least important data.
- **Importance:** Medium.
- **Recommendation:** Draw the header immediately from the tapped card, by passing the title, poster and backdrop along with the navigation, then fill in sections as they arrive. Combine the requests into one with `append_to_response=credits,videos,recommendations,watch/providers,release_dates`.
- **Confidence:** High.
- *Evidence:* `RF/ViewModels/MovieDetailViewModel.swift:40-63`.

#### TTL-12 · Toolbar icons are forced white, and the save icon's meaning is unclear
- **What the user experiences:** The ⊕ and ⋯ icons are hard-coded white; the back chevron isn't. Over a bright backdrop, or in light mode after scrolling past the header, they'll have weak or no contrast. That's especially true on iOS 18, which the app supports and which has no glass backing for toolbar buttons. Separately, ⊕ turns into ✓ when the title is in any list, which reads more like "watched" than "saved".
- **Why it matters:** Controls that disappear against the background can't be used, and an ambiguous icon makes people hesitate before saving.
- **Importance:** Medium.
- **Recommendation:** Let the system tint toolbar items (glass on iOS 26, the standard bar on 18). Make Watchlist the one-tap primary action with a bookmark icon that fills when saved, and put Favorites and custom lists in a secondary menu.
- **Confidence:** **Verify in light mode** (contrast); subjective (icon choice).
- *Evidence:* `RF/Views/Components/MediaDetailComponents.swift:45, 51, 248`. **Seen in dark mode only** [S13, S14]: on iOS 26 the glass backing keeps the white icons legible over bright backdrops and over scrolled content. Light mode and iOS 18 are still unchecked. The menus themselves look good [S15, S16]; the ⊕ menu offers "Add to Favorites / Add to Watch Later / Add to Meow meow…", so the icon is the only part that's unclear.

---

### 3.5 TV

#### TV-1 · A TV page can't answer the questions TV viewers ask
- **What the user experiences:** The header shows the premiere date ("Jul 7, 2006") and "8 Seasons". The facts show "Status: Ended" and an episode count. There's no network, no creator, no span of years, no date for the last or next episode, and no episode length.
- **Why it matters:** TV viewers ask: Is it still running? When's the next episode? Where does it air? Who made it? How long are episodes? TMDB's details response already includes `next_episode_to_air`, `last_episode_to_air`, `networks`, `created_by`, `episode_run_time` and `in_production`. None of them is read. This is the biggest gap between the movie and TV experiences.
- **Importance:** High.
- **Recommendation:** Header line: "2006–2014 · 8 seasons · USA Network", or "2022– · Returning". Add a "Next episode: S3E5 'Title' · Thu 16 Oct" row when there is one (with the title hidden if the spoiler setting is on), otherwise "Last aired…". Put the creators in the key-crew line (TTL-2).
- **Confidence:** High.
- *Evidence:* `RF/Models/TVShow.swift:3-46`, `RF/Views/TVDetailView.swift:21-68`. **✓ Seen** [S17, S18]: *Friends* reads "Sep 22, 1994 · 10 Seasons · Comedy", then "Status: Ended · Episodes: 228". There's no "1994–2004", no NBC, no Crane & Kauffman, and no episode length.

#### TV-2 · Season navigation doesn't scale to long-running shows
- **What the user experiences:** Seasons appear as a sideways strip of posters. "Specials" (season 0), when it exists, comes first, and unaired seasons say "0 eps". For a show with 30+ seasons you swipe a long way to reach the latest, which is usually the one you want.
- **Why it matters:** The most likely target is the last thing in the strip, behind the least likely one.
- **Importance:** Medium.
- **Also, ✓ Seen** [S18]: the Seasons strip starts flush against the left edge of the screen. Every other row on the page (Videos, Cast, Similar Shows) is inset to line up with its heading. The seasons scroll view drops the page's padding without adding it back inside, unlike the cast row.
- **Recommendation:** Put regular seasons first and Specials last, and show the year under each ("Season 4 · 2019"). Start the strip scrolled to the latest aired season, or use a vertical list for shows with many seasons. Hide zero episode counts. Give the strip the same inset as the other rows.
- **Confidence:** High.
- *Evidence:* `RF/Views/TVDetailView.swift:79-110`. **✓ Seen** [S18]: *Friends* opens on "Specials · 39 eps", ahead of Season 1.

#### TV-3 · Episodes are a dead end
- **What the user experiences:** The season screen lists episodes with a still image, title, date, runtime and a 3-line synopsis, but the rows aren't tappable. You can't read the full synopsis or see guest stars, the episode's director and writer, or its rating. The season synopsis is cut to 4 lines with no way to expand it. The bar title shows the series name, so the season you're in appears only in a header that scrolls away.
- **Why it matters:** "Who's the guest star in this episode?" is a classic second-screen question and squarely in this app's territory.
- **Importance:** Medium.
- **Recommendation:** Add an episode screen: still image, full synopsis, air date, runtime, rating, guest stars, director and writer (all from TMDB's episode endpoint with credits). Let the season synopsis expand. Title the screen "Season 3".
- **Confidence:** Subjective on how deep the episode screen should go; high that a non-tappable row with truncated text is a dead end.
- *Evidence:* `RF/Views/SeasonDetailView.swift:34-41, 71, 77-155`.

---

### 3.6 People, cast and crew

#### PPL-1 · The person page doesn't answer "what else have they been in?"
- **What the user experiences:** Under the biography, a section called "Known For" shows *every* acting credit in one sideways strip, newest first:
  - Unreleased and announced projects come first.
  - Talk-show and awards-show appearances (credited as "Self") are mixed in.
  - No card shows a year.

  Crew credits are thrown away entirely. A director's page shows only their cameos, or nothing, and a composer's page is just a biography.
- **Why it matters:** This page is the payoff of the app's best loop. "Known For" promises the handful of things you'd recognize; instead you get every credit in date order, browsable only sideways and with no dates to orient by. For prolific actors (100–300 credits) it's effectively unusable. For directors, writers and composers the page is empty. And because crew names aren't tappable anywhere, you can't currently reach those people anyway.
- **Importance:** **Critical.**
- **Recommendation:**
  1. A real **Known For** row: the person's ~10 most-voted credits, excluding talk, news and awards shows and "Self" appearances, matched to the department they're known for.
  2. Below it, a vertical **Filmography** grouped by year (newest first, with an "Upcoming" group on top). Each row shows a small poster, title, year, character or job, and episode count for TV.
  3. A segmented control (Acting / Directing / Writing / Production / …) built from the crew credits already in the response, defaulting to the person's main department.

  Extra filters aren't needed; good defaults are.
- **Confidence:** High.
- *Evidence:* `RF/ViewModels/PersonDetailViewModel.swift:41-57`, `RF/Views/PersonDetailView.swift:84-138`. **✓ Seen** [S19]: Matthew Perry's "Known For" begins with *The One About Matthew Perry*, *Hollywood Demons* and *Matthew Perry: A Hollywood Tragedy* (documentaries about him), then a credit as "Self (archive footage)". Sorting newest-first puts posthumous tributes and archive appearances first. *Friends*, *The Whole Nine Yards* and *17 Again* are somewhere off to the right. (I haven't seen a director's page yet; it would show only their acting credits.)

#### PPL-2 · The biography pushes the filmography off-screen
- **What the user experiences:** The full biography is shown untruncated. In the January screenshot of David Harbour, biography fills everything from the header to the tab bar, and the filmography is somewhere below. Biographies sourced from Wikipedia often run five to ten paragraphs and end with a licence notice.
- **Why it matters:** The filmography is the reason most people open the page, and it starts out of sight.
- **Importance:** High.
- **Recommendation:** Show four lines with "More" (expanding in place or in a sheet), so the filmography is visible without scrolling.
- **Confidence:** High.
- *Evidence:* `RF/Views/PersonDetailView.swift:73-82`, `rc2 screenshots/actor_profile.PNG`. Severity varies with the person. Matthew Perry's TMDB biography is short, so Known For does reach the first screen [S19]; long Wikipedia-sourced biographies like David Harbour's bury it entirely.

#### PPL-3 · No age, and people who have died look alive
- **What the user experiences:** The header shows "Born: Apr 10, 1975" and a birthplace. The date of death is downloaded but never shown, so a deceased actor's page looks like a living person's. There's no current age, and no age at the time of a given film.
- **Why it matters:** "Is she still alive? How old is he?" are among the most common person lookups. Age at release is one of the small touches that makes Callsheet feel smart.
- **Importance:** Medium.
- **Recommendation:** "Born 10 Apr 1975 (age 51)", or "1931–2016 (aged 84)". Later, optionally, show age at release on filmography rows and in the cast row where it's interesting (child actors, for example).
- **Confidence:** High.
- *Evidence:* `RF/Models/Person.swift:8`, `RF/Views/PersonDetailView.swift:45-56`. **✓ Seen** [S19]: the header says "Born: Aug 19, 1969 · Williamstown, Massachusetts, USA · Acting", while the biography directly beneath it begins "(August 19, 1969 – October 28, 2023)". The page contradicts itself within an inch.

#### PPL-4 · Long casts are a single sideways strip, and there is no "Full Cast & Crew"
- **What the user experiences:** Title pages show the entire cast in one sideways row of 80-pt circles. Movie casts often run 50–150 people, and aggregate casts of long-running shows run to hundreds. There's no See All, no crew list, and no way to search the cast. Names are cut to one line at 90 pt ("Benedict Cumberb…").
- **Why it matters:** Finding "the guy who played the bartender" means swiping through dozens of faces with truncated names. This is where the app most needs density and doesn't have it.
- **Importance:** High.
- **Recommendation:** Keep the strip but stop it at the top-billed ~15, ending with a "See All" card, and add a "Cast & Crew" link to the header. That screen is a vertical list (photo, name, character or job, episode count): Cast first, then crew grouped by department (Directing, Writing, Production, Sound, Camera…), with a search field. The same screen works for TV's aggregate credits.
- **Confidence:** High.
- *Evidence:* `RF/Views/Components/CastRowView.swift`, `RF/ViewModels/MovieDetailViewModel.swift:56-57`. **✓ Seen** at the *default* text size:
  - names are cut off: "Robert Downe…", "Ebon Moss-Ba…" [S12], "Chris Hemswo…" [S14]
  - so are character names: "Victor von Doo…", "Reed Richards…", "Sue Storm / Inv…" [S12], "Bruce Banner /…" [S14]
  - four people fit across the screen, so in a 50-plus cast you can see under 10% of it at a time [S14, S18].

#### PPL-5 · Smaller person-page issues
- **What the user experiences, and what to do:**
  - **The name appears twice**: in the navigation bar and in the large header (✓ Seen [S19], "Matthew Perry" twice within 100 pt). Show the bar title only after the header scrolls away, the same pattern as NAV-2. *(High confidence.)*
  - **The "Acting" badge looks tappable but isn't.** It's a blue-tinted capsule styled like a filter chip. Make it plain secondary text, or the default choice in PPL-1's segmented control. *(High confidence.)*
  - **The spoiler setting leaks.** Character names hidden on a title page's cast row are visible one tap later on the actor's page. Apply the setting there too, at least for TV credits. *(High confidence; low importance.)*
  - **Context is lost.** Arriving from a title, the page doesn't point out that title's credit. A small touch: pin "In *Psych* as Gus · 121 episodes" at the top when you came from *Psych*. *(Subjective.)*
- **Importance:** Low.

---

### 3.7 Lists and account

#### LST-1 · The Lists tab shows lists but can't manage them
- **What the user experiences:** In Lists you can browse Favorites, Watch Later and custom lists, and open each as a grid. You can't create a list, rename or delete one, remove an item, reorder, or sort. Creating and deleting lists happens in the Account sheet (Discover → person icon). Removing an item means opening its title page and using the ⊕ menu.
- **Why it matters:** The tab that's about your saved things can't change them, so every edit becomes a detour.
- **Importance:** High.
- **Recommendation:**
  - In the Lists toolbar: "+" for New List, and the account avatar.
  - On items in a list: swipe-to-remove or a context-menu "Remove" (a list layout makes swipe actions natural).
  - In a list's toolbar: Rename, Delete, Sort (Date Added / Title / Release / Rating), and a Movies/TV filter.
- **Confidence:** High.
- *Evidence:* `RF/Views/ListsView.swift`, `RF/Views/ListDetailView.swift`, `RF/Views/AccountView.swift:81-120`. **✓ Seen** [S20]: the Lists tab has no toolbar at all. There's no "+", no Edit, and no way to reach your account; there's only the large "Lists" title above the rows.

#### LST-2 · Empty lists disappear
- **What the user experiences:** The Lists tab shows only lists that already contain something. Create a list in the Account sheet, go to the Lists tab, and it isn't there.
- **Why it matters:** Users conclude that creating the list failed. And an empty list is exactly where adding begins.
- **Importance:** Medium–High.
- **Recommendation:** Always show every list. For an empty one, show a single placeholder card: "Add titles with the bookmark on any title page."
- **Confidence:** High.
- *Evidence:* `RF/ViewModels/ListsViewModel.swift:102-110`.

#### LST-3 · Custom lists may appear in the save menu but fail when used without list authorization
- **What the user experiences:** The ⊕ menu also loads lists created on the TMDB website. Adding a title to one goes through an endpoint that needs the separate list authorization from ONB-2. For a signed-in user who hasn't done that step, I expect the add to fail with a toast that blames "your API key and access token in Settings".
- **Why it matters:** The menu offers an action that can't succeed, and then sends the user to the wrong screen to fix it.
- **Importance:** Medium.
- **Recommendation:** ONB-2's single sign-in resolves it. Until then, when lists aren't authorized, replace the custom lists in the menu with one "Enable lists…" item.
- **Confidence:** **Verify on device.**
- *Evidence:* `RF/ViewModels/MediaAccountModel.swift:121-129, 196-216`, `RF/Services/TMDBService.swift` (`makeRequest`, `perform`).

#### LST-4 · Lists aren't sorted by when you added things, and the preview and See All disagree
- **What the user experiences:** The Favorites and Watch Later preview rows are sorted by TMDB's internal ID (roughly when the title was added to TMDB, not when you saved it), and include only the first page of movies and of TV. Tapping the header opens a view split into Movies and TV, in TMDB's default order: oldest saved first. The thing you saved a minute ago can end up at the far end of both.
- **Why it matters:** "What did I just save?" is the most common reason to open a list.
- **Importance:** Medium.
- **Recommendation:** Request account lists newest-first by date added (`sort_by=created_at.desc`), and use that order in both the preview and See All. Keep movies and TV mixed in See All, with an optional filter.
- **Confidence:** High.
- *Evidence:* `RF/ViewModels/ListsViewModel.swift` (`combined`), `RF/ViewModels/DiscoverViewModel.swift:269-271`, `RF/Views/AccountView.swift:318-357`.

#### LST-5 · One list, three names
- **What the user experiences:** The watchlist is called "Watch Later" in the Lists tab, the ⊕ menu and the toasts; "Watchlist" on its own See All screen; and "My Watchlist" as a Discover row. Favorites likewise appears as both "Favorites" and "My Favorites".
- **Why it matters:** Users wonder whether these are different lists.
- **Importance:** Medium.
- **Recommendation:** Use "Watchlist" everywhere; it's TMDB's term, and what users see on the website.
- **Confidence:** High.
- *Evidence:* `RF/Models/TMDBList.swift:85`, `RF/Views/AccountView.swift:313`, `RF/Models/DiscoverSettings.swift:199`. **✓ Seen**: "Watch Later" as the Lists tab heading [S20], "Add to Watch Later" in the save menu [S15], and "My Watchlist" and "My Favorites" in Settings [S06].

#### LST-6 · The MOVIE/TV badge eats the title
- **What the user experiences:** In mixed rows, a text badge sits beside the title. In the January screenshot (standard 140-pt cards), titles were cut to "The Shaw…" and "Avatar: Fire a…". In Compact View today (85-pt cards), the badge leaves room for three or four letters: "The…", "Obse…", "Hop…", "Toy…", "The Sha…" [S20]. Every movie in Watch Later is unreadable by title; you have to recognise the poster.
- **Why it matters:** The title is the most important text on the card, and it's losing almost all its space to a label. On a list of your own saved things, you shouldn't have to guess what you saved.
- **Importance:** Medium.
- **Recommendation:** Drop the badge from the title line. Put the type in the subtitle ("Movie · 1994"), or as a small overlay on a corner of the poster. In Compact View, give titles two full lines.
- **Confidence:** High.
- *Evidence:* `RF/Views/Components/PosterCard.swift:72-91`, `rc2 screenshots/user_lists.PNG`. **✓ Seen** [S20].

#### LST-7 · One carousel per list wastes space and doesn't scale
- **What the user experiences:** Each list gets a full poster row, whatever its size. Favorites (one film) and *Meow meow* (one show) each take a full-height row that's three-quarters empty, while Watch Later runs off the right edge [S20]. No row says how many items it holds. With more custom lists, the tab becomes a long vertical scroll of mostly empty strips, and the fifth list sits several screens down.
- **Why it matters:** The Lists tab is an index of your collections. Its main questions are "what lists do I have?" and "what's in each?" A stack of carousels answers neither well: it hides counts, scatters sparse lists across the screen, and makes the list you want hard to find.
- **Importance:** Medium.
- **Recommendation:** Show the lists as rows. Each row gets a small fan of three posters, the name, a count and the last-updated date ("Watchlist · 23 · updated today"), with Watchlist and Favorites pinned on top. Opening a list shows its contents (with sort and remove from LST-1). Apple Music's library and Letterboxd's lists both use this pattern. It also gives empty lists (LST-2) a natural place to appear.
- **Confidence:** Subjective.
- *Evidence:* `RF/Views/ListsView.swift` (`SimpleMediaSection`). **✓ Seen** [S20].

---

### 3.8 Discover and Settings

#### DSC-1 · Dates without years
- **What the user experiences:** Movie cards on Discover, See All grids and Lists show release dates as month and day only, such as "January 20" or "September 23". That works for Upcoming, but it's meaningless for Popular, Top Rated, Favorites or a Watchlist: *The Shawshank Redemption* shows "September 23" (screenshot). Search shows no date at all (SRCH-2).
- **Why it matters:** Without a year, a date can't tell a 1994 classic from a release next month.
- **Importance:** Medium–High.
- **Recommendation:**
  - Already released: show the year ("1994").
  - Upcoming and recent lists: "20 Jan".
  - More than about six months away: "20 Jan 2027".

  Apply the same rule everywhere, including TV ("2016" or "2016–2025").
- **Confidence:** High.
- *Evidence:* `RF/Utilities/DateUtils.swift:38-45`, used in `RF/Views/DiscoverView.swift:242`, `RF/Views/CategoryView.swift:32`, `RF/Views/ListsView.swift:147`, `RF/Views/ListDetailView.swift:32`. **✓ Seen** [S20]: in the current build, *The Shawshank Redemption* (1994) is still "September 23". It sits one row above "August 26", "May 13", "March 4" and "June 17", which are 2026 releases, so the dates don't tell you which titles are old and which are new.

#### DSC-2 · Discover's defaults are four overlapping rows, with the most distinctive lists switched off
- **What the user experiences:** A new user sees Trending Movies, Popular Movies, Trending TV Shows and Popular TV Shows. Trending and Popular overlap heavily, so many posters appear twice. Upcoming, Recent and Top Rated exist but are off by default. The developer's own screenshot has Upcoming and Recent at the top.
- **Why it matters:** The first impression of Discover is repetition, and its best rows go unseen.
- **Importance:** Medium.
- **Recommendation:** Default to: Trending (movies and TV), In Theaters / Recent Movies, Upcoming Movies, New & Returning TV, and one Top Rated row. Don't repeat a title across rows on the same screen; show it only in the first row that contains it.
- **Confidence:** Subjective.
- *Evidence:* `RF/Models/DiscoverSettings.swift:316-334`.

#### DSC-3 · Settings exposes developer controls
- **What the user experiences:**
  - An "Upcoming Popularity Threshold" slider, from 0 to 100, over an internal TMDB metric.
  - An Advanced section showing cache hit rate and memory and disk usage, with six cache-lifetime pickers and Clear All Cache.
  - Discover row editing in a list that's permanently in edit mode, with custom checkmark buttons, calendar menus and drag handles.
- **Why it matters:** Users can't reason about "popularity 10" or cache lifetimes; each of these knobs is a question the app should have answered itself. They also bury the settings people actually need (which rows to show, spoilers).
- **Importance:** Medium.
- **Recommendation:** Remove the threshold and pick a good default. Remove the cache section, keeping at most a "Clear Cache" button under Advanced. Give Discover rows their own "Discover Rows" screen with standard toggles and an Edit button for reordering.
- **Confidence:** High.
- *Evidence:* `RF/Views/SettingsView.swift:47-187, 190-271`. **✓ Seen** [S05, S06]:
  - On iOS 26, the stepped slider draws a hundred tick marks under its track.
  - "Advanced ›" looks like a link to another screen, but it expands in place.
  - The Lists editor is a permanent edit-mode list mixing checkmark circles, blue calendar icons and drag handles, with a footer explaining how to use it.

#### DSC-4 · No region or language
- **What the user experiences:** Requests to TMDB don't say which country or language the user is in. Release dates, "Upcoming", "Now Playing", titles and overviews are TMDB's defaults (US and English), while Where to Watch uses the device's region. A UK user can be told a film is "upcoming" based on its US date while it's already streaming for them.
- **Why it matters:** Dates and availability that don't match where you live make the app feel wrong.
- **Importance:** Medium.
- **Recommendation:** Send the device's language (falling back to English when an overview is missing) and region with requests. On title pages, show the local release date. This is already on the roadmap.
- **Confidence:** High.
- *Evidence:* `RF/Services/TMDBService.swift` (`queryItems`). **✓ Seen**:
  - *Thor: Ragnarok* is dated "Oct 2, 2017" [S13]: TMDB's primary release date, which matches neither its US (3 Nov 2017) nor UK (24 Oct 2017) theatrical release.
  - Search's Popular TV row leads with a Hong Kong soap [S07]: global popularity, with no region applied.

#### DSC-5 · Discover is a wall of identical carousels
- **What the user experiences:** Every section looks the same: bold header, chevron, 140-pt posters, title, sometimes a date. No row says why it's worth looking at (in theaters now, new this week, coming Friday), and nothing is featured.
- **Why it matters:** It isn't wrong; it's readable and fast. But it makes Discover feel like an index of TMDB rather than something with a point of view.
- **Importance:** Low–Medium.
- **Recommendation:** Cheap ways to differentiate: context lines ("Opening Friday", "New episodes this week"), wider backdrop-style cards for one featured row (Search already has a good `BackdropCard`), and no repeats across rows (DSC-2). Avoid auto-advancing hero carousels and autoplay.
- **Confidence:** Subjective.
- **✓ Seen** [S03]: with your rows (Upcoming first), Discover already feels more purposeful than the defaults would. In Compact View, though, two-line titles cut off early: "Coven Acad…", "The Final Pr…", "Minerva Aca…", "Renegade I…". Compact mode trades away more legibility than it gains.

---

### 3.9 Images and missing artwork

#### IMG-1 · Missing artwork looks broken
- **What the user experiences:** A title without a backdrop gets a flat 400-pt grey block at the top of its page. A missing poster becomes a solid grey rectangle in the header, and episode stills and season posters fall back to grey too. Poster cards elsewhere get a nicer frosted placeholder with an icon, so the inconsistency itself reads as "failed to load".
- **Why it matters:** Obscure titles are exactly the ones people look up in a reference app, and they're the ones that look broken.
- **Importance:** Medium.
- **Recommendation:** When there's no backdrop, fill the area with the poster, blurred and scaled up (or a gradient sampled from it). When there's no poster, use a text card (title and year on a tinted background) everywhere. Give people the same treatment: initials on a tinted circle.
- **Confidence:** High.
- *Evidence:* `RF/Views/Components/DetailHeaderView.swift:22-30, 55`, `RF/Views/SeasonDetailView.swift:19-22`.

---

### 3.10 Accessibility and Dynamic Type

#### A11Y-1 · Fixed sizes cut off or clip text at larger text sizes
- **What the user experiences:**
  - The title-page header has a fixed height of 400 pt, and the title is allowed to shrink to 65% of its size. At accessibility text sizes, content is likely to overflow upward under the navigation bar, and shrinking text defeats the purpose of the setting.
  - Search's suggestion cards are 280×160 with a one-line title.
  - "Where to Watch" and "Hide Spoilers" are fixed 140-pt buttons with small caption text.
  - Cast cells are 90 pt wide with one-line names.
  - The MOVIE/TV badge starts at 8 pt.
  - Rating stars are about 24-pt targets (TTL-5).
- **Why it matters:** People who raise their text size get truncated or clipped text exactly where the app is most dense.
- **Importance:** Medium.
- **Recommendation:** Let the header grow with its content (a minimum height, not a fixed one). Stop shrinking titles. Allow two lines in cast cells and backdrop cards, use standard system button sizing, and make the badge at least caption2. Test at accessibility size 3.
- **Confidence:** **Verify on device.**
- *Evidence:* `RF/Views/Components/DetailHeaderView.swift:18, 43, 67, 98`, `RF/Views/Components/BackdropCard.swift:77, 103`, `RF/Views/Components/MediaDetailComponents.swift:207`, `RF/Views/Components/CastRowView.swift:34, 63`, `RF/Views/Components/PosterCard.swift:19`.

---

### 3.11 Platform conventions

#### PLT-1 · Sheet controls are inconsistent, and Spoiler Settings has a Cancel that doesn't cancel
- **What the user experiences:** Settings, Account and Add to List close with "Done". Where to Watch closes with ✕ on the right. Spoiler Settings has ✕ on the left *and* ✓ on the right, but its toggles save instantly, so ✕ doesn't undo anything.
- **Why it matters:** A cancel button that doesn't cancel breaks a basic promise. Inconsistent close controls make every sheet a small puzzle.
- **Importance:** Low–Medium.
- **Recommendation:** A sheet whose changes apply immediately gets a single close or Done button. Use ✕ plus ✓ only where ✕ actually discards changes.
- **Confidence:** High.
- *Evidence:* `RF/Views/Components/SpoilerSettingsView.swift:133-150`.

#### PLT-2 · On its most important screen, the app feels web-like
- **What the user experiences:** A full-width, saturated blue "Watch Trailer" button. Fixed blue rectangles for "Where to Watch" and "Hide Spoilers". A hand-drawn blue "Log In with TMDB" button. Every outside destination (YouTube, IMDb, Wikipedia) opens in an in-app Safari sheet. Pages show a full-page spinner instead of content arriving progressively.
- **Why it matters:** Each is fine on its own. Together, the title page reads more like a responsive website than an iOS app. ✓ Seen [S13, S14]: against the glass toolbar and the native menus, the three saturated blue buttons are the only elements that don't look like iOS. They carry less important actions than the cast below them.
- **Importance:** Medium.
- **Recommendation:** Use system button styles (prominent or glass) in a compact action row. Hand YouTube links to the system so the app opens. Render progressively (TTL-11). Show a preview when long-pressing posters, and add swipe actions in lists.
- **Confidence:** Subjective.

#### PLT-3 · iOS 26 conventions aren't adopted yet
- **What the user experiences:** Search is an ordinary tab with a search field at the top, rather than iOS 26's dedicated search tab. The tab bar doesn't shrink while scrolling.
- **Why it matters:** The dedicated search tab in particular would make Search feel like the system's own lookup, though this matters less than the content problems above.
- **Importance:** Low.
- **Recommendation:** Adopt both; they're already on the roadmap.
- **Confidence:** Subjective.

#### PLT-4 · iPad is a stretched iPhone
- **What the user experiences:** Grids are fixed at three columns (about 250-pt posters on a 13" iPad). Overviews and biographies run the full screen width, and title-page sections are phone-sized strips.
- **Why it matters:** Huge posters and very long text lines waste the screen and are harder to read.
- **Importance:** Low, given the iPhone focus.
- **Recommendation:** Let grids add columns to fit the width, and cap text at a readable width. Hold off on a sidebar layout.
- **Confidence:** High.

#### PLT-5 · No About screen and no TMDB credit
- **What the user experiences:** The app never mentions TMDB as its data source (JustWatch is credited). There's no About screen with version, privacy or feedback information.
- **Why it matters:** TMDB's terms require apps to credit it ("This product uses the TMDB API but is not endorsed or certified by TMDB", with their logo). Users also benefit from knowing where the data comes from.
- **Importance:** Low for UX, but required.
- **Recommendation:** Add an About section in Settings with the version, TMDB credit, a privacy note and a feedback link.
- **Confidence:** High.

---

### 3.12 Features users may never discover

| Feature | Where it lives | Why it's missed | Suggestion |
|---|---|---|---|
| Add to List / Share from any poster | Long-press | No hint; the menu has only these two items [S04], and "Add to List" opens a sheet | Keep; add Watchlist and Favorite directly in the menu |
| See All for a row | Tapping the row title | Only a small chevron hints at it | Fine; fix the false chevrons (NAV-4) |
| Spoiler protection | "Hide Spoilers" on title pages | Not in Settings | Move to Settings (TTL-4) |
| Extra Discover rows, date ranges | Settings → Lists → calendar icon | Off by default, jargon | Better defaults (DSC-2) |
| Parental guidance, awards, technical details | ⋯ → IMDb website | Hidden in a menu | Content rating inline, plus a Links section (TTL-10) |
| Creating and deleting lists | Account sheet | Wrong place | Lists tab (LST-1) |
| Custom list authorization | Account sheet, only after pasting a v4 token | Invisible otherwise | Fold into sign-in (ONB-2) |
| Clearing your rating | Tap the current star | Invisible, and easy to do by accident | Explicit "Remove Rating" (TTL-5) |
| Offline cached data | Automatic, silent | You can't tell you're seeing old data | Subtle "Offline: showing saved data" banner |
| Re-tapping Search to focus the field | Tab bar | Invisible, but harmless | Fine; the iOS 26 search tab later |

**Already in the code but never shown to users:**
- people in search results (decoded, then discarded)
- crew credits for titles and people (downloaded, mostly discarded)
- the date of death
- the recommendations endpoints
- "Now Playing" and "Airing Today" lists (supported by the loader but absent from Discover's row definitions)
- `ListsViewOrder` (read, never written)

---

## 4. Movie and TV, side by side

| Question the user brings | Movie page | TV page |
|---|---|---|
| Is this the right one? | Title, full release date (TMDB's primary date, not your local one), runtime, genres | Title, premiere date, season count ("1 Seasons") |
| Who made it? | One director, not tappable (co-directors dropped) | Nothing (✓ seen on *Friends*) |
| Who's in it? | Whole cast, one strip, below the fold | Aggregate cast with episode counts: better data, same layout |
| Still running? Next episode? | n/a | Status text only; no next or last episode |
| Where can I watch it? | Button → sheet | Button → sheet |
| How long is it? | Runtime | Not shown |
| Content rating | Not shown | Not shown |
| Part of a series? | No collection; "Similar" offers *Cars* for a Thor film | Seasons strip, with Specials first and flush to the screen edge |
| Drill deeper | n/a | Season → episodes (dead end) |

The two pages share one template, which keeps the app consistent. But the template was shaped around movies, so TV inherits the movie questions and misses its own.

---

## 5. Stepping back

### 5.1 What Recast seems to believe its core job is

Judging by where the effort went:

- **Discover** is the first tab and the most elaborate part of the app. It has 12 row definitions, adjustable date ranges, a popularity threshold, a compact mode, separate date and rating toggles for movies and TV, custom lists as rows, and a cache with a separate lifetime for each category.
- **Account and lists** are the second-largest investment: two sign-in flows, support for both TMDB list systems, a membership check against every list, and list creation and deletion.
- **The title page** leads with your rating and the trailer.
- **The person page** is the smallest screen in the app, and search can't find people at all.
- **The README** describes the product as "fast discovery, rich detail views, watchlist workflows, and custom list management."

Recast believes its job is **a browsable TMDB catalog with a list-keeping layer**: see what's trending, open it, watch the trailer, save it to a TMDB list.

### 5.2 Is that the right core job?

Not as the centre of the product.

- **Browsing what's popular is the most crowded job on the phone.** Every streaming app's home screen, Apple's TV app, JustWatch and Letterboxd all do it, with real availability or real personal taste behind it. A carousel of TMDB popularity is the weakest version of that job.
- **Managing TMDB lists is a niche.** It needs a TMDB account, which most people don't have, and in Recast it sits behind the heaviest friction in the app.
- **Fast, trustworthy answers are the job this category is good at.** Callsheet built a business on instant answers about a title and the people in it, and on effortless movement between them, often from the couch, mid-episode. That job has no strong default app: IMDb's app is heavy with ads, and streaming apps list four cast names. It's also where TMDB's data is genuinely excellent.

The better core job is therefore **lookup and exploration first**. Discovery should come out of exploration (an actor's filmography is the best recommendation engine there is), and lists should be a lightweight place to put things (a watchlist), not a management feature.

Recast doesn't need to drop Discover or Lists. It needs to stop treating them as the product, and give the title → person → title loop the investment Discover got.

Callsheet's approach is instructive without being something to copy. As I read it, Callsheet is built for speed to an answer: one search for titles and people, title pages where cast and crew are the main course, actor ages relative to the title, spoiler controls for TV, and saving reduced to lightweight pins.

Other apps have converged on related patterns:
- **IMDb:** a dedicated full cast & crew page, and filmographies grouped by role, with years.
- **Letterboxd:** "Directed by" in the film header, with Cast / Crew / Details tabs.
- **Apple's TV app:** availability near the top.

Recast can take the principle (answers first, people are first-class, saving is light) and keep its own identity in the details. Its strengths fit that identity: reliability, quietness, spoiler care, and native feel.

### 5.3 The strongest user loop

**The "who is that?" loop:** Search or title → cast and crew → person → filmography → title → … It has two exits: **save** it (watchlist) or **watch** it (where to watch).

It's the strongest loop for four reasons:
- it feeds itself, because every page raises the next question
- it's what TMDB's data does best
- it works without any account
- it's the natural source of discovery ("oh, she was in that? add it")

The secondary loop, Discover → title → Watchlist → later, Lists → Where to Watch, is fine. It's simply less distinctive.

### 5.4 Where the loop breaks down

| Stage | What should happen | What happens now | Findings |
|---|---|---|---|
| *Precondition* | Open the app and use it | A credential wall | ONB-1 |
| Enter | Type a person or a title and tell results apart instantly | People can't be found; no year or type; obscure titles missing; no recents | SRCH-1–4 |
| Title | See who's in it and who made it at a glance | Cast below the fold; crew absent; names truncated | TTL-1, TTL-2, PPL-4 |
| Person | Recognize them, see their notable work, then everything by year | Biography wall; every credit in one sideways strip with no years; no crew; no age | PPL-1–3 |
| Next title | Jump in and stay oriented | Works, but the back history has no titles | NAV-2 |
| Come back | Return to what you looked at earlier | No recently viewed | SRCH-4 |
| Exit: save | One tap | ⊕ menu → choose; inconsistent names; lists hard to manage | TTL-12, LST-1–5 |
| Exit: watch | Availability visible on the page | Small button → sheet | TTL-3 |

---

## 6. Five changes that would most improve the product without dramatically increasing scope

**Before anything else: decide how people get past the API key (ONB-1, ONB-2).** If Recast is for the public, this comes first; nothing below matters to someone who never gets past the key screen. If bring-your-own-key is deliberate, at least make it a guided, linked, validated one-minute task, and fold list access into a single sign-in.

1. **Make the person page a real filmography.**
   - A genuine Known For row (top credits by votes, without talk shows or "Self" appearances).
   - Then a full filmography grouped by year, with a year on every row.
   - An Acting / Directing / Writing / … switch built from crew data that's already downloaded.
   - Biography cut to four lines; age and date of death shown.

   *Fixes PPL-1, -2, -3, -5. Scope: one screen, no new data sources.*
2. **Make Search find everything, and tell results apart.**
   - People in results, with "known for".
   - Year and type on every result; obscure, poster-less titles kept.
   - An All / Movies / TV / People switch.
   - Before typing: Recently Viewed and Recent Searches.

   *Fixes SRCH-1–4 and supports NAV-2. Scope: one screen plus a small on-device history; the data is already in the response.*
3. **Rebuild the title page around lookup, and give TV its facts.**
   - **Order:** header (year · runtime · content rating, or a year span · network for TV) → action row (Watchlist, Trailer, Share) → Where to Watch inline → top cast plus tappable key crew (Created by for TV) → a Cast & Crew screen → overview, cut to a few lines → Seasons → Collection → More Like This (recommendations) → Videos → Details.
   - **TV:** next and last episode, network, episode length.
   - **Data:** no junk placeholder text; one combined request, with the header drawn immediately.

   *Fixes TTL-1–3, -6–9, -11, TV-1, PPL-4. Scope: medium. Mostly rearranging; the new pieces are the Cast & Crew screen and the collection card.*
4. **Give saved things one home, and settings another.**
   - **The Lists tab** becomes rows of lists with counts instead of a stack of carousels, and owns sign-in, New List, rename and delete, swipe-to-remove, and sorting by date added.
   - Empty lists stay visible, and "Watchlist" is the only name.
   - **One sign-in** also authorizes lists.
   - **Settings** becomes the single place for preferences, including Spoilers (with tap-to-reveal), with the developer controls removed and an About section with the TMDB credit.

   *Fixes NAV-1, -3, LST-1–5, -7, DSC-3, ONB-3, TTL-4, -5, PLT-5. Scope: medium; mostly moving existing UI.*
5. **Sweep for trust and orientation.**
   - Years instead of bare month and day.
   - No false chevrons; navigation titles on title, season and person pages.
   - 44-pt tap targets, flexible sizes for Dynamic Type, and decent placeholders for missing artwork.
   - Better Discover defaults.
   - Region and language sent with requests.

   *Fixes DSC-1, -2, -4, NAV-2, -4, IMG-1, A11Y-1, TV-2, LST-6, PLT-1. Scope: many small changes, each under a day except region and language.*

Changes 1–3 repair the core loop. Change 4 removes friction from its exits. Change 5 makes the whole thing feel trustworthy.

---

## 7. Tempting additions that should NOT be built (now, or possibly ever)

- **Watched-episode tracking, progress, or "Up Next".** The TV pages invite it, but it's a different product (TV Time, Sequel and Trakt already exist). TMDB has no way to store watched state, so it would need its own sync and safeguards against losing data. Showing next-episode dates (TV-1) delivers most of the value.
- **Social features:** reviews, comments, friends, activity feeds. Letterboxd owns this space, and TMDB's reviews are sparse.
- **A personalized "For You" engine.** Recast knows almost nothing about each user. TMDB's recommendations on title pages, plus the filmography loop, do the job better.
- **More Discover configuration.** Discover already has more knobs than most media apps (date ranges, thresholds, separate movie and TV toggles, compact mode). Improve the defaults instead, and resist building a filter builder (genre × year × rating × provider); JustWatch and Reelgood exist.
- **An in-app video player or embedded YouTube.** It brings policy friction for little gain over handing off to the YouTube app.
- **Content scraped from IMDb** (trivia, goofs, detailed parental guides, awards). There's no API, scraping is brittle, and it risks IMDb's terms. Link out instead.
- **The "Trending today" widget on the roadmap.** People don't glance at trending. If there's ever a widget, it should be "your Watchlist: new on streaming or coming this week", and only after the core loop is fixed.
- **Release or availability notifications.** Genuinely valuable, but they need a server or reliable background refresh. Not now.
- **An iPad sidebar redesign** before the iPhone flows are right. Do flexible grid columns and readable text widths only.
- **Per-show spoiler boundaries ("I'm on S2E4").** Appealing, but ship tap-to-reveal first and see whether the existing spoiler settings get used.
- **More appearance options** (themes, densities beyond compact mode).

**Triage of the roadmap's "Ideas under consideration":**
- **Do:** language and region; recent searches (expanded into Recently Viewed); favorite/watchlist from the poster context menu; the iOS 26 search tab.
- **Already exists:** the Share button (it's in the ⋯ menu); promote it to the toolbar.
- **Do the cheap version only:** iPad, flexible grids.
- **Don't:** the widget.

---

## 8. Quick wins (each well under a day)

- Year on every card and search result; bare month and day only in upcoming and recent rows (DSC-1, SRCH-2).
- Remove placeholder text: "Unknown", "N/A", "0h 0m", "1 Seasons", "0 eps", the "0%" ring, the empty Overview heading (TTL-7).
- Show the chevron only on headers that are links (NAV-4).
- Navigation titles on movie, TV and season pages (NAV-2, TV-3).
- Show the date of death and the person's age (PPL-3).
- Cut the biography and overview to a few lines with "More"; make the season synopsis expandable (PPL-2, TTL-1, TV-3).
- Use the recommendations endpoint for "More Like This" (TTL-8).
- Remove the duplicate trailer button (TTL-9).
- Use "Watchlist" everywhere (LST-5).
- Show empty lists (LST-2).
- Sort list previews by date added (LST-4).
- Fix the error messages that point to Settings, and reopen the setup sheet when TMDB rejects a key (ONB-3).
- Show every director, not just the first one (TTL-2).
- Inset the Seasons strip to line up with the other rows (TV-2).
- "1 item" / "2 items" (TTL-7).
- Give the spoiler sheet a single Done button (PLT-1).
- Remove the popularity slider and the cache controls (DSC-3).
- Specials last, latest season visible first (TV-2).
- Better default Discover rows (DSC-2).
- Add an About section with the TMDB credit (PLT-5).
- 44-pt star targets; stop deleting a rating when its star is tapped again (TTL-5).

---

## Appendix A: Findings index

"Seen" means the finding was confirmed in the device or simulator screenshots. "Code" means it rests on the source alone. "Status" lists the commits on `ux/lookup-first` that addressed each finding (October 2026; see `reference/plans/ux-pass-2026-10.md`).

| ID | Finding | Importance | Confidence | Seen | Status |
|---|---|---|---|---|---|
| ONB-1 | Credential wall on first launch | Critical (public) | High | ✓ S01 | Fixed: `0442bef` |
| ONB-2 | Two credentials, two authorizations, jargon | High | High | Code | Fixed: `29f62df` |
| ONB-3 | Errors point to Settings; a bad key is a dead end | Medium–High | High | ✓ S02 | Fixed: `a893434` |
| NAV-1 | Secondary features scattered across four places | High | High / Subjective | ✓ S05, S06 | Fixed: `fcf1ab6` `4d869ff` `a893434` |
| NAV-2 | No navigation titles on title pages | Medium–High | High | ✓ S14, S18 | Fixed: `fb3e234` `84d1567` `e3d5de3` |
| NAV-3 | Browsing title pages inside a modal sheet | Medium | High | Code | Fixed: `4d869ff` `2a4b310` |
| NAV-4 | "Similar" headers have a chevron that does nothing | Medium | High | ✓ S14, S18 | Fixed: `cee8c2b` `189d9ea` |
| NAV-5 | Discover repeats the Lists tab | Low | Subjective | ✓ S06 | Not changed (D8) |
| SRCH-1 | People can't be searched | Critical | High | ✓ S10 | Fixed: `07fcfb0` |
| SRCH-2 | No year or type in results | High | High | ✓ S08, S09 | Fixed: `3cfde23` |
| SRCH-3 | Poster-less titles dropped; logo "posters" render as empty space | High | High | ✓ S11 (logo) | Fixed: `07fcfb0` `2d2b444` |
| SRCH-4 | Random rows instead of recents; a second "Upcoming Movies" | Medium | Subjective | ✓ S07 | Fixed: `ddf1ae8` `fdd4bc3` |
| TTL-1 | Cast below the fold; page leads with media and rating | High | High / Subjective | ✓ S13, S14, S17 | Fixed: `a18e2fb` |
| TTL-2 | Crew invisible; TV shows no creator; co-directors dropped | High | High | ✓ S12, S18 | Fixed: `6256d36` `df5dd90` `1fce611` |
| TTL-3 | Where to Watch buried | High | High | ✓ S14 | Fixed: `9007d96` |
| TTL-4 | App-wide spoiler setting shown as a per-title action; no reveal | Medium | High | ✓ S14 (button) | Fixed: `4ae55c3` `fcf1ab6` `a18e2fb` |
| TTL-5 | Rating widget: prominent, imprecise, small, deletes on repeat tap | Medium | High | ✓ S12, S13 | Fixed: `8cae644` |
| TTL-6 | Three scoring systems; no vote count | Medium | High | ✓ S07, S13, S14 | Fixed: `313a8c5` `20f7c07` |
| TTL-7 | Missing data shows as junk text ("0%", "0h 0m", "1 items") | Medium | High | ✓ S06, S12 | Fixed: `8655010` `313a8c5` `009bf5a` |
| TTL-8 | No collections; "Similar" is poor | High | High | ✓ S14 | Fixed: `b8f4ab7` `189d9ea` |
| TTL-9 | Trailer shown twice; videos open as a web page | Medium | High / Subjective | ✓ S13, S17 | Fixed: `8eadc3a` |
| TTL-10 | Facts hidden in the ⋯ menu as web links; no content rating | Medium | Subjective | ✓ S16 | Partly, `dc0361d`: content rating added; ⋯ menu unchanged (D8) |
| TTL-11 | Page waits for every request; spinner only | Medium | High | Code | Fixed: `7474b9b` |
| TTL-12 | White toolbar icons; ambiguous save icon | Medium | Verify (light mode) | Dark mode fine | Fixed: `2bfad98` `5bbde8c` `b540a79` |
| TV-1 | No next episode, network, creator or year span | High | High | ✓ S17, S18 | Fixed: `df5dd90` `4519828` `a18e2fb` |
| TV-2 | Seasons: Specials first; strip misaligned; doesn't scale | Medium | High | ✓ S18 | Fixed: `8655010` `2d85916` `9d501a6` |
| TV-3 | Episodes are a dead end | Medium | Subjective | Code | Fixed: `e3d5de3` `4daf4ea` |
| PPL-1 | Filmography: newest-first firehose, no years, no crew | Critical | High | ✓ S19 | Fixed: `7d93462` `3b11cbb` `64a0c9f` |
| PPL-2 | Biography pushes the filmography off-screen | High | High | Jan screenshot; varies | Fixed: `fb3e234` |
| PPL-3 | No age; death date not shown | Medium | High | ✓ S19 | Fixed: `dca3ae5` |
| PPL-4 | Long casts in one strip; names cut off at default size | High | High | ✓ S12, S14, S18 | Fixed: `e14a73a` |
| PPL-5 | Duplicate name, fake chip, spoiler leak, lost context | Low | Mixed | ✓ S19 | Fixed: `64a0c9f` `fb3e234` `1ebafb7` |
| LST-1 | Lists tab can't manage lists (no toolbar at all) | High | High | ✓ S20 | Fixed: `4d869ff` `c9cdb5f` |
| LST-2 | Empty lists disappear | Medium–High | High | Code | Fixed: `a4ed0e5` `5db6cb3` |
| LST-3 | Custom lists may fail to save without list authorization | Medium | Verify | Code | Fixed: `ed55642` `29f62df` |
| LST-4 | Not sorted by date added; preview and See All disagree | Medium | High | Code | Fixed: `a4ed0e5` `c9cdb5f` |
| LST-5 | Watch Later / Watchlist / My Watchlist | Medium | High | ✓ S06, S15, S20 | Fixed: `fcbc650` |
| LST-6 | Type badge cuts titles to 3–4 letters | Medium | High | ✓ S20 | Fixed: `e40b330` |
| LST-7 | One carousel per list: wasted space, no counts | Medium | Subjective | ✓ S20 | Fixed: `5db6cb3` |
| DSC-1 | Dates without years | Medium–High | High | ✓ S20 | Fixed: `426605a` |
| DSC-2 | Overlapping defaults; best rows off | Medium | Subjective | ✓ S06 | Not changed (D8) |
| DSC-3 | Developer controls in Settings | Medium | High | ✓ S05, S06 | Bugs only, `2ef2725` (D8) |
| DSC-4 | No region or language | Medium | High | ✓ S07, S13 | Fixed: `068f0fa` |
| DSC-5 | Wall of identical carousels; compact titles cut off | Low–Medium | Subjective | ✓ S03 | Partly, `e40b330`: compact titles; a featured row is a follow-up |
| IMG-1 | Missing artwork looks broken | Medium | High | Partly (S11) | Fixed: `2d2b444` `807d23c` |
| A11Y-1 | Fixed sizes clip or cut off text at large sizes | Medium | Verify | Default size ✓ (PPL-4) | Fixed: `4b99704` `92edf3f` `e40b330` `8cae644` `e14a73a` |
| PLT-1 | Inconsistent sheet controls; a Cancel that doesn't cancel | Low–Medium | High | Jan screenshot | Fixed: `f2036c3` |
| PLT-2 | Web-like interactions on the title page | Medium | Subjective | ✓ S13, S14 | Fixed: `24af87f` |
| PLT-3 | iOS 26 search tab and shrinking tab bar | Low | Subjective | ✓ S07 | Not changed (D2) |
| PLT-4 | iPad is a stretched iPhone | Low | High | Code | Fixed: `0009f97` |
| PLT-5 | No About screen or TMDB credit | Low (required) | High | ✓ S05, S06 | Fixed: `aa7f3b7` |

**Still worth a look on device:** light mode (TTL-12), a large text size (A11Y-1), an empty list and a list's See All screen (LST-2, LST-4), a director's person page such as Taika Waititi (PPL-1), a Season screen (TV-3), the Where to Watch sheet (TTL-3), and the back-history menu (NAV-2).

## Appendix B: Evidence screenshots

All screenshots are in [`ux-audit/`](ux-audit/). S01–S02 are from the simulator (iPhone 17, iOS 26.3). S03–S20 are from Airy (iPhone Air, iOS 26, dark mode, signed in), 6 October 2026.

| | | | |
|---|---|---|---|
| <img src="ux-audit/s01-first-launch-setup.jpg" width="160"><br>**S01** First launch | <img src="ux-audit/s02-invalid-key-error.jpg" width="160"><br>**S02** Rejected key | <img src="ux-audit/s03-discover.jpg" width="160"><br>**S03** Discover | <img src="ux-audit/s04-poster-context-menu.jpg" width="160"><br>**S04** Poster long-press |
| <img src="ux-audit/s05-settings-top.jpg" width="160"><br>**S05** Settings | <img src="ux-audit/s06-settings-lists.jpg" width="160"><br>**S06** Settings › Lists | <img src="ux-audit/s07-search-empty-state.jpg" width="160"><br>**S07** Search, empty | <img src="ux-audit/s08-search-dune.jpg" width="160"><br>**S08** "Dune" |
| <img src="ux-audit/s09-search-fargo.jpg" width="160"><br>**S09** "Fargo" | <img src="ux-audit/s10-search-florence-pugh.jpg" width="160"><br>**S10** "Florence Pugh" | <img src="ux-audit/s11-search-secret-wars.jpg" width="160"><br>**S11** "Avengers: Secret Wars" | <img src="ux-audit/s12-secret-wars-page.jpg" width="160"><br>**S12** Unreleased title |
| <img src="ux-audit/s13-thor-top.jpg" width="160"><br>**S13** Thor: Ragnarok | <img src="ux-audit/s14-thor-scrolled.jpg" width="160"><br>**S14** Thor, scrolled | <img src="ux-audit/s15-thor-save-menu.jpg" width="160"><br>**S15** ⊕ menu | <img src="ux-audit/s16-thor-more-menu.jpg" width="160"><br>**S16** ⋯ menu |
| <img src="ux-audit/s17-friends-top.jpg" width="160"><br>**S17** Friends | <img src="ux-audit/s18-friends-scrolled.jpg" width="160"><br>**S18** Friends, scrolled | <img src="ux-audit/s19-matthew-perry.jpg" width="160"><br>**S19** Matthew Perry | <img src="ux-audit/s20-lists-tab.jpg" width="160"><br>**S20** Lists tab |
