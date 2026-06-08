# Project Rules — {{project.name}}

> 由 [DDO Context](https://github.com/ddo/ddo-context) 从 `.ddo/knowledge.json` 渲染生成。请勿手工编辑。

{{#if conventions}}
## Conventions

{{#each conventions}}
### {{scope}}

{{rule}}

{{#if source}}_Source: `{{source}}`_{{/if}}

{{/each}}
{{/if}}

{{#unless conventions}}
（暂未在仓库中识别出明确的项目约定。运行 `/ddo-context update` 并提供约定文档可补充此处。）
{{/unless}}

{{#if commands}}
## Commands referenced by these rules

{{#each commands}}
- **{{name}}**: `{{command}}`{{#if purpose}} — {{purpose}}{{/if}}
{{/each}}
{{/if}}
