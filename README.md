# agentfiles

A tool that gives a team's coding agents (Claude Code, Codex, Cursor, OpenCode) the same skills and rules, from a team repo where everyone also has a folder of their own that colleagues can borrow from. You clone agentfiles and pull it; you never edit it. What you tune lives in your team repo.

- **Skill**: a folder with a `SKILL.md` that teaches an agent one kind of task. The harness lists its name and may include its description. The agent reads the instructions when a task fits.
- **Rule**: [Markdown](#rules) every agent reads in every chat. Keep it short.

The other terms are in [GLOSSARY.md](GLOSSARY.md); why it's a tool and not a fork: [docs/adr/0001-agentfiles-is-a-tool.md](docs/adr/0001-agentfiles-is-a-tool.md).

## Principles

1. **Fail loudly, never guess.** Anything unexpected stops sync with one line saying what was expected and what was found.
2. **Simple until it hurts.** Build for cases someone has hit; stop on the rest. Anyone can read `bin/` in one sitting.
3. **Shared is agreed, personal is free.** Your folder is yours; everything else is collaboration.
4. **Nothing unasked.** A colleague's skills or a git source reaches you only through a `use` line, yours or your team's; a template only when the person creating the team repo names it, and from then on its files are the team's. Sync never moves or replaces anything it didn't make unless you run `--clean`.
5. **All or nothing.** Sync either owns every folder and file your harnesses read skills and rules from, or changes nothing and shows its plan. It leaves `keep` names alone, and reports the subagents, hooks, MCP servers and plugins it doesn't manage.
6. **Git is the archive.** Delete what only you use; turn off what others still use.
7. **The core runs agentfiles, nothing more.** Everyone gets the `agentfiles` skill and the rule in `core/rules/agentfiles.md`, which send skill and rule changes through the team repo, with no way to turn them off. How your agent works on anything else (branches, pushing, how it replies) comes from your team repo.

## Layout

**Your team repo**, your own git project, is where you work:

```
shared/                    everyone gets this; changes are agreed with the team
people/<you>/              yours; change it without asking the team
```

Each of `shared/` and `people/<x>/` is a source:

```
agentfiles.txt             what this source uses, turns off and keeps
skills/…/<name>/SKILL.md   hand-made skills, grouped in subfolders as you like; a SKILL.md inside a skill is part of it
rules/*.md                 always-on Markdown
init/*.sh                  setup links can't do; run on every sync
```

**The agentfiles repo** is the tool; you pull it and never edit it:

```
bin/init, bin/sync, bin/probe
core/                      the agentfiles skill and rule: everyone gets them
scaffolding/               what init and sync create in a team repo
templates/starter/         a first set of skills and rules, copied once by bin/init --template
CHANGELOG.md               what each release changes, and what a team repo must change
```

## Rules

Write short Markdown in `rules/<topic>.md`. Say when it applies and what to do, in whatever form is clearest. Leave out frontmatter so [Claude loads it for every path](https://code.claude.com/docs/en/memory#path-specific-rules). Sync takes each file whole. Cite its path and, when useful, a heading, bullet or quote. Split guidance into separate files if you want to turn it off independently.

Use the path shown after `From` in the combined rules. For example, `off rule shared/rules/replies.md` leaves `people/ana/rules/replies.md` in place. For a folder or git source, use the folder path or URL from the `use` or `follow` line plus `/rules/<file>.md`. Choose filenames without spaces or `#` so they fit on an `off` line.

## agentfiles.txt

Each selection uses `<verb> <kind> <what>`. A `#` starts a comment. Line order doesn't matter. `off` wins except against the core. Skills and init scripts need unique names within each kind. Turning off a skill drops all copies of that name, so give a replacement a new name.

| Line | What it does |
|---|---|
| `format v3` | v2 still works without active `off rule` lines ([CHANGELOG.md](CHANGELOG.md)) |
| `use person ana` | a colleague's skills and rules; their own lines and init scripts stay theirs |
| `use skill ana-review` | one skill from a colleague's folder |
| `use folder ~/my-skills` | a folder on your disk, linked live |
| `use git https://github.com/o/r/tree/v1.3.2/skills` | a tag or full commit, fetched once into `~/.cache/agentfiles` |
| `follow git https://github.com/o/r/tree/main/skills` | a branch, fetched on every sync |
| `off skill grilling` | drops a skill. Use `off init <file>.sh` for an init script |
| `off rule shared/rules/replies.md` | drops that [rule file](#rules) |
| `keep my-app` | a name another tool installs in the folders sync owns |

In action: the starter template's [agentfiles.txt](templates/starter/agentfiles.txt), and the [one each person starts with](scaffolding/person/agentfiles.txt), which lists every form as a comment.

A folder or git source uses other sources the same way, read once each. A `git` source is a repo, or a `/tree/<ref>/<path>` (GitLab: `/-/tree/`) link copied from the browser; a ref containing `/` isn't supported. Nothing from git is committed: to own a skill's text, copy it into your folder under a new name.

**Following a branch** means whoever can push to it shapes your agent on your next sync, and teammates who synced at different times hold different commits. Sync lists every followed source in its summary, stops when a fetch fails, and refuses to run a followed source's init scripts: `off init` them, or pin the source with `use`.

## Use

Clone agentfiles first.

**Create a team repo**, once, by one person: create an empty git project for the team, clone it, then

```sh
bin/init <path to the team repo> --template starter
```

It creates `shared/agentfiles.txt`, a `README.md` saying what the repo is and how to join, and, with `--template starter`, copies in [templates/starter/](templates/starter/): a first set of skills (`use git` lines) and rules. Those files are the team's from then on: read each, change or delete what you don't agree with, and nothing links them back to the template. Leave out `--template` to start empty. Commit and push the team repo, then join it like everyone else.

**Join a team repo**: clone it, then run once

```sh
bin/sync --repo <path to the team repo> --me <name>
```

It remembers both, and creates `people/<name>/` with an `agentfiles.txt` listing the forms and a rule, `rules/me.md`, that tells your agent who you are. Make that rule yours: add the names you go by in tickets and chat, and anything else your agent should know about you. Commit and push the team repo. Leave out `--me` to get `shared/` only; a later `bin/sync --me <name>` adds your folder.

**Your existing setup.** If none of your harnesses has skills or rules yet, the first `bin/sync` sets everything up. Otherwise it changes nothing in your harnesses and lists what it would put in place and what's in its way. Adjust your `agentfiles.txt` and run it again until the list looks right. Then `bin/sync --clean` moves what's in its way to `~/.cache/agentfiles/removed-<date>/`; nothing is deleted. From then on, a plain `bin/sync` keeps it that way.

Run `bin/sync` after pulling either repo, changing which files you use or editing a rule. Claude Code follows links to rules. Codex, OpenCode and Cursor get copies at sync. Edits inside a linked skill are available on the next file read.

Sync warns about an unquoted colon followed by a space or the end of a value in a skill header. The skill still links, but Cursor in T3 Code can lose its description and offer an explicit-only skill to the model. Quote the whole value, e.g. `description: "Report: a finding."`.

**In an open chat**, the agent may still have the previous text or skill list. The agent making the change checks the installed files and applies it in that chat. In another chat, ask the agent to read the changed rule or `~/.agents/skills/<name>/SKILL.md` if needed. A stale picker can still show a removed name. For automatic discovery in a T3 Cursor thread that stays stale, start a fresh thread.

Or just ask your agent: "make that a skill of mine", "turn off X", "use Ana's review skill". The core `agentfiles` skill knows both repos.

| Want to | Do |
|---|---|
| add a skill | `people/<you>/skills/<name>/SKILL.md` |
| add a rule | write [Markdown](#rules) in `people/<you>/rules/<topic>.md` |
| use or drop a colleague's skills, a folder or a git source | a `use`, `follow` or `off` line in your `agentfiles.txt` |
| try a git skill from your checkout on this machine | [start a draft](#try-a-git-skill-on-one-machine) |
| run setup that links can't do | a script in `init/`; it must be safe to run again, and its failure stops sync |
| let an app install its skill where sync owns everything | a `keep` line, and an `init/` script that checks the app did |
| give a skill, rule or line to everyone | move it into `shared/`, agreed with the team |
| move to a new agentfiles release | pull agentfiles; when sync stops on the format, `CHANGELOG.md` says what to change |
| check that every harness sees your skills and rules | `bin/probe`, once sync has set up; it asks each harness for a throwaway rule and skill, then removes them |

## Try a git skill on one machine

To try an edit in one chat, ask the agent to read the checkout directly. To use it across projects, start a **draft** for a skill you already get through `use git` or `follow git`. Run these from the agentfiles repo, substituting your skill folder and name.

```sh
bin/sync --draft ~/projects/my-package/skills/my-skill
# Save the edit, then ask the agent to reread the linked SKILL.md.
bin/sync --end-draft my-skill
```

Look for `draft my-skill -> …` in the sync summary. The tool remembers the draft path in its ignored `.local` file across syncs. Git sources still sync normally, including other skills, rules and init scripts. Only the named skill links to the checkout.

Switching team repo or person ends all drafts. Turning the skill off, changing its git source, ref or folder, or losing the local `SKILL.md` ends that draft on the next sync. Sync reports the change and uses the regular selection. Starting it again takes an explicit `--draft`.

## Tune it as you go

Your agent's habits come from these rules and skills, so you change them by talking to it. When it does something you don't like, mid-task or after (asks too often, plays it too safe, skips a step), ask it "why did you do that, which rule or skill made you?", then "change that for me". After a longer session, run the `retro` skill (`/retro` in Claude Code) and it suggests what to improve. Changes land in your folder; for a shared rule, the agent prepares a change for the team.

## What sync changes on your Mac

Once you hand it over, sync owns these, all or nothing:

- `~/.claude/skills/` and `~/.agents/skills/` (Codex): links to your skills. Also `~/.codex/skills/`, `~/.cursor/skills/` and `~/.config/opencode/skills/`, which it keeps empty. Cursor reads all four, so it lists each skill twice.
- `~/.claude/rules/`: live links to enabled rule files. `~/.codex/AGENTS.md` and `~/.config/opencode/AGENTS.md`: your rules as text. `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.override.md`: kept absent, since they'd add to or replace those; rules go in `rules/`.
- `~/.cursor/plugins/local/`: your rules as the plugin `agentfiles-rules`, which the Cursor IDE and T3 Code read. A plugin another tool puts there needs a `keep` line. `~/.cursor/rules/`: a guard warns when the plugin rules are missing. In Cursor / Grok Build, try a fresh chat and check Context Usage → Rules → Project Rules for the plugin. The legacy `cursor-agent` CLI is unsupported.
- `~/.cache/agentfiles/`: git sources and what `--clean` moved aside.

It lists the subagents, hooks, MCP servers and plugins it finds, and runs your init scripts. It needs `git` and `jq` and stops at the start if either is missing.

## Remove it

```sh
while IFS="$(printf '\t')" read -r l t; do [ "$(readlink "$l")" != "$t" ] || rm "$l"; done < ~/.cache/agentfiles/links
rm -rf ~/.codex/AGENTS.md ~/.config/opencode/AGENTS.md ~/.cursor/plugins/local/agentfiles-rules ~/.cursor/rules/agentfiles-cli-guard.mdc ~/.cache/agentfiles/{links,written,rules,git,follow}
```

What `--clean` moved aside stays in `~/.cache/agentfiles/removed-<date>/`.
