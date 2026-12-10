# Prompts

Every prompt used to build this app, in order, with what it led to. Prompts are quoted as typed, typos included. Private details are replaced with `[brackets]`.

**Phase 1:** Wednesday, 2026-12-09, in the Claude mobile app (iPhone), continuing the conversation that built [agentic-tv-remote](https://github.com/javaswinger/agentic-tv-remote).

---

## 1. The idea (7:16 PM)

> I have another idea for an iPhone app - if I provide a list of TV apps we access to can you show me all of the new shows in the last two weeks along with there ratings.
>
> Like in the previous app I also need a way to search for a title also.
>
> In Google when I search for a title and ask for ratings it provides me a list of these:
>
> Tomatometer (72% Popcornmeter) on Rotten Tomatoes, a 7.3/10 on IMDb, a 72 Metascore (5.8 user score) on Metacritic, and 3.6/5 on Letterboxd

→ Claude researched data sources: TMDB for titles by service, MDBList for every score Google shows (including Popcornmeter, Metacritic user score and Letterboxd), OMDb only as a weaker backup, Watchmode for "added to a service" dates, and the Letterboxd API (by request only). It warned that brand-new titles often have no scores yet, and asked three questions.

## 2. Answers

> 1. Same apps as in TV Remote but the list should be editable in the settings
> 2. Movies and shows
> 3. Newly added

→ "Newly added" made Watchmode the source for the New list. Claude read Watchmode's official SDK and an open-source MDBList client to confirm endpoints and field names, and started building.

## 3. Mid-build course corrections

> Make sure to use the latest source from https://github.com/javaswinger/agentic-tv-remote

→ The repo had moved on to v1.1.0 (tests, Find it, app icons). Claude switched to its conventions: the same keys, the same five apps, the teal colors, Swift Testing and `scripts/test.sh`.

> I just don't need the remote part but the search can be extracted

→ Find it's search, scores and icons were extracted into this app instead of rewritten; `BoxApp` became `StreamingApp`, without the box links.

> I just need where to watch with it being a link even if not in my like - like Peacock or AMC+

→ Where to watch now lists every US service as a link to the title (Watchmode's per-title sources), with our five apps' icons; it loads only for cards on screen to save credits.

---

## What worked about these prompts

- **Show the target output.** Pasting Google's exact ratings line defined the feature better than a description would have.
- **Point at existing work.** "Use the latest source" and "the search can be extracted" turned a rewrite into a reuse, and kept two apps consistent.
- **Correct course while Claude is working.** Three short messages during the build changed the design without starting over.
