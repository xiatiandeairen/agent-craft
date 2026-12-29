<div align="center">

# agent-craft

**给 Claude Code 和 Codex 用的 skill：从 agent 做砸的那次会话出发，写和改别的 skill。**

它重写出问题的那一处，检查初稿，再重放那次会话。<br>
你对比新旧两份输出就能定换不换，不用打开 skill 文件。

[![Claude Code skill](https://img.shields.io/badge/Claude%20Code-skill-d97757)](skill/SKILL.md)
[![Codex skill](https://img.shields.io/badge/Codex-skill-412991)](skill/agents/openai.yaml)
[![Python](https://img.shields.io/badge/python-3-3776ab?logo=python&logoColor=white)](skill/scripts)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[English](README.md) · 简体中文

[快速开始](#快速开始) · [用法](#用法) · [工作方式](#工作方式) · [它读什么](#它读什么)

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

<sub>在一个小样例 skill 上的真实输出，路径有缩短。两行 FAIL 说的是：有个链接指向不存在的文件，以及这个 skill 没有 evals。</sub>

## 目录

- [为什么做 agent-craft](#为什么做-agent-craft)
- [快速开始](#快速开始)
- [用法](#用法)
- [工作方式](#工作方式)
- [它读什么](#它读什么)
- [参与贡献](#参与贡献)
- [许可](#许可)

## 为什么做 agent-craft

skill 读着没毛病，agent 还是犯同一个错。你再加一条规则，文件越来越长，没人说得清哪几行有用。

| 问题 | agent-craft 怎么做 |
| --- | --- |
| 看不出改了有没有用 | 重放做砸的那个场景，把新旧输出都给你看 |
| 每修一次就多一条规则 | 重写该负责的那一处，删掉防不住任何错误的句子 |
| skill 干了脚本的活，或者反过来 | 逐件定归谁管：agent、skill、命令，还是你 |
| 两个 skill 重叠或互相依赖 | 动手前先找出所有提到它的地方 |

它只管两类写给 agent 的文字：skill，以及给一类项目文档定标准的 lint 规范。那些项目文档怎么用、怎么维护不归它。

## 快速开始

```bash
git clone https://github.com/xiatiandeairen/agent-craft.git
cd agent-craft
mkdir -p ~/.claude/skills
ln -s "$PWD/skill" ~/.claude/skills/agent-craft   # Codex：~/.agents/skills/agent-craft
```

开一个新会话，输入：

```text
/agent-craft release-notes 这个 skill 老是把同一个问题问两遍，改一下
```

agent 会先找出问题发生的那次会话，再按下面的步骤做。只有你输入它的名字，它才会启动。

## 用法

| 你输入 | 你得到 |
| --- | --- |
| `/agent-craft <skill> 做成了 X，应该是 Y` | 对出问题那一处的修改，以及并排的新旧输出 |
| `/agent-craft 写一个做……的 skill` | 一个新 skill，从两三次真实使用起草 |
| `/agent-craft 给我们的决策记录写一份 lint 规范` | 这类文档的标准，带合格和违例的样例 |

两个脚本也能单独用，只需要 Python 3。

```bash
skill/scripts/check <skill 目录>         # 元数据、篇幅、断链和 evals；有 FAIL 时退出码 1
skill/scripts/usage <skill> --days 7     # 从本机会话记录算这个 skill 用了多少上下文和 token
```

## 工作方式

1. **找场景**：一次真实做砸的会话，以及你当时想要什么；再列出这次管到和没管到的使用场景。
2. **定形态**：每件事归谁管，会影响哪些别的 skill。
3. **写初稿**：用在哪些情形，每种要什么效果，什么不归它管。
4. **过检查**：每句话过五条检查，再跑 `scripts/check`。
5. **重放**：用新版重做那个场景，由你看输出。
6. **换上**：你认可后替换旧版，改掉提到它的地方，并问清要不要提交。

正文提到作者自己的两个工具，都没有公开：`skill-eval` 跑 `evals/` 里的场景，`hookbase` 让 skill 只在被点名时启动。没有它们就手工重放场景。

## 它读什么

- `skill/scripts/usage` 读你本机的 Claude Code 会话记录，只打印统计数字，不往外发。
- 找场景时，agent 可能会搜你以前的会话。它读到的内容会发给你用的模型，和会话里的其他内容一样。

## 参与贡献

欢迎提 issue 和 PR。提交前先跑 `bats tests` 和 `skill/scripts/check skill`。改了 skill 的行为时，用 [`skill/evals/evals.json`](skill/evals/evals.json) 里的一个场景在改前改后各重放一次，并在 PR 里写明是哪个。

## 许可

[MIT](LICENSE)。改编自 [mattpocock/skills](https://github.com/mattpocock/skills) 的 `writing-for-agents`。
