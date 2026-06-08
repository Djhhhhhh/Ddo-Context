---
name: ddo-context
description: Build and maintain a repository Knowledge Model, then render Context artifacts (AGENTS.md, rules.md, architecture.md, workflow.md) from that single source of truth. Supports first-time FULL_SCAN and incremental KNOWLEDGE_UPDATE driven by code changes, docs, agent artifacts, or user input.
---

# DDO Context — Skill 入口

DDO Context 帮助 AI 理解仓库并维护仓库知识。它的职责到此为止：**不**生成代码、**不**编排工作流、**不**做 Agent 运行时。

## 核心理念

```
Repository → Analyzer → Knowledge Model → Renderer → Artifacts
```

`Knowledge Model`（仓库根的 `.ddo/knowledge.json`）是**唯一可信来源**。所有 Context 文件（`AGENTS.md` / `rules.md` / `architecture.md` / `workflow.md` 等）都是从该 Model 渲染出的视图，**禁止**直接从仓库生成 Artifact 而绕过 Model。

## 调用方式

用户可以这样调用：

| 形式 | 含义 |
|---|---|
| `/ddo-context init` | 强制 FULL_SCAN，从零构建 Knowledge Model |
| `/ddo-context update <描述本次变化>` | KNOWLEDGE_UPDATE 增量更新 |
| `/ddo-context` | 自动判断模式：未初始化 → FULL_SCAN，已初始化 → KNOWLEDGE_UPDATE |

KNOWLEDGE_UPDATE 接受以下任意 Knowledge Inputs（用户在调用时附上）：
- 代码变更（git diff、commit、PR 描述、改动文件清单）
- 仓库 Artifact（README、ADR、设计文档）
- 开发 Artifact（需求文档、技术方案、Review 文档）
- Agent 产物（其他 AI 工具生成的工作记录、Summary）
- 用户输入（自然语言描述本次变化）

## Skill 主流程（LLM 执行）

> 以下是 Skill 被调用时 LLM 应当严格遵循的流程。所有"理解"步骤由 LLM 按 instructions/ 中的子规范执行；脚本只承担机械 I/O。

### Step 0 — 前置检查

- 当前工作目录必须是目标仓库根。若用户在子目录调用，提示纠正。
- 跳过 `.ddo/` 目录中的内容作为分析输入（避免自指）。
- 跳过常见忽略目录：`.git/`、`node_modules/`、`dist/`、`build/`、`target/`、`__pycache__/`、`.venv/`、`venv/`。

### Step 1 — 决定执行模式

执行 `scripts/detect_mode.sh`（带或不带 `--force`）。把 stdout 的输出（`FULL_SCAN` 或 `KNOWLEDGE_UPDATE`）作为后续分支依据。

也可以直接根据用户输入决定：
- 用户说 `init` 或 `--force` → FULL_SCAN（仍调用 `detect_mode.sh --force` 以保持流程一致）
- 用户说 `update` → 必须是 KNOWLEDGE_UPDATE，若 `.ddo/` 不存在则报错引导用户先 init

### Step 2A — 若是 FULL_SCAN

加载并严格遵循 `instructions/full_scan.md`，要点：

1. 调用 `scripts/init_state.sh` 初始化 `.ddo/`
2. 按 `instructions/analyzer.md` 提取事实，输出 `.ddo/knowledge.json`
3. Schema 自检（`schemas/knowledge.schema.json`）
4. 按 `instructions/render.md` 渲染**全部** `outputs.json` 中列出的 Artifact
5. 调用 `scripts/update_state.sh full_scan`
6. 给用户摘要

### Step 2B — 若是 KNOWLEDGE_UPDATE

加载并严格遵循 `instructions/knowledge_update.md`，要点：

1. 加载 `.ddo/knowledge.json`（existing）
2. 收集 Knowledge Inputs；为空则报错引导
3. 按 `instructions/impact_analysis.md` 计算 affected_modules / domains / artifacts，**展示 rationale 给用户**
4. 按 `instructions/analyzer.md` 仅对 affected/new 项补充事实，得到 delta
5. 按 `instructions/knowledge_merge.md` 合并 existing + delta，写回 `.ddo/knowledge.json`
6. Schema 自检
7. 按 `instructions/render.md` **仅渲染** affected_artifacts
8. 调用 `scripts/update_state.sh knowledge_update`
9. 给用户摘要（含 impact rationale + merge 变更点 + 渲染清单）

## 模板与输出配置

- 默认模板在 `<skill>/templates/`，开箱即用
- 默认输出映射在 `<skill>/config/outputs.default.json`
- 仓库根存在 `config.json` 时**完全覆盖**默认配置（用户可自定义模板与输出位置）

## 不变量（违反即视为 bug）

1. 所有 Artifact **必须**从 `.ddo/knowledge.json` 渲染，**禁止**从仓库源码直接生成 Artifact
2. Renderer 阶段**禁止**读取仓库源码，只读 Knowledge Model 与模板
3. KNOWLEDGE_UPDATE **禁止**全仓重扫；仅处理 inputs 指定的范围
4. KNOWLEDGE_UPDATE 是 **Merge**，不是 Replace；未受影响的字段逐字保留
5. Schema 校验失败时**绝不**写出半成品 `knowledge.json`

## 子规范索引

- `instructions/full_scan.md` — FULL_SCAN 流程编排
- `instructions/knowledge_update.md` — KNOWLEDGE_UPDATE 流程编排
- `instructions/analyzer.md` — 事实提取规范
- `instructions/impact_analysis.md` — 影响分析规范
- `instructions/knowledge_merge.md` — 增量合并规范
- `instructions/render.md` — 模板渲染规范
- `schemas/knowledge.schema.json` — Knowledge Model 数据契约
