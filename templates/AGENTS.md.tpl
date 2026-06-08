# {{project.name}} — Agent Guide

> 由 [DDO Context](https://github.com/ddo/ddo-context) 从 `.ddo/knowledge.json` 渲染生成。请勿手工编辑——通过更新 Knowledge Model 来更新本文件。

{{#if project.description}}
{{project.description}}
{{/if}}

## Project Snapshot

{{#if project.primary_language}}- 主语言：`{{project.primary_language}}`{{/if}}
{{#if project.frameworks}}- 框架：{{#each frameworks}}`{{.}}` {{/each}}{{/if}}
{{#if project.package_manager}}- 包管理器：`{{project.package_manager}}`{{/if}}
{{#if project.runtime}}- 运行时：`{{project.runtime}}`{{/if}}

{{#if architecture.style}}
## Architecture

- 风格：**{{architecture.style}}**
{{#if architecture.layers}}- 分层：{{#each architecture.layers}}`{{.}}` → {{/each}}{{/if}}
{{#if architecture.summary}}

{{architecture.summary}}
{{/if}}
{{/if}}

{{#if modules}}
## Modules

{{#each modules}}
### `{{id}}`
- 路径：`{{path}}`
{{#if description}}- {{description}}{{/if}}
{{#if responsibilities}}- 职责：
{{#each responsibilities}}  - {{.}}
{{/each}}{{/if}}
{{#if depends_on}}- 依赖：{{#each depends_on}}`{{.}}` {{/each}}{{/if}}
{{/each}}
{{/if}}

{{#if services}}
## Services

{{#each services}}
### `{{id}}` {{#if type}}({{type}}){{/if}}
{{#if description}}{{description}}{{/if}}
{{#if responsibilities}}
职责：
{{#each responsibilities}}- {{.}}
{{/each}}
{{/if}}
{{#if endpoints}}
端点：
{{#each endpoints}}- `{{method}} {{path}}` — {{purpose}}
{{/each}}
{{/if}}
{{/each}}
{{/if}}

{{#if domains}}
## Domains

{{#each domains}}
### `{{id}}`
{{#if description}}{{description}}{{/if}}
{{#if modules}}- 关联模块：{{#each modules}}`{{.}}` {{/each}}{{/if}}
{{#if concepts}}- 核心概念：{{#each concepts}}`{{.}}` {{/each}}{{/if}}
{{/each}}
{{/if}}

{{#if commands}}
## Common Commands

{{#each commands}}
- **{{name}}**: `{{command}}`{{#if purpose}} — {{purpose}}{{/if}}
{{/each}}
{{/if}}

{{#if conventions}}
## Conventions

{{#each conventions}}
- **{{scope}}**: {{rule}}{{#if source}} _(from `{{source}}`)_{{/if}}
{{/each}}
{{/if}}

{{#if key_files}}
## Key Files

{{#each key_files}}
- `{{path}}`{{#if purpose}} — {{purpose}}{{/if}}
{{/each}}
{{/if}}
