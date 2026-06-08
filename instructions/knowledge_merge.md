# Knowledge Merge — 增量合并规范

> 这份文档规范 KNOWLEDGE_UPDATE 模式下，如何把新增的 Knowledge Inputs 合并进既有 `knowledge.json`。**核心原则：Merge，不是 Replace。**

## 黄金法则

1. **保留未受影响的字段。** 任何不在 `affected_modules` / `affected_domains` 范围内的字段，**逐字保留**，不重写、不重排序、不重新格式化。
2. **列表合并按 id，不整体覆盖。** `modules` / `services` / `domains` / `workflows` 这类带 `id` 的列表，按 id 做"upsert"——存在则字段级合并，不存在则追加。
3. **冲突时新输入胜出，但要可解释。** 若新输入与旧字段冲突，采用新值，并在合并后的提交摘要中明确说出来。
4. **Schema 是兜底。** Merge 完成后，结果必须仍通过 `knowledge.schema.json` 校验。

## 输入

- `existing`：当前 `.ddo/knowledge.json` 内容
- `delta`：本次需要合入的事实片段，结构与 schema 同形（可只含子集字段）
- `impact`：来自 `instructions/impact_analysis.md` 的输出（指明哪些 module/domain 受影响）

## 合并算法

按字段族分别处理：

### 顶层标量字段 (`version`, `project`)

`project` 子字段做浅合并：

- `delta.project.<key>` 存在 → 覆盖
- `delta.project.<key>` 缺失 → 保留 `existing.project.<key>`
- `version` 永远以 `existing.version` 为准（schema 升级是单独流程，不在本次范围）

### `architecture`

子字段做浅合并：单值字段（`style`、`summary`）按"delta 存在则覆盖"；列表字段（`layers`、`entry_points`）按"集合并集，保留 existing 顺序，新元素追加到末尾"。

### 带 id 的列表（`modules` / `services` / `domains` / `workflows`）

对每个列表执行 **upsert by id**：

```
for item in delta.<list>:
    if existing 中存在同 id 项：
        if 该 id 不在 impact 范围内：跳过该 item   # 保护未受影响项
        else：字段级合并（标量 delta 优先，子列表用集合并集）
    else：追加到列表末尾
```

**关键约束**：上面"跳过"的逻辑保证了 `impact_analysis` 没标记为受影响的 module/domain，绝不会因为 delta 里碰巧带了它的字段就被改写。

字段级合并细则（针对单个 module/service/domain/workflow 项）：

- `id` / `path`：永不修改（修改 = 删除旧项 + 新增项，应通过显式重命名指令完成，V1 不做）
- `description`：delta 存在则覆盖
- `responsibilities` / `depends_on` / `tags` / `concepts` / `modules` / `services` / `steps`：集合并集，保留旧顺序，新元素追加。**禁止整体覆盖。**
- `endpoints`：按 `(method, path)` 二元组做 upsert
- `purpose` / `trigger` / `type`：delta 存在则覆盖

### `commands`

按 `name` 做 upsert：同名则 `command` / `purpose` / `category` 字段级覆盖（delta 存在的覆盖），不同名追加。

### `conventions`

按 `(scope, rule)` 二元组判重——完全相同则跳过，否则追加。**不删除旧约定**（约定是历史承诺，删除要走显式流程）。

### `key_files`

按 `path` upsert：同 path 则 `purpose` 覆盖，不同则追加。

## 删除语义（V1 简化）

V1 默认 **不通过 Merge 删除任何条目**。如果某模块真的被移除，由用户在下一次 FULL_SCAN 重建，或在 `delta` 中显式提供 `__remove` 标记（V1 不实现，留作未来扩展）。

理由：删除是不可逆操作，自动删除容易因增量信号不全而误伤；V1 优先保证"不丢知识"。

## 校验与输出

合并完成后必须：

1. **Schema 校验**：结果必须满足 `schemas/knowledge.schema.json`。
2. **引用完整性**：`domains[].modules` / `domains[].services` / `services[].modules` / `workflows[].domains` / `workflows[].modules` 引用的 id 必须在对应列表里存在。
3. **写回**：用 Write 工具覆写 `.ddo/knowledge.json`，2 空格缩进。
4. **变更摘要**：输出一段简短清单给用户，例如：

```
Merge 完成：
- 新增 modules：refresh-token-handler
- 更新 modules：user-service（responsibilities += "刷新访问令牌"）
- 未受影响项保留不变：services[*]、domains[*] 中除 identity 外全部
```

## 反模式（禁止）

- ❌ 用 delta 整体替换 existing
- ❌ 把列表"重新排序到更整齐"——保留原顺序就是稳定性
- ❌ 自作主张删除看起来"过时"的条目
- ❌ 静默修改 `id`
- ❌ 跳过 schema 校验直接写盘
