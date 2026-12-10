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
