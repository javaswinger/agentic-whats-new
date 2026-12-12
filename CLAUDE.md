# CLAUDE.md: context for Claude Code

Personal iPhone app (SwiftUI, iOS 17): titles newly added to our streaming services, a title search, the scores Google shows, and links to watch each title on every service that has it.
Sibling of `../agentic-tv-remote`: **Find it** (`WhatsNew/Find/`) was extracted from it, and this repo follows its conventions (XcodeGen, git-ignored `Config/Local.xcconfig`, Swift Testing, `scripts/test.sh`, the teal colors, journal and prompts). Read `README.md` → "How it gets its data" before touching API code.

**Never commit API keys, team IDs, `Config/Local.xcconfig`, `CLAUDE.local.md` or the downloaded app icons.**

## Decisions so far

- No remote control. Search, scores and where-to-watch only.
- "New" means **newly added** to a service (Watchmode `releases`), not newly released. Movies and series.
- The service list is editable in Settings and starts with all nine apps we use, selected: TV Remote's five (Netflix, Hulu, Prime, Apple TV, YouTube) plus Disney+, HBO Max, Paramount+ and Peacock. Matched by simplified name (`StreamingApp.forWatchmodeService`); only each service's own app counts, not versions sold through Amazon, Apple TV or Roku channels.
- Where to watch shows **every** US service as a link (Watchmode `title/{id}/sources`), including ones we don't have, such as AMC+ or Starz. TMDB's service names are the fallback.
- Find it shows titles on the chosen services, with a button for the rest. Filtered with TMDB's services, not Watchmode's, to save credits.
- Stars: unweighted average of the scores that exist, to the nearest half, with the total number of ratings. The verdict under the poster comes from the stars (4+ watch, 3+ maybe), so they never disagree.
- The New list shows only stars, the number of ratings and the verdict; individual scores there were noise. They belong on the title card.
- A missing score leaves its place empty in the grid; the other scores never move.
- Scores: Rotten Tomatoes (Tomatometer and Popcornmeter), IMDb, Metascore, Metacritic user score, Letterboxd, all from MDBList. OMDb was ruled out (TV Remote found it returns no Rotten Tomatoes scores).
- Free limits drive the caching: Watchmode 2,500 credits a month, MDBList reportedly 1,000 requests a day. Don't add per-title Watchmode calls to lists.

## Working rules

- Build: `./scripts/setup.sh` (XcodeGen), then `xcodebuild -project WhatsNew.xcodeproj -scheme WhatsNew -destination 'generic/platform=iOS' build`.
- **Test before every install and check-in:** `./scripts/test.sh`. All must pass. New parsing of a service's reply gets a test with a sample reply.
- Keep the README data section, `CHANGELOG.md` and README "Status and open questions" up to date with each change.
- **Journal:** at the end of every session, append an entry to `docs/JOURNAL.md` (date, what we tried, what failed, what changed, decisions). It's source material for an article, so record failures and surprises honestly. No keys or personal details.
- **Prompts:** at the end of every session, append that session's prompts to `docs/PROMPTS.md`, quoted as typed, private details in `[brackets]`, each with a one-line result.
- Before every commit, check nothing private is staged: `git diff --cached | grep -nE '(_KEY *= *[A-Za-z0-9]{8}|apikey=[A-Za-z0-9])'` should print nothing.
- Commit small, with clear messages.
