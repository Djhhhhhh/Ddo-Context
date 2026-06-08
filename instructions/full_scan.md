# FULL_SCAN — 全量扫描流程

> 这份文档是 FULL_SCAN 模式的端到端流程编排。当 `.ddo/state.json` 不存在，或用户传入 `--force`，进入此模式。

## 触发场景

- 第一次初始化仓库（`.ddo/` 目录不存在）
- 用户显式 `/ddo-context init` 或 `--force`
- `state.json` 损坏或 schema 版本不兼容

## 流程

```
   1. init_state.sh    →  创建 .ddo/state.json（占位）
   2. analyzer.md      →  扫描仓库，输出 knowledge.json
   3. Schema 校验      →  必须通过 schemas/knowledge.schema.json
   4. render.md        →  按 outputs.json 渲染全部 Artifact
   5. update_state.sh  →  full_scan_count++、time stamp
   6. 摘要给用户
```

## 步骤细化

### 1. 初始化状态

调用 `scripts/init_state.sh`。该脚本会：

- 在仓库根创建 `.ddo/` 目录（若不存在）
- 写一个最小 `.ddo/state.json` 占位（`initialized: false`，待第 5 步确认成功后再翻为 true）

### 2. 仓库扫描与事实提取

按 `instructions/analyzer.md` 的规范执行：

- 读取必看文件清单
- 扫描顶层目录树（深度 2-3）
- 按字段族提取事实
- 输出符合 `schemas/knowledge.schema.json` 的 JSON

写入 `.ddo/knowledge.json`（2 空格缩进）。

### 3. Schema 校验

校验项（LLM 在写盘前自检）：

- 顶层必填：`version`、`project`、`project.name`
- 所有 `id` 字段满足 `^[a-z0-9][a-z0-9-_/]*$`
- 引用完整性：`domains[].modules` 指向的 id 必须在 `modules` 列表里存在；`domains[].services`、`services[].modules`、`workflows[].domains/modules` 同理
- 枚举值合法：`commands[].category` 必须在 schema 允许的集合内

校验失败 → 修复后重写，仍失败 → 报错给用户并停止流程，**不要写出半成品 knowledge.json**。

### 4. 渲染全部 Artifact

按 `instructions/render.md` 执行。`targets` 来源：

```
config_path = repo_root + "/config.json"
if exists(config_path):
    targets = read(config_path).outputs        # 用户覆盖
else:
    targets = read("<skill>/config/outputs.default.json").outputs
```

对每个 target：读模板 → 替换占位符 → 写盘。

### 5. 更新状态

调用 `scripts/update_state.sh full_scan`。该脚本会：

- 把 `state.json.initialized` 翻为 `true`
- `full_scan_count` 自增
- 更新 `last_update_time`（UTC ISO8601）

### 6. 摘要

给用户输出一段简短结果：

```
DDO Context FULL_SCAN 完成。
Knowledge Model（.ddo/knowledge.json）：
  - 12 modules，3 services，2 domains
  - 8 commands，5 conventions
渲染产物：
  - AGENTS.md
  - docs/rules.md
  - docs/architecture.md
  - docs/workflow.md
```

## 错误处理

- 仓库根不存在 / 不可写 → 报错停止
- analyzer 阶段抛错 → 不要清理已写入的 `.ddo/`，但保留报错信息让用户排查
- 渲染阶段单个 Artifact 失败 → 跳过该项，继续渲染其他，最后汇总报告失败列表
- schema 校验失败 → 不写 `knowledge.json`，要求用户介入

## 与 KNOWLEDGE_UPDATE 的边界

FULL_SCAN **完全重建** Knowledge Model，**不读取**已存在的 `.ddo/knowledge.json`。如果用户希望"在已有知识上补全"，应该用 KNOWLEDGE_UPDATE 而不是 FULL_SCAN。
