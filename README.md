# DDO Context

> **Repository Knowledge Manager** — 帮 AI 理解仓库，并维护仓库知识。

它做一件事：把仓库变成结构化的 Knowledge Model，再从这个 Model 渲染出各种 AI 能消费的 Context 文件。

```
Repository → Analyzer → Knowledge Model → Renderer → Artifacts
```

`Knowledge Model`（`.ddo/knowledge.json`）是**唯一可信来源**。所有 Context 文件都只是该 Model 的不同视图。

## 安装

DDO Context 以 Skill 形态分发，**不绑定任何特定 AI 工具**。把整个目录放到你所用 AI 工具识别 Skill 的位置即可——`SKILL.md` 是入口。

## 使用

在任意仓库根目录下，触发 Skill：

```
/ddo-context init
```

完成首次扫描，生成：

- `.ddo/knowledge.json` — Knowledge Model（唯一可信来源）
- `.ddo/state.json` — 生命周期状态
- `AGENTS.md`、`docs/rules.md`、`docs/architecture.md`、`docs/workflow.md` — 渲染产物（可通过 `config.json` 覆盖）

之后每次仓库有变化，运行：

```
/ddo-context update 这次新增了 RefreshToken 功能，影响 auth 模块
```

DDO Context 会：

1. 影响分析：识别受影响的模块 / domain / artifact，并把判定理由展示给你
2. 仅对受影响项补充事实（**不**全仓重扫）
3. Merge 合并到 `knowledge.json`（不是覆盖）
4. **仅重渲染**受影响的 Artifact，未受影响的文件保持原样

## 自定义

仓库根放一个 `config.json`，**完全覆盖**默认输出映射：

```json
{
  "outputs": [
    { "template": "AGENTS.md.tpl",       "target": "AGENTS.md" },
    { "template": "architecture.md.tpl", "target": "ARCHITECTURE.md" }
  ]
}
```

你也可以在仓库放自定义模板（同名覆盖 Skill 内置）。Skill 内置模板覆盖 4 种典型 Context 文件，开箱即用。

## 设计原则（请始终遵守）

1. **Knowledge Model 是唯一可信来源**——所有 Artifact 必须从它渲染
2. **Analyzer 只提事实**——不写自然语言段落
3. **Renderer 只读 Model**——禁止在渲染时打开仓库源码
4. **KNOWLEDGE_UPDATE 是 Merge 而非 Replace**——未受影响的知识必须保留
5. **不影响则不更新**——Impact Analysis 决定一切，宁可漏报小改动，不要无差别全更

