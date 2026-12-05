# Contributing to mochi

Thanks for helping. A few things make reviews quick.

## Setup

```
nix develop
scripts/dev/run          # starts the dev instance from ./shell and prints new warnings
scripts/dev/ipc panel toggle control
```

Your own settings live in `~/.config/mochi-shell/config.json`: back it up before testing and put
it back afterwards. `AGENTS.md` has the layout, conventions and the gotchas found so far; read the
parts for what you're changing.

## What a good change looks like

- It works on a running shell: try it, and include a screenshot or a short clip for anything
  visible.
- It follows `AGENTS.md`'s rules: Theme tokens instead of hardcoded values, every size a setting,
  plain-words labels with a description in Settings, nothing that keeps the CPU busy while idle.
- New settings come with a control in Settings and a row in the README's table.
- Commit messages: a short imperative summary ("Keep bar numbers from shifting their island"),
  then a few plain sentences on why.

## AI assistants

Using one is fine; `AGENTS.md` is written for them too (`CLAUDE.md` and `GEMINI.md` point to it).
You're responsible for every line you send: read it, run it, and be able to explain it. Say in the
PR when a large part was generated. Keep PR descriptions and issues short and in your own words,
and only report problems you've reproduced.

Once it's switched on (`.github/workflows/claude-review.yml`), Claude reviews pull requests from
the maintainer and collaborators when they're opened and on every push. For anyone else's, the
maintainer asks with a `/claude review` comment, optionally followed by what to focus on.
