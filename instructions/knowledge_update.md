# KNOWLEDGE_UPDATE — 增量更新流程

> 这份文档是 KNOWLEDGE_UPDATE 模式的端到端流程编排。当 `.ddo/knowledge.json` 已存在、用户未传 `--force`，进入此模式。

## 触发场景

- 仓库已初始化（`.ddo/state.json.initialized == true`）
- 用户提供了 Knowledge Inputs（代码改动、文档、用户描述等）
- 用户未要求重建

## 流程

```
   1. 加载现有 Knowledge Model & 收集 Inputs
   2. impact_analysis.md   →  确定 affected_modules / domains / artifacts
   3. analyzer.md（按需）  →  仅对 new_modules / 受影响项补充事实
   4. knowledge_merge.md   →  Merge 进 knowledge.json
   5. Schema 校验
   6. render.md            →  仅渲染 affected_artifacts
   7. update_state.sh      →  knowledge_update_count++
   8. 摘要给用户
```

## 步骤细化

### 1. 加载与收集

- 读取 `.ddo/knowledge.json` 到内存（命名为 `existing`）。
- 收集 Knowledge Inputs，按 `instructions/impact_analysis.md` 的"输入"段定义归一化。来源可能包括：
  - 用户在调用消息里直接给的描述
  - 用户指定的 diff 范围或 commit hash（按需调用 `git diff`）
  - 用户指定的文档路径
  - Agent 产物路径（如各类 AI 工具产出的工作记录、Summary 文件）

如果输入为空 → 报错：`KNOWLEDGE_UPDATE 需要至少一个 Knowledge Input；如果想全量重建，请用 /ddo-context init`。

### 2. 影响分析

按 `instructions/impact_analysis.md` 执行，得到：

```json
{
  "affected_modules": [...],
  "affected_domains": [...],
  "new_modules":      [...],
  "affected_artifacts": [...],
  "unaffected_artifacts": [...],
  "rationale": "..."
}
```

**展示 `rationale` 给用户**——让用户能在合并前看一眼判断是否合理。

### 3. 按需补充事实

仅对以下范围运行 `instructions/analyzer.md` 的事实提取（**不是全仓扫描**）：

- `new_modules`：完整提取该模块的字段
- `affected_modules` 中的项：仅重新提取可能被本次改动影响的字段（`responsibilities` / `depends_on` / `description` / `endpoints`），其余字段保留 existing

输出一个 `delta` 对象（与 schema 同形的子集），不要直接写盘。

### 4. Merge

按 `instructions/knowledge_merge.md` 执行 Merge：

```
merged = merge(existing, delta, impact)
```

**核心保护**：未被 `impact.affected_*` 标记的项，即使 `delta` 里碰巧带了它的字段，也跳过——这条规则在 merge 文档里明确。

### 5. Schema 校验

同 `full_scan.md` 第 3 步。失败则不写盘，要求用户介入。

通过后用 Write 工具覆写 `.ddo/knowledge.json`。

### 6. 渲染受影响 Artifact

按 `instructions/render.md` 执行，`targets` = `impact.affected_artifacts`。

**未受影响的 Artifact 不重写**——这是增量更新的核心收益。

### 7. 更新状态

调用 `scripts/update_state.sh knowledge_update`。该脚本会：

- `knowledge_update_count` 自增
- 更新 `last_update_time`

### 8. 摘要

```
DDO Context KNOWLEDGE_UPDATE 完成。
Impact:
  - affected modules:  user-service, auth-middleware
  - affected domains:  identity
  - rationale:         <第 2 步的 rationale 原文>

Merge:
  - 新增 modules:      refresh-token-handler
  - 更新 modules:      user-service（responsibilities += "刷新访问令牌"）

渲染（仅受影响）：
  - AGENTS.md
  - docs/architecture.md
  - docs/workflow.md
保持不变：
  - docs/rules.md
```

## 错误处理

- `existing.knowledge.json` 解析失败或 schema 不通过 → 提示用户用 FULL_SCAN 重建（损坏的 Model 不应被增量修补）
- impact 阶段标记影响超过 70% 的 modules → 仍执行，但提示用户考虑改用 FULL_SCAN
- analyzer 补充事实阶段失败 → 跳过该项，把它列进摘要的"未能更新"清单
- 校验失败 → 不写盘
- 渲染单个 Artifact 失败 → 跳过该项，继续

## 与 FULL_SCAN 的边界

KNOWLEDGE_UPDATE **从不**重新扫描整个仓库；它只读 inputs 指向的具体范围。如果用户想"顺便重新对一遍全仓"，请引导他们用 FULL_SCAN。
