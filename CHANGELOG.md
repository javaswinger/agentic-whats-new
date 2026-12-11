# Changelog

## 1.0.0 (2026-12-11)

First version that builds and works on the iPhone, ready for everyday use.

- The New list refreshes on opening at most every 12 hours instead of 6, to spend fewer Watchmode credits. Pulling down still refreshes at once
- Disney+, HBO Max, Paramount+ and Peacock join the five apps: their icons show in New, Find it and Settings, and they're selected the first time the app runs. `scripts/fetch_app_icons.sh` downloads their icons. Names and numbers were checked against Watchmode's and TMDB's US lists; channel versions (such as HBO Max via Amazon Prime) don't count
- Find it: the text box and a Find button are always shown at the top, as in TV Remote, and the keyboard opens when you first open the tab. Before, the search field was hidden until you pulled the screen down
- App icon: a video camera on a tripod with a yellow star on its body, in TV Remote's teal, with dark and tinted versions. Drawn by `scripts/make_app_icon.swift`; the user chose it from three film-strip and three camera concepts. A first icon (a TV with sparkles) went in to fix the build, which failed without one

## 0.1.0 (2026-12-09)

First version.

- **New:** titles added in the last 7, 14 or 30 days to the services you choose (Watchmode), grouped by day, with scores. Filter to movies or series; pull down to refresh
- **Find it:** extracted from TV Remote (TMDB search, US services from JustWatch), without the remote. Scores now include Metascore, Metacritic user score and Letterboxd alongside Rotten Tomatoes and IMDb
- **Where to watch:** every US service that has the title, each a link to the title on that service (Watchmode), including services we don't have
- **Settings:** editable list of services (starting with Netflix, Hulu, Prime, Apple TV and YouTube), days to show, key status, clear saved data
- Caching to stay inside the free limits: the New list at most every 6 hours, scores and links for a day
- Unit tests with sample replies, run with `scripts/test.sh`
