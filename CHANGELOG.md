# Changelog

## 0.1.0 (2026-12-09)

First version.

- **New:** titles added in the last 7, 14 or 30 days to the services you choose (Watchmode), grouped by day, with scores. Filter to movies or series; pull down to refresh
- **Find it:** extracted from TV Remote (TMDB search, US services from JustWatch), without the remote. Scores now include Metascore, Metacritic user score and Letterboxd alongside Rotten Tomatoes and IMDb
- **Where to watch:** every US service that has the title, each a link to the title on that service (Watchmode), including services we don't have
- **Settings:** editable list of services (starting with Netflix, Hulu, Prime, Apple TV and YouTube), days to show, key status, clear saved data
- Caching to stay inside the free limits: the New list at most every 6 hours, scores and links for a day
- Unit tests with sample replies, run with `scripts/test.sh`
