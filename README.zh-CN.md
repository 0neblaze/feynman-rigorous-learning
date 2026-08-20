<div align="center">

# 费曼严谨学习

**建立直觉、重建形式体系、检验迁移能力，并审计真正学会了什么。**

[English](README.md) | [简体中文](README.zh-CN.md)

[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-compatible-6f42c1)](https://agentskills.io/specification)
[![Version](https://img.shields.io/badge/version-1.0.0-blue)](skills/feynman-rigorous-learning/SKILL.md)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

</div>

Feynman Rigorous Learning 是一个遵循 [Agent Skills](https://agentskills.io/specification) 开放规范、面向数学、统计学、计算机科学及其他技术学科的可移植 Skill。它把四阶段概念学习、整节课精讲、按顺序的双语习题解析、基于证据的学习总结和体现依赖关系的 Mermaid 思维导图组合在一起。

它不会把“接触过内容”等同于“建立了理解”，也不会把“建立了理解”等同于“证明了掌握”。所有结论都必须对应可观察证据。

## 一条命令安装

**推荐方式——提供 `gh skill` 的当前版 GitHub CLI：**

```bash
gh skill install 0neblaze/feynman-rigorous-learning feynman-rigorous-learning \
  --agent universal --scope user --pin v1.0.0
```

**macOS、Linux 或 WSL：**

```bash
curl -fsSL https://raw.githubusercontent.com/0neblaze/feynman-rigorous-learning/v1.0.0/install.sh \
  | sh -s -- --ref v1.0.0
```

**Windows PowerShell：**

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/0neblaze/feynman-rigorous-learning/v1.0.0/install.ps1))) -Ref v1.0.0
```

独立安装器默认使用平台中立的 `universal` 客户端和用户级范围。已有安装默认拒绝覆盖，只有明确传入 `--force` 或 `-Force` 才会替换。更安全的先检查后运行方式见[先检查再运行](#先检查再运行)。

## 目录

- [为什么需要这个 Skill](#为什么需要这个-skill)
- [学习模式](#学习模式)
- [工作流](#工作流)
- [强制步骤治理](#强制步骤治理)
- [证据模型](#证据模型)
- [语言行为](#语言行为)
- [请求示例](#请求示例)
- [安装选项](#安装选项)
- [安全与权限边界](#安全与权限边界)
- [项目结构](#项目结构)
- [验证](#验证)
- [许可证](#许可证)

## 为什么需要这个 Skill

技术学习经常以三种方式失效：

- 直觉很生动，但数学结构不准确；
- 记住了正式定义和证明，却没有建立可工作的机制理解；
- 讲解已经完成，便在没有独立测试时声称已经掌握。

本 Skill 把直觉连接到形式结构，严格保留假设和量词，并始终把 Coverage（覆盖）、Understanding（理解）和 Mastery（掌握）作为三个不同结论。

## 学习模式

### Concept Learning Mode（概念学习模式）

包含四个彼此独立、默认按顺序执行的 Prompt：

1. **Intuition Builder（直觉构建器）**——解释存在目的、核心机制、带边界的类比或简化模型，并以反向测试结束。
2. **Feynman Interrogator（费曼质询器）**——只定位术语缺口、逻辑跳跃、循环解释、边界错误和类比越界，不替学习者完成推理。
3. **Formal Reconstruction（形式化重建）**——把直觉映射为数学对象、符号、定义、定理结构和证明架构。
4. **Mastery and Transfer Examiner（掌握与迁移考官）**——检验双向翻译、近似反例、边界、陌生迁移、推理预测和最终压缩。

### Lesson Deep-Dive Mode（整节课精讲模式）

智能体先完整预读可访问的课程材料，识别课程主线，建立逐页 `Coverage Ledger`（覆盖账本），按原顺序讲解每一页，补充承载关键结论的推理，最后生成覆盖审计、学习总结和思维导图。

长材料按连续的 logical block（逻辑单元）处理。单条回答容纳不下时，应在完整逻辑边界暂停，而不是遗漏页面、压缩掉必要推理或假装整节课已经完成。

### Exercise Deep-Analysis Mode（习题深度解析模式）

第一次响应只复述处理规则，不解任何题。用户说 `start`（开始）后，每批严格按原顺序处理四道顶层题；最后不足四题时处理全部剩余题目。每题必须包含：

- 完整原题和完整中英对照；
- 题意拆解；
- 方法选择与理由；
- 支撑方法的定义、假设、恒等式或定理；
- 有完整依据的逐步解答；
- 明确标出的最终答案；
- 验证；
- 考点；
- 谨慎推断的命题意图；
- 常见错误。

每批完成后必须停下，等待 `continue`（继续）。习题模式默认直接、严格、完整解题；只有用户明确要求时，才把某个概念转入 P1–P4。

## 工作流

```mermaid
flowchart LR
    A["材料与可读性检查"] --> B{"路由"}
    B -->|概念| C["P1 直觉"]
    C --> D["P2 质询"]
    D --> E["P3 形式化重建"]
    E --> F["P4 迁移测试"]
    B -->|课程| G["完整材料地图"]
    G --> H["覆盖账本与连续逻辑单元"]
    B -->|习题| I["仅复述规则"]
    I --> J["开始：四道顶层题"]
    F --> K["基于证据的学习总结"]
    H --> K
    J --> K
    K --> L["Mermaid 思维导图与验证披露"]
```

## 强制步骤治理

默认工作流不得被智能体悄悄跳过、合并、重排、缩减或降级。

用户可以明确授权跳过一个具名步骤或范围清楚的一组步骤。执行前，智能体必须记录：谁授权、准确范围与理由、对覆盖、理解、掌握和验证的影响、残余风险，以及如何恢复被省略的工作。

“快一点”或“简短一点”不构成跳步授权。含义模糊时必须问清楚。获得明确授权并跳过后，受影响的 Coverage（覆盖）、Mastery（掌握）或 Validation（验证）只能保持为 partial（部分）、not tested（未测试）、blocked（受阻）或 skipped（已授权跳过），不得声称完成。

普通学习流程的跳步授权不能绕过安全边界、权限边界、真实性陈述或必要的输入可读性检查。

## 证据模型

最终报告使用稳定的英文键；解释正文跟随用户语言：

| 键 | 含义 | 所需证据 |
|---|---|---|
| `source_coverage` | 材料包含什么、哪些内容已被计入 | 页面、章节或题目账本 |
| `established_understanding` | 学习者的解释或理解检查支持了什么 | 尚未达到独立迁移测试的学习者响应 |
| `demonstrated_mastery` | 独立测试在明确范围内支持了什么 | 学习者的测试、解题或迁移证据 |
| `pending_review` | 哪些内容仍不可读、被跳过、未测试、答错或未解决 | 开放账本条目和恢复动作 |

掌握等级是一套教学评价 rubric（量规），不是经过科学标定的测量。Skill 不会凭空创造通过比例、置信水平、时间限制或隐藏阈值。

## 语言行为

面向用户的解释跟随用户语言。稳定状态键、文件名、Prompt 标识和量规标签保持英文，以便跨平台使用。习题原文始终保留为完整的中英双语对照。

规范性的 `SKILL.md`、prompts、references 和 examples 只维护专业英文正文。

## 请求示例

```text
用四阶段流程帮我学习 eigenvalue（特征值）。
```

```text
完整精讲这份课程 PDF。逐页说明，保留证明假设，维护 Coverage Ledger，
最后生成学习总结和思维导图。
```

```text
解析这份习题集。第一次只复述处理规则，不要解题。我说“开始”后，
每批按原顺序解四道顶层题。
```

```text
只跳过第 12–13 页的可选类比。记录授权和影响；保留全部材料覆盖、
形式推理和验证步骤。
```

更多交互模式见 [usage examples（使用示例）](skills/feynman-rigorous-learning/examples/usage-examples.md)。

## 安装选项

### 选择客户端和范围

官方 GitHub CLI 支持按客户端安装并记录来源信息：

```bash
gh skill install 0neblaze/feynman-rigorous-learning feynman-rigorous-learning --agent claude-code --scope user --pin v1.0.0
gh skill install 0neblaze/feynman-rigorous-learning feynman-rigorous-learning --agent codex --scope user --pin v1.0.0
gh skill install 0neblaze/feynman-rigorous-learning feynman-rigorous-learning --agent github-copilot --scope user --pin v1.0.0
gh skill install 0neblaze/feynman-rigorous-learning feynman-rigorous-learning --agent opencode --scope user --pin v1.0.0
```

独立安装器接受 `universal`、`claude-code`、`codex`、`github-copilot`、`opencode`，并支持 `user` 或 `project` 范围：

```bash
sh install.sh --agent codex --scope project --ref v1.0.0
sh install.sh --from-local . --dest /tmp/agent-skills --dry-run
```

```powershell
./install.ps1 -Agent codex -Scope project -Ref v1.0.0
./install.ps1 -FromLocal . -Destination ./tmp/agent-skills -DryRun
```

| 客户端 | 项目级目录 | 用户级目录 |
|---|---|---|
| Universal | `.agents/skills` | `~/.agents/skills` |
| Claude Code | `.claude/skills` | `~/.claude/skills` |
| Codex | `.agents/skills` | `~/.codex/skills` |
| GitHub Copilot | `.agents/skills` | `~/.copilot/skills` |
| OpenCode | `.agents/skills` | `~/.config/opencode/skills` |

使用 `--dest` 或 `-Destination` 可以覆盖父级 skills 目录。只有确实希望替换并创建带时间戳的备份时，才使用 `--force` 或 `-Force`。

### 先检查再运行

macOS、Linux 或 WSL：

```bash
(
  installer=$(mktemp "${TMPDIR:-/tmp}/feynman-rigorous-learning-install.XXXXXX") || exit
  trap 'rm -f "$installer"' EXIT HUP INT TERM
  curl -fsSLo "$installer" \
    https://raw.githubusercontent.com/0neblaze/feynman-rigorous-learning/v1.0.0/install.sh &&
    less "$installer" &&
    sh "$installer" --ref v1.0.0
)
```

Windows PowerShell：

```powershell
$installer = Join-Path ([System.IO.Path]::GetTempPath()) ("feynman-rigorous-learning-install-$([guid]::NewGuid().ToString('N')).ps1")
try {
    Invoke-WebRequest https://raw.githubusercontent.com/0neblaze/feynman-rigorous-learning/v1.0.0/install.ps1 -OutFile $installer -ErrorAction Stop
    Get-Content $installer -ErrorAction Stop
    & $installer -Ref v1.0.0
} finally {
    Remove-Item -LiteralPath $installer -Force -ErrorAction SilentlyContinue
}
```

## 安全与权限边界

独立安装器会：

- 下载 GitHub archive（归档），且只提取 `skills/feynman-rigorous-learning`；
- 拒绝不安全路径、链接、特殊文件、错误名称、错误作者、无效版本和不完整包；
- 不执行 Skill 内部的任何脚本；
- 安装前完整复制到 staging（暂存目录）；
- 默认拒绝替换已有安装；
- 使用带所有权标记的锁串行化安装；
- 显式强制替换时创建随机化、带时间戳的备份；
- 执行 no-clobber（不覆盖）检查，并在替换失败后回滚；
- 拒绝符号链接或 reparse point（重解析点）目标。

学习 Skill 本身不要求网络服务、MCP server（MCP 服务器）或特定模型提供商。未经用户对准确写入内容、目标位置和范围的明确授权，它不会修改原始材料，也不会写入持久化学习状态。

`agents/openai.yaml` 只是供兼容客户端使用的可选展示元数据；核心工作流不读取它，也不依赖它。

## 项目结构

```text
.
|-- .github/workflows/validate.yml     # 跨平台验证矩阵
|-- README.md
|-- README.zh-CN.md
|-- LICENSE
|-- install.sh
|-- install.ps1
|-- tests/                             # 静态检查与安装器安全测试
`-- skills/
    `-- feynman-rigorous-learning/
        |-- SKILL.md
        |-- LICENSE
        |-- agents/openai.yaml
        |-- prompts/
        |   |-- 01-intuition-builder.md
        |   |-- 02-feynman-interrogator.md
        |   |-- 03-formal-reconstruction.md
        |   `-- 04-mastery-transfer-examiner.md
        |-- references/
        |   |-- lesson-deep-dive-mode.md
        |   |-- exercise-deep-analysis-mode.md
        |   `-- mind-map-and-synthesis.md
        `-- examples/usage-examples.md
```

原压缩包中的 `manifest.txt` 是容易漂移的自引用文件，因此已主动删除。Git 树、tag（标签）、Release（发行版）和安装器的来源验证可以提供可维护的 provenance（来源信息），无需维护一份重复文件清单。

## 验证

发布验证覆盖：

- Agent Skills frontmatter（前置元数据）和目录命名；
- `gh skill publish --dry-run`；
- 在隔离 PyYAML 环境中运行官方 `quick_validate.py`；
- POSIX shell 和 PowerShell 语法；
- YAML、Markdown 链接与锚点、内部引用、UTF-8 和文件清单；
- 敏感信息、本机绝对路径、提供商绑定、二进制文件和缓存文件；
- 首次安装、重复拒绝、强制替换、备份、回滚、dry-run、依赖缺失、目标路径映射、远程归档、锁、信号、根路径、符号链接或重解析点，以及 no-clobber；
- 独立中文和英文行为测试，包括强制步骤授权规则。

## 许可证

项目依据 [MIT License](LICENSE) 开源，由 `0neblaze` 维护。
