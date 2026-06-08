# Architecture — {{project.name}}

> 由 [DDO Context](https://github.com/ddo/ddo-context) 从 `.ddo/knowledge.json` 渲染生成。请勿手工编辑。

{{#if architecture.style}}
## Style

**{{architecture.style}}**

{{#if architecture.summary}}
{{architecture.summary}}
{{/if}}
{{/if}}

{{#if architecture.layers}}
## Layers

{{#each architecture.layers}}
{{@index}}. **{{.}}**
{{/each}}
{{/if}}

{{#if architecture.entry_points}}
## Entry Points

{{#each architecture.entry_points}}
- `{{.}}`
{{/each}}
{{/if}}

{{#if modules}}
## Modules

{{#each modules}}
### `{{id}}`

- **路径**：`{{path}}`
{{#if description}}- **描述**：{{description}}{{/if}}
{{#if responsibilities}}
- **职责**：
{{#each responsibilities}}  - {{.}}
{{/each}}
{{/if}}
{{#if depends_on}}- **依赖**：{{#each depends_on}}`{{.}}` {{/each}}{{/if}}

{{/each}}
{{/if}}

{{#if services}}
## Services

{{#each services}}
### `{{id}}`{{#if type}} — {{type}}{{/if}}

{{#if description}}{{description}}{{/if}}

{{#if modules}}
**Composed of modules**: {{#each modules}}`{{.}}` {{/each}}
{{/if}}

{{#if endpoints}}
**Endpoints**:
{{#each endpoints}}
- `{{method}} {{path}}`{{#if purpose}} — {{purpose}}{{/if}}
{{/each}}
{{/if}}

{{/each}}
{{/if}}

{{#if domains}}
## Domains

{{#each domains}}
### `{{id}}`

{{#if description}}{{description}}{{/if}}

{{#if modules}}**Modules**: {{#each modules}}`{{.}}` {{/each}}{{/if}}
{{#if services}}**Services**: {{#each services}}`{{.}}` {{/each}}{{/if}}
{{#if concepts}}**Key concepts**: {{#each concepts}}`{{.}}` {{/each}}{{/if}}

{{/each}}
{{/if}}
