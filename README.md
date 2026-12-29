<div align="center">

# agent-craft

**A Claude Code and Codex skill that writes and fixes other skills, starting from a session where your agent got it wrong.**

It rewrites the part that caused the mistake, checks the draft, then replays that session.<br>
You compare the old and new output, and decide without opening the skill file.

[![Claude Code skill](https://img.shields.io/badge/Claude%20Code-skill-d97757)](skill/SKILL.md)
[![Codex skill](https://img.shields.io/badge/Codex-skill-412991)](skill/agents/openai.yaml)
[![Python](https://img.shields.io/badge/python-3-3776ab?logo=python&logoColor=white)](skill/scripts)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

English · [简体中文](README.zh-CN.md)

[Quick start](#quick-start) · [Usage](#usage) · [How it works](#how-it-works) · [What it reads](#what-it-reads)

</div>

<br>

```console
$ skill/scripts/check release-notes
PASS 发现·元数据 release-notes/SKILL.md
PASS 发现·元数据 release-notes/SKILL.md description 119 字符
PASS 读正文·篇幅 release-notes/SKILL.md 正文 5 行
PASS 读正文·目录 release-notes
FAIL 读正文·链接 release-notes/SKILL.md 链接指向不存在的 references/format.md
FAIL 改版·evals release-notes/evals/evals.json skill 目录和仓库根都没有 evals/evals.json
```

<sub>Real output on a small sample skill; paths are shortened. The skill and its scripts speak Chinese. The two FAIL lines say that a link points to a file that does not exist, and that the skill has no evals.</sub>

## Contents

- [Why agent-craft](#why-agent-craft)
- [Quick start](#quick-start)
- [Usage](#usage)
- [How it works](#how-it-works)
- [What it reads](#what-it-reads)
- [Contributing](#contributing)
- [License](#license)

## Why agent-craft

A skill reads well, and the agent still makes the same mistake. You add another rule, the file grows, and nobody can say which lines matter.

| Problem | What agent-craft does |
| --- | --- |
| You can't tell whether an edit helped | Replays the scenario that failed and shows you both outputs |
| Every fix adds a rule | Rewrites the part responsible, and deletes lines that prevent no mistake |
| A skill does a script's job, or the other way round | Decides who owns each part: the agent, the skill, a command or you |
| Two skills overlap or depend on each other | Finds every place that mentions the skill before changing it |

It only covers two kinds of text for agents: skills, and lint specs that set the standard for a kind of project document. Using and maintaining those project documents is outside its scope.

## Quick start

```bash
git clone https://github.com/xiatiandeairen/agent-craft.git
cd agent-craft
mkdir -p ~/.claude/skills
ln -s "$PWD/skill" ~/.claude/skills/agent-craft   # Codex: ~/.agents/skills/agent-craft
```

Start a new session and type:

```text
/agent-craft the release-notes skill keeps asking me the same question twice, fix it
```

The agent looks for the session where that happened, then works through the steps below. The skill starts only when you type its name.

## Usage

| You type | You get |
| --- | --- |
| `/agent-craft <skill> does X, it should do Y` | A fix to the part responsible, and the old and new output side by side |
| `/agent-craft write a skill for …` | A new skill, drafted from two or three real uses |
| `/agent-craft write a lint spec for our decision records` | A standard for that kind of document, with passing and failing samples |

The two scripts also work on their own. They need Python 3 and nothing else.

```bash
skill/scripts/check <skill folder>       # metadata, length, broken links and evals; exits 1 on any FAIL
skill/scripts/usage <skill> --days 7     # context and tokens the skill used, from local session records
```

## How it works

1. **Find the scenario**: a real session that went wrong, and what you wanted instead; then the situations this change covers and the ones it does not.
2. **Decide the shape**: who owns each part, and which other skills are affected.
3. **Draft**: which situations, what result in each, and what is out of scope.
4. **Check**: five checks on every sentence, then `scripts/check`.
5. **Replay**: run the scenario again with the new version; you judge the output.
6. **Switch over**: replace the old version after you agree, update whatever mentions it, and settle whether to commit.

The skill text mentions two tools of the author's that are not published: `skill-eval`, which runs the scenarios in `evals/`, and `hookbase`, which lets a skill start only when named. Without them, replay a scenario by hand.

## What it reads

- `skill/scripts/usage` reads Claude Code session records on your machine and prints counts. It sends nothing.
- To find a scenario, the agent may search your past sessions. What it reads goes to the model you use, like anything else in a session.

## Contributing

Issues and pull requests are welcome. Run `bats tests` and `skill/scripts/check skill` first. If you change how the skill behaves, replay a scenario from [`skill/evals/evals.json`](skill/evals/evals.json) before and after, and say in the pull request which one.

## License

[MIT](LICENSE). Adapted from `writing-for-agents` in [mattpocock/skills](https://github.com/mattpocock/skills).
