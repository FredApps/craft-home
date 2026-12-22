---
name: craft-share
description: Write the Discord #dev-testing message announcing PRs ready for review; use when PRs are open and ready, or the user asks to share or announce a PR.
---

# craft-share

1. Pick the PRs: the one given as argument, else every URL in `prs:` of each `<craft-home>/work/*/TASK.md` with status `pr-open` that is not in its `shared-prs:` (missing = none). Check each with `gh pr view <url> --json state,isDraft,title,number,closingIssuesReferences,statusCheckRollup`; skip drafts and closed or merged PRs. Skip a PR whose checks failed or are pending, name it, and point to `craft-review` for failures; share it only if the user explicitly asks.
2. For each PR take the repo name, the link, a few words (12 at most, plain user-facing terms, no jargon) on what it does, and the issue number if it fixes one.
3. Print one message in a code block for the user to paste into `#dev-testing` (you cannot post to Discord). Wrap each link in `<...>` so Discord shows no big preview. No greeting, no emojis, no filler. Per PR, with a blank line between PRs:
   ```
   **<repo>** · <https://github.com/storytold/<repo>/pull/<n>>
   <a few words> (#<issue>)
   ```
4. Once the user says it is posted, re-read each TASK.md and add each posted PR URL to `shared-prs:` in its frontmatter; set `shared: <YYYY-MM-DD>` only when every PR in `prs:` is listed there. Change only its share fields (AGENTS.md rule 5). Guided: say what is left. Experienced: print the message only.
