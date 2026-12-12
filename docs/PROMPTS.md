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

**Phase 2:** Saturday, 2026-12-12, in Claude Code on the Mac.

## 4. Six changes after using it

> here are some of the things I would like to change:
>
> 1. in the Settings, when I toggle on a service I would like the icon to appear
> 2. I want the search results to match the set of services, so I am not interesting in seeing show in "New" tab that I cannot watch
> 3. in the item details the desciption is truncated and I have no way to see the full description
> 4. I would like to see a simple icon below the show poster of https://fontawesome.com/v4/icon/check = green for watch, https://fontawesome.com/v4/icon/minus = yellow for maybe, https://fontawesome.com/v4/icon/minus-circle = don't bother
> 5. I need a simple scoring method to summarize all of the ratings into 5 stars that represent 100% if all filled in and support half stars - maybe one day it can be a weighted average - use https://fontawesome.com/v4/icon/star, https://fontawesome.com/v4/icon/star-o, https://fontawesome.com/v4/icon/star-half - it would be nice to show the total number of ratings used in the average, so 5 ratings tells me something different from 5000 ratings
> 6. if any of the ratings do not exist then I don't want to see them in the details, see item details for "It's Florida, Man" - Tomatometer and Letterboard have no rating so an empty white block should be use for those items so I know I can always look to top right to see iMDB rating

→ All six built as v1.1.0, checked against real replies, including the one for "It's Florida, Man".

## 5. Circles that show the score

> btw: I found something else as showing the same star next to each rating is not helpful - how about using a filled circle that represeents the rating that is filled with a percentage like 66% or 23%

→ The colored dot beside each score became a circle filled to match it.

> yes instead of the stars in the item details page

> and I need it on my iPhone to see it in action

→ Installed on the iPhone after the tests passed.

## 6. A bug found on the iPhone

> I am getting an error "TMDB isn't working right now. Try again in a minute" with a green "Try Again" butto but tapping on that does not fix the problem

→ Watchmode had sent TMDB id 0 for Garfield. The app now finds such titles by IMDb id.

## 7. A simpler New list

> btw: remove the individual ratings on the results page as that is just noise, so then increase the size of the stars and put the number of ratings below the stars - also make the icons under the posters larger

→ The New list shows large stars with the count below; individual scores are only on the title card.

> btw: "Not rated yet" is perfect on the results page

> btw: and the service ioons in settings look great

→ Both kept as they are.

## 8. A title

> so much better

> one more thing - we need a nice title at the top using a font like "Limelight"

→ "What's New" now tops the first tab in Limelight, and the other tabs' titles match.

> can you put it at the very top on the same row as "All" button?

> btw: I would like to see that on all 3 tabs, New, Find It, and Settings

→ The title moved up beside the button, on every tab.

> that looks great

## 9. A new app icon, with ideas from Gemini

> I need a new app icon as I don't like the one we have - I asked Gemini and this is what it said:

(Gemini's answer is in [`icon-concepts/4-gemini-ideas.md`](icon-concepts/4-gemini-ideas.md).)

→ Claude drew Gemini's three ideas and one of its own, side by side at full and home-screen size.

> let's switch to Fresh Play as I like that one - save those choices in the repo as we can use those for the article we are going to write next

→ Fresh Play became the app icon, in light, dark and tinted versions. The candidates, Gemini's text and the drawing script are in the repo.

> yes I need everything committed and pushed with either a bunch of individual commits or a single commit with a long commit message

→ Version 1.1.0, committed and pushed.

## 10. Writing the articles

> I am going to post it on LinkedIn like we did with TV Remote - I want a general one and then a techincal one with a diagram of how the app works

→ Two drafts in shared docs, in the same style as the TV Remote articles, and a diagram saved in `docs/article/`.

> I like the diagram - very nice

> I will use those without any changes

→ While making a picture of the app's screens for the general article, Claude found the app's links were blue instead of teal, and fixed it.

> after that fix, I just need a single image of the "New" page, the details page for "Only Murders in the Building" and the "Settings" page, commit push and create a release for 1.1.1

→ The picture is in `docs/article/`, and version 1.1.1 is released on GitHub.

> The title for the Details page does not look good - it is a repeat of the content - change it to be the same Limelight font and say "Show Details" instead and switch to 1.1.2

→ Done as asked, with the article picture redone to match.

> but it could be a Movie or a TV Show

→ The heading now says "Movie Details" for movies and "Show Details" for series.

> they are all streamed

> I found one more fix to make 1.1.3 - put the stars in the "Show Details" line to conserve space - "Streaming Details" is better so let's use that

> wait - I see what happened - if the description is long then the stars should remain where they are for that case - right above the individual ratings boxes

→ One heading, "Streaming Details". With a short description the stars sit beside the verdict icon; with a long one they stay above the scores.

> *[LinkedIn link to the general article]*

> *[LinkedIn link to the technical article]*

→ Both recorded in the journal and linked from the README. Versions 1.1.2 and 1.1.3 were then published on GitHub together.

---

## What worked about these prompts

- **Show the target output.** Pasting Google's exact ratings line defined the feature better than a description would have.
- **Point at existing work.** "Use the latest source" and "the search can be extracted" turned a rewrite into a reuse, and kept two apps consistent.
- **Correct course while Claude is working.** Three short messages during the build changed the design without starting over.
