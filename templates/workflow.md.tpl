# Workflows — {{project.name}}

> 由 [DDO Context](https://github.com/ddo/ddo-context) 从 `.ddo/knowledge.json` 渲染生成。请勿手工编辑。

{{#if workflows}}
{{#each workflows}}
## {{id}}

{{#if description}}{{description}}{{/if}}

{{#if trigger}}**触发**：{{trigger}}{{/if}}

{{#if domains}}**涉及 Domains**：{{#each domains}}`{{.}}` {{/each}}{{/if}}
{{#if modules}}**涉及 Modules**：{{#each modules}}`{{.}}` {{/each}}{{/if}}

{{#if steps}}
### 步骤

{{#each steps}}
{{@index}}. {{.}}
{{/each}}
{{/if}}

---

{{/each}}
{{/if}}

{{#unless workflows}}
（暂未在仓库中识别出明确的端到端工作流。提供设计文档或在 `/ddo-context update` 时描述工作流可补充此处。）
{{/unless}}

{{#if commands}}
## Operational Commands

{{#each commands}}
- **{{name}}**: `{{command}}`{{#if purpose}} — {{purpose}}{{/if}}
{{/each}}
{{/if}}
