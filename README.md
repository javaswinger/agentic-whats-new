# What's New

A personal iPhone app (SwiftUI, iOS 17) for two questions: **what was just added to our streaming services**, and **is a title worth watching, and where is it?** Every title shows the scores Google shows, with a link to watch it on each service that has it.

It's the second app built entirely with Claude agentic coding, after [agentic-tv-remote](https://github.com/javaswinger/agentic-tv-remote). Its **Find it** search was extracted from TV Remote, without the remote.

| Tab          | What it does                                                                                                                             |
| ------------ | ---------------------------------------------------------------------------------------------------------------------------------------- |
| **New**      | Movies and series added in the last 7, 14 or 30 days to the services you choose, newest first, with scores                               |
| **Find it**  | Search a title (type or dictate): scores and where to watch                                                                              |
| **Settings** | Pick your services (the list is editable; it starts with Netflix, Hulu, Prime, Apple TV, YouTube, Disney+, HBO Max, Paramount+ and Peacock), the number of days, and key status |

**Scores**, in Google's order: Rotten Tomatoes Tomatometer (critics) and Popcornmeter (audience), IMDb, Metascore, Metacritic user score, Letterboxd. "–" means no score yet, which is common for titles only a few days old. Each score opens that site.

**Where to watch** lists every US service with the title, not only yours (AMC+, Starz, rentals…). Each row is a link to the title on that service; if the service's app is installed, iOS usually opens the app.

## How this was built

See [`docs/PROMPTS.md`](docs/PROMPTS.md) for every prompt in order and [`docs/JOURNAL.md`](docs/JOURNAL.md) for what was tried, what failed and what changed.

## Setup

Requirements: a Mac with Xcode 16+, an iPhone on iOS 17+, and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
git clone https://github.com/javaswinger/agentic-whats-new
cd agentic-whats-new
./scripts/setup.sh
```

`setup.sh` creates `Config/Local.xcconfig` (git-ignored). If TV Remote is checked out next to this repo (`../agentic-tv-remote`), it copies the team ID and the TMDB and MDBList keys from there. Then add the Watchmode key, run `./scripts/setup.sh` again, and open `WhatsNew.xcodeproj`.

| Key             | From                                                | For                                   | Free limit                      |
| --------------- | --------------------------------------------------- | ------------------------------------- | ------------------------------- |
| `TMDB_KEY`      | themoviedb.org → Settings → API (the short API key) | Find it, and details for new titles   | Generous                        |
| `MDBLIST_KEY`   | mdblist.com → Preferences → API Access              | Scores                                | Reportedly 1,000 requests a day |
| `WATCHMODE_KEY` | api.watchmode.com (free Developer plan)             | The New list and where-to-watch links | 2,500 credits a month           |

The keys are built into the app, so anyone with a copy of the app could read them. Keep builds personal.

### How the free limits are spent

- **New list:** about 5 Watchmode credits per refresh (14 days in 3-day pieces). It refreshes when you open it, at most every 12 hours; nothing runs in the background. Pulling down, or Refresh Now in Settings, forces a refresh.
- **Where to watch:** 1 credit for a title from the New list, 2 for a title from Find it. Cards load their links only when scrolled into view, and links are kept for a day.
- **Scores:** 1 MDBList request per title, kept for a day.

## Tests

`./scripts/test.sh` runs the unit tests in the Simulator (sample replies from each service; nothing reaches the internet) and prints coverage. Run it before every install and check-in.

## How it gets its data

All three are plain HTTPS JSON APIs. Code: `WhatsNew/API/` and `WhatsNew/Find/`.

### Watchmode: services, new releases, where to watch

Base `https://api.watchmode.com/v1/`, key in the `X-API-Key` header.

| Call                                              | Used for                      | Notes                                                                                                                                      |
| ------------------------------------------------- | ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| `GET sources/?regions=US&types=sub,free,tve`      | The Settings list of services | Refreshed weekly                                                                                                                           |
| `GET releases/?start_date=…&end_date=…&limit=250` | The New list                  | All services at once; the app keeps the ones you chose. At most 250 per call, hence 3-day pieces                                           |
| `GET title/{id}/sources/?regions=US`              | Where-to-watch links          | `id` = Watchmode id, or `movie-278` / `tv-1396` for a TMDB id. Each row has `name`, `type` (sub, free, tve, rent, buy), `web_url`, `price` |

Rows for the same service and kind (SD, HD, 4K) are merged, keeping the lowest price.

### TMDB: search and details

Same calls as TV Remote's Find it: `GET /search/multi?query=…` (movies and series only, best match first, top 8) and `GET /{movie|tv}/{id}?append_to_response=watch/providers` for the summary, poster and US services (from JustWatch). The service names are shown until Watchmode's links arrive, or if there's no Watchmode key.

### MDBList: scores

`GET https://api.mdblist.com/tmdb/{movie|show}/{tmdb id}?apikey=…` returns a `ratings` list. The app reads these `source` values:

| `source`         | Shown as                                                       |
| ---------------- | -------------------------------------------------------------- |
| `tomatoes`       | Tomatometer % (with review count and the Rotten Tomatoes page) |
| `popcorn`        | Popcornmeter %                                                 |
| `imdb`           | IMDb /10                                                       |
| `metacritic`     | Metascore /100                                                 |
| `metacriticuser` | Metacritic user score /10 (sent as 58 or 5.8; shown as 5.8)    |
| `letterboxd`     | Letterboxd /5                                                  |

Values can be numbers, strings or null; anything unreadable is skipped.

Tried before: OMDb returned no Rotten Tomatoes scores for seven well-known titles (TV Remote's notes) and has no Popcornmeter, Metacritic user score or Letterboxd. The Letterboxd API is by request only.

## Project layout

- `WhatsNew/API/`: Watchmode, MDBList, shared networking and models, rating colors
- `WhatsNew/Find/`: Find it's search (`TitleFinder`) and our nine apps (`StreamingApp`): TV Remote's five plus Disney+, HBO Max, Paramount+ and Peacock
- `WhatsNew/Store/AppStore.swift`: settings and caching
- `WhatsNew/Views/`: New, Find it, title card, settings
- `WhatsNewTests/`: parsing and date tests
- `scripts/make_app_icon.swift`: draws the app icon (a video camera on a tripod with a star; light, dark and tinted) in TV Remote's style
- `project.yml`: XcodeGen project

## Status and open questions

- [x] First Xcode build: the only failure was the missing app icon
- [ ] Does Watchmode's `releases` list include older titles newly added to a service, or mostly premieres and new seasons? If mostly premieres, the "changes" feeds are the next thing to try
- [ ] How often the 250-per-call limit is hit with 3-day pieces
- [ ] Which services' links open their iPhone app rather than the website
- [x] App icon (`scripts/make_app_icon.swift`)

## Credits

Title data from [TMDB](https://www.themoviedb.org) and JustWatch, new releases and where-to-watch links from [Watchmode](https://www.watchmode.com), scores from [MDBList](https://mdblist.com). This product uses the TMDB API but is not endorsed or certified by TMDB. Not affiliated with any streaming service.
