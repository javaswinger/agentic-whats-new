# Changelog

## 1.1.3 (2026-12-12)

- The page for a title is headed "Streaming Details", for movies and series alike
- Title cards are shorter when the description is: the stars move up beside the verdict icon. With a long description they stay right above the individual scores

## 1.1.2 (2026-12-12)

- The page for a title is headed "Movie Details" or "Show Details" in Limelight, like the tabs, instead of repeating the title's name

## 1.1.1 (2026-12-12)

- Fixed: the tab bar and the links on title cards were iOS blue instead of the app's teal
- `docs/article/`: a diagram of how the app works and a picture of three screens, for the articles

## 1.1.0 (2026-12-12)

- **Stars:** all of a title's scores averaged into five stars (five full stars is 100%, to the nearest half), with the total number of ratings. "+" means a site gave a score without its count
- **Verdict** under each poster: green check (4 stars or more, watch), yellow minus (3 or 3½, maybe), red minus-circle (less, don't bother). None if there are no scores. Icons are Font Awesome 4.7
- **Find it** shows titles on your services; a button shows the rest. New already showed only your services
- Settings: any service shows its icon when it's switched on (Watchmode's logo), not only our nine. The logos also show in New and Where to watch
- The description is shown in full
- A site with no score leaves an empty space, so each score keeps its place (IMDb is always top right). If no site has a score, the card says "Not rated yet"
- The dot beside each score is now a circle filled to match it: 66% fills about two thirds. The color still means good, mixed or bad
- Fixed: some new titles (such as Garfield on Paramount+) said "TMDB isn't working right now" and Try Again never helped. Watchmode had sent 0 as their TMDB id; the app now finds them by IMDb id. A title TMDB really doesn't have now says so
- New: each title shows large stars with the number of ratings below, instead of a line of individual scores (those are on the title's page). The verdict icons are larger
- New app icon: a glowing teal play button with a gold sparkle, replacing the camera. The candidates are in `docs/icon-concepts`
- Titles at the top of each tab are in the Limelight font. The New tab is headed "What's New", with the number of days below, on the same row as the All/Movies/Series button
- Metascore and MC Users show their number of reviews and ratings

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
