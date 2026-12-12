# Build journal

Source material for an article on building this app with Claude agentic coding. Newest entry at the bottom.

## 2026-12-09: Phase 1, from the Claude mobile app (about 30 minutes)

**Tried**
- Started from Google's ratings line (Tomatometer, Popcornmeter, IMDb, Metascore and user score, Letterboxd) as the target.
- Researched sources: TMDB can filter by service but knows release dates, not when a title arrived on a service. Watchmode has a releases feed by service. MDBList returns every score in Google's line from one call. The Letterboxd API is by request only. OMDb lacks most of the scores, and TV Remote had already found it returns no Rotten Tomatoes scores.
- Claude couldn't reach Watchmode's site from its workspace, so it read Watchmode's official npm SDK for the exact parameters and fields. MDBList's source names were confirmed from an open-source client and from TV Remote's working code.

**Changed course three times during the build**
- Claude started a fresh app, then the user asked it to use the latest TV Remote source. That repo was now at v1.1.0, with tests and a working Find it. The new app switched to its keys, apps, colors and test setup.
- "The search can be extracted": Find it's code moved over nearly unchanged instead of being rewritten (an earlier Watchmode-based search was dropped).
- "Where to watch… a link even if not in my [list]": TMDB only names services, so links come from Watchmode's per-title sources. At 2 credits a title, they load only for cards scrolled into view and are kept for a day.

**Built**
- v0.1.0: New, Find it and Settings tabs; caching sized to the free limits; 9 tests (14 cases) with sample replies.
- Written without a compiler (Claude's workspace has no Xcode). Two likely compile problems were caught on review: a callback reading the main-thread store from background tasks, and a double-optional from `try?`.

**Next:** first build and test run on the Mac; check whether Watchmode's releases include older titles newly added to a service, not just premieres.

## 2026-12-12: Six changes after using it (v1.1.0)

**Tried**
- The user sent six changes: service icons in Settings, results that match the chosen services, full descriptions, a verdict icon, a star average, and empty spaces for missing scores.
- Checked real replies before coding. Watchmode's service list already includes a logo for all 239 services. MDBList's reply for "It's Florida, Man" has null for Tomatometer and Letterboxd, and a Popcornmeter with no count.

**Surprises**
- The request about titles "I cannot watch" named the New tab, but New already kept only the chosen services. Find it was the one showing everything, so that is where the filter went.
- Because a score can come without its count, the total is sometimes too low. It shows "2,612+ Ratings" in that case.
- The verdict icon is drawn as text, and the list started its divider lines at the first text it found, so they moved. Seen only in a screenshot.

**Decisions**
- The verdict comes from the stars instead of its own cut-offs, so a title can't show 4 stars and "maybe".
- Find it hides other titles behind a button instead of dropping them, since a search for an exact title with no result would look broken.
- Yellow is a darker gold in light mode, where plain yellow is hard to see.

**Checked:** New, Settings and the title card in screenshots from the Simulator with real data (the card in light and dark). Find it's filter was checked on a real search, but not its button on screen.

**Later the same day:** the dot beside each score only showed good, mixed or bad, so a card of middling scores had the same yellow dot five times. It's now a circle filled to match the score, with the same colors.

**Bug found on the iPhone:** opening a title said "TMDB isn't working right now", and Try Again didn't help. TMDB was fine. Checking all 77 titles in the list found one, Garfield, with TMDB id 0 from Watchmode; the app looked up title 0, and reported the "not found" reply as an outage. The same title had been stuck on "Loading scores…" in an earlier screenshot, and Claude had missed it. Now 0 counts as unknown, the title is found by its IMDb id, and "not found" has its own message.

**New list simplified:** with stars in place, the line of individual scores was noise, so it's gone from the list. Stars and verdict icons are larger, with the number of ratings below the stars.

**A title with character:** the tab titles are now in Limelight, an Art Deco cinema font the user picked. "New in 14 days" became "What's New", with the days on a small line below.

**A second app icon:** after a day with the camera icon, the user didn't like it and asked Gemini for ideas. Gemini answered in words, with prompts for an image generator. Claude drew its three ideas in code instead, in the app's own colors, and added a fourth based on the Limelight font. Claude recommended the calendar as the clearest at small sizes; the user chose the play button with the sparkle, which was also Gemini's recommendation. All four are kept in `docs/icon-concepts/`.

## 2026-12-12: Writing it up for LinkedIn

- The user asked for two articles, as for TV Remote: a general one and a technical one with a diagram of how the app works. Claude re-read the two TV Remote articles for voice and structure, then drafted both as shared docs from this journal, the prompts and the code.
- The diagram is drawn once and used twice: in the doc, and as `docs/article/how-it-works.png` for uploading to LinkedIn.
- Checking the draft against the repo corrected five sentences, including one that blamed the user for missing the Garfield clue. Only Claude had seen that screenshot.
- The user took both drafts without changes. Making the general article's picture from app screens showed a bug nobody had noticed: the tab bar and card links were iOS blue, not teal. `.tint(Color.accentColor)` on the tab view overrode the app's own accent color. Earlier screenshots had drawn each screen without the tab bar, so they came out teal and hid it.
- Seeing the details page in the article picture, the user spotted that its heading repeated the name at the top of the card. It now says "Show Details" in Limelight (v1.1.2), and the picture was redone. Claude had used "Show Details" for movies too; the user pointed out it could be either, so movies say "Movie Details".
- One heading for both after all: the user preferred "Streaming Details", since everything in the app is streamed (v1.1.3).
- Asked to put the stars "in the Show Details line" to save space, Claude started moving them into the heading. The user stopped it: the stars should move up only when the description is short. They now fill the empty space beside the verdict icon, and stay above the scores when the description is long. Claude also wrongly said the stopped change hadn't touched any files; it had, and the next edit failed because of it.
- The general article was posted: https://www.linkedin.com/pulse/what-should-we-watch-tonight-building-whats-new-claude-rick-evans-uuydc/
- So was the technical one: https://www.linkedin.com/pulse/whats-new-under-hood-rick-evans-bi1tc/
