# Renderer — 模板渲染规范

> 这份文档规范"从 Knowledge Model 渲染 Artifact"的步骤。**核心约束：Renderer 只能消费 Knowledge Model 与模板，不允许读取仓库源码。**

## 黄金法则

1. **唯一信源 = `knowledge.json` + 模板。** 渲染过程中绝不打开任何源码文件、配置文件或 README。如果 Knowledge Model 里没有的信息，模板就空着——不要去仓库里"找"。
2. **不引入模板引擎。** LLM 自己理解占位符并替换；不要为了"更稳"去执行 Mustache/Handlebars 库。
3. **只渲染受影响的 Artifact**（KNOWLEDGE_UPDATE 模式下），由 `instructions/impact_analysis.md` 的输出决定。
4. **写盘前自检**：占位符全部被替换、空集合不要留下空标题。

## 输入

- `knowledge`：`.ddo/knowledge.json` 的完整内容
- `targets`：要渲染的 Artifact 清单
  - FULL_SCAN：`config/outputs.default.json`（或仓库根的 `config.json`，存在则覆盖）中列出的全部
  - KNOWLEDGE_UPDATE：`impact_analysis` 输出的 `affected_artifacts`
- `templates_dir`：默认 `<skill>/templates/`

## 模板占位符语法

模板里使用以下三种占位符，LLM 按字面语义解释：

### 1. 标量插值

```
{{path.to.field}}
```

例：`{{project.name}}` → 取 `knowledge.project.name`，找不到则替换为空字符串。

### 2. 列表迭代

```
{{#each modules}}
- **{{id}}** ({{path}}): {{description}}
{{/each}}
```

迭代 `knowledge.modules`。块内 `{{字段}}` 指代当前元素的字段；嵌套字段用 `{{当前.字段}}`。如果列表为空或缺失，整个 `{{#each}}...{{/each}}` 块（包括前后空行）一并删除。

支持嵌套迭代：

```
{{#each services}}
### {{id}}
{{#each endpoints}}
- `{{method}} {{path}}` — {{purpose}}
{{/each}}
{{/each}}
```

### 3. 条件块

```
{{#if architecture.style}}
**架构风格**：{{architecture.style}}
{{/if}}
```

判定规则：字段存在 + 非空字符串 + 非空数组 + 非 null = "真"。"假"则连同 `{{#if}}...{{/if}}` 整块（含前后空行）删除。

支持否定：

```
{{#unless modules}}
（暂未识别出模块）
{{/unless}}
```

## 渲染步骤

对每个 target：

1. 读模板文件内容。
2. 自顶向下扫描占位符，按上述语法做替换。
3. **空块清理**：替换完成后扫一遍输出，连续空行折叠为最多一个；标题（`##`、`###`）下若立刻是另一个同级或更高级标题，删除空标题。
4. **占位符残留检查**：输出里若仍存在 `{{` 或 `}}`，意味着未识别的占位符——要么是模板拼写错误（向用户报告），要么是字段缺失（按"标量为空字符串、块整体删除"的规则补救）。
5. 用 Write 工具写入目标路径（路径来自 `outputs.json` 的 `target` 字段），UTF-8、LF 行尾。

## outputs.json 结构

```json
{
  "outputs": [
    { "template": "AGENTS.md.tpl",       "target": "AGENTS.md" },
    { "template": "rules.md.tpl",        "target": "docs/rules.md" },
    { "template": "architecture.md.tpl", "target": "docs/architecture.md" },
    { "template": "workflow.md.tpl",     "target": "docs/workflow.md" }
  ]
}
```

- `template`：相对 `templates_dir` 的文件名
- `target`：相对仓库根的输出路径（必要时自动创建父目录）

仓库根存在 `config.json` 时**完全覆盖**默认配置（不做合并）——这给用户最大的自定义自由。

## 写盘策略

- **FULL_SCAN**：每个 Artifact 都覆写。
- **KNOWLEDGE_UPDATE**：只覆写 `affected_artifacts` 列表中的目标。**未受影响的 Artifact 即使它依赖的模板能渲染，也不重写。**
- 写盘前可以做一次"diff dry-run"——读取目标文件现有内容、生成新内容、若两者完全一致则跳过 Write（避免无意义的 mtime 抖动）。这是优化，不是必须。

## 反模式（禁止）

- ❌ 在 Renderer 步骤里打开源码文件"补充信息"
- ❌ 在 Renderer 步骤里执行 git 命令
- ❌ 把 Knowledge Model 里没有的内容写进 Artifact（即使你"知道"它）
- ❌ 重写未受影响的 Artifact
- ❌ 渲染时静默吞掉占位符错误
- ❌ 输出里残留 `{{...}}`
