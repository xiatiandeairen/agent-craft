# agent-craft

[English](README.md) · 简体中文

给 Claude Code 和 Codex 用的 skill：写和改别的 skill，以及给项目文档定标准的 lint 规范。

它从一次真实做砸的会话开始，定好每件事归谁管，写初稿，过五条检查，再重放那次会话，让你看到结果变没变。

## 安装

```bash
git clone https://github.com/xiatiandeairen/agent-craft.git
cd agent-craft
ln -s "$PWD/skill" ~/.claude/skills/agent-craft   # Codex：~/.agents/skills/agent-craft
```

然后点名调用：`/agent-craft 这个 skill 老是把同一个问题问两遍，改一下`。

## 脚本

Python 3，只用标准库，用法看各自的 `--help`。

| 脚本 | 做什么 |
| --- | --- |
| `skill/scripts/check <skill 目录>` | 查一个 skill 的元数据、篇幅、断链和 evals |
| `skill/scripts/usage <skill>` | 从本机的 Claude Code 会话记录里算一个 skill 花多少上下文和 token |

正文还提到 `skill-eval`（跑 `evals/` 里的场景）和 `hookbase`（让 skill 只在被点名时启动），都在 [dotfiles-public](https://github.com/xiatiandeairen/dotfiles-public) 里；没有它们就手工重放场景。

## 测试

`bats tests/usage.bats`

## 许可

[MIT](LICENSE)。改编自 [mattpocock/skills](https://github.com/mattpocock/skills) 的 `writing-for-agents`。
