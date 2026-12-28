# agent-craft

English · [简体中文](README.zh-CN.md)

A Claude Code and Codex skill for writing and changing other skills, and the lint specs that set the standard for project documents.

It starts from a real session where the agent got something wrong, decides who owns each part of the job, writes a draft, puts it through five checks, then replays that session so you can see whether the result changed. The skill text is in Chinese.

## Install

```bash
git clone https://github.com/xiatiandeairen/agent-craft.git
cd agent-craft
ln -s "$PWD/skill" ~/.claude/skills/agent-craft   # Codex: ~/.agents/skills/agent-craft
```

Then call it by name: `/agent-craft the skill keeps asking me the same question twice, fix it`.

## Scripts

Python 3, standard library only. Each prints its usage with `--help`.

| Script | What it does |
| --- | --- |
| `skill/scripts/check <skill folder>` | Metadata, length, broken links and evals of a skill |
| `skill/scripts/usage <skill>` | What a skill costs in context and tokens, read from your local Claude Code session records |

The text also mentions `skill-eval` (runs the scenarios in `evals/`) and `hookbase` (lets a skill start only when named). Both live in [dotfiles-public](https://github.com/xiatiandeairen/dotfiles-public); without them, replay a scenario by hand.

## Tests

`bats tests/usage.bats`

## License

[MIT](LICENSE). Adapted from `writing-for-agents` in [mattpocock/skills](https://github.com/mattpocock/skills).
