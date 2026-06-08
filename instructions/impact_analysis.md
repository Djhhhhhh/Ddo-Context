# Impact Analysis — 影响分析规范

> 这份文档规范 KNOWLEDGE_UPDATE 模式下的影响分析步骤。**V1 粒度：模块 / Domain 级**。目标是判断哪些 Knowledge Model 字段会被新输入影响、进而决定哪些 Artifact 需要重渲染。

## 黄金法则

1. **不影响则不更新。** 没有证据指向某个模块/domain，就不要把它列入影响范围。宁可漏报小改动，也不要无差别全更。
2. **粒度只到模块/Domain。** V1 不做行级、函数级、字段级影响分析。
3. **可解释。** 输出必须说清楚"为什么这些被影响"——`rationale` 字段是必填。

## 输入

- `existing`：当前 `.ddo/knowledge.json`
- `inputs`：本次的 Knowledge Inputs，可能是以下任意组合（来源对应需求文档的 5 类 Source）：
  - 代码变更：git diff / git log / PR 描述 / 改动文件清单
  - 仓库 Artifact：新增或修改的 README / ADR / 设计文档
  - 开发 Artifact：需求文档、技术方案、Review 结论、发布记录
  - Agent 产物：DDO-SWE 或其他 AI 工具的工作记录、Summary、Memory
  - 用户输入：本次调用时用户的自然语言描述

## 步骤

### 1. 归一化输入信号

把异构输入统一为"信号"列表，每条信号至少包含：

- `kind`：`file_change` / `doc` / `user_text` / `agent_artifact`
- `payload`：原始内容或路径
- `hint`（可选）：显式提示（如用户写"这次主要改了认证模块"）

### 2. 把信号映射到模块

对每条 `file_change` 信号：

- 查 `existing.modules[*].path`，找到匹配的 module（最长前缀匹配）。
- 没有匹配的 → 候选"新模块"（待 analyzer 补充事实）。

对 `doc` / `user_text` / `agent_artifact` 信号：

- 文本中显式提及的 module 名 / 业务名词 → 匹配到 `existing.modules` 或 `existing.domains`。
- 提及业务概念（如"登录"、"刷新令牌"）→ 通过 `domains[].concepts` 反查域，再扩展到该域下的 modules。

### 3. 扩散到反向依赖

对每个直接命中的 module，沿 `depends_on` 反向（即"依赖此模块的模块"）扩散一跳：

```
direct = {命中的 modules}
indirect = { m | m ∈ existing.modules ∧ direct ∩ m.depends_on ≠ ∅ }
affected_modules = direct ∪ indirect
```

V1 只扩散 **一跳**——避免雪崩式标记。

### 4. 由 modules 推导 domains

```
affected_domains = { d.id | d ∈ existing.domains ∧ d.modules ∩ affected_modules ≠ ∅ }
```

加上文本中显式提及的 domain。

### 5. 决定受影响的 Artifact

按以下默认映射（可被 `config/outputs.json` 覆盖）：

| Artifact | 何时受影响 |
|---|---|
| `architecture.md` | `affected_modules` 或 `affected_domains` 非空，或 `architecture.*` 字段被改 |
| `workflow.md` | `affected_domains` 非空，或 `workflows[*]` 字段被改 |
| `rules.md` | `conventions[*]` 字段被改 |
| `AGENTS.md` | 任何上述变化（AGENTS 是综合视图） |

注意：**只有 `affected_artifacts` 中的文件会被重渲染**；其余的保持磁盘原样不动。

## 输出

固定 JSON 结构（写入内存供后续步骤使用，无需落盘）：

```json
{
  "affected_modules":   ["user-service", "auth-middleware"],
  "affected_domains":   ["identity"],
  "new_modules":        [{"path": "src/refresh-token", "hint": "出现在 diff 但 existing 无匹配"}],
  "affected_artifacts": ["AGENTS.md", "architecture.md", "workflow.md"],
  "unaffected_artifacts":["rules.md"],
  "rationale": "diff 修改了 src/auth/* 与 src/user/refresh.ts；user-service 直接命中，auth-middleware 因 depends_on user-service 被扩散；identity domain 因 user-service 属于该域而受影响。conventions 未变，rules.md 不重渲染。"
}
```

`new_modules` 里的项需要交给 analyzer 补全事实后再合并。

## 边界情况

- **inputs 为空**：直接报错给用户——KNOWLEDGE_UPDATE 模式必须有输入；空输入应改用 `--force` 走 FULL_SCAN。
- **inputs 全是无关变更**（如 README typo）：返回 `affected_*` 全空 + `rationale` 解释，不重渲染任何 Artifact。
- **inputs 极大（diff 跨数十个模块）**：仍按本规则执行。如果 `affected_modules` 超过 `existing.modules` 的 70%，提示用户考虑改用 FULL_SCAN，但**不自动切换模式**——尊重用户意图。

## 反模式（禁止）

- ❌ "保险起见全部标记受影响"——这违背增量更新的设计目标
- ❌ 没有证据就猜测影响（"这个改动看起来可能会影响 deploy"）
- ❌ 跳过 `rationale`，让用户没法审计判断
- ❌ 多跳扩散依赖（V1 只一跳）
