# Analyzer — 事实提取规范

> 这份文档是 Repository Analyzer 的执行规范。LLM 在 FULL_SCAN 模式下（或 KNOWLEDGE_UPDATE 中需要补充事实时）按本文档的规则从仓库中提取事实，输出符合 `schemas/knowledge.schema.json` 的 JSON 实例。

## 黄金法则

1. **只提事实，不写营销/解读/自然语言段落。** 所有输出必须落到 schema 字段；schema 之外的内容一律丢弃。
2. **不确定就留空。** 宁可字段缺失，也不要编造。
3. **稳定 id 优先。** `modules[].id` / `services[].id` / `domains[].id` 一旦定下来，后续增量更新会用它作为锚点；命名要稳定、可推断（kebab-case，与目录名/包名对齐）。
4. **Schema 是唯一契约。** 输出前在脑内对一遍 schema：必填字段是否齐全？枚举值是否合法？正则是否匹配？

## 信源优先级

按可信度从高到低排序，**优先用左侧信源**，左侧覆盖不到再看右侧：

| 字段族 | 一级信源 | 二级信源 |
|---|---|---|
| `project.name` / `project.primary_language` / `project.package_manager` / `project.runtime` | `package.json` / `pyproject.toml` / `go.mod` / `Cargo.toml` / `pom.xml` / `build.gradle` | README、目录结构 |
| `project.frameworks` | 上述清单中的 dependencies | import 语句、源码顶部声明 |
| `commands` | `package.json` 的 `scripts`、`Makefile`、`justfile`、`Taskfile.yml` | README "Getting started" 段落 |
| `architecture.style` / `architecture.layers` | 目录结构（`apps/` `services/` `domain/` `infrastructure/` 等典型布局）、ADR 文档 | README、设计文档 |
| `modules` | 顶层目录、monorepo 的 `packages/*` / `apps/*`、`go.mod` 多模块、`pyproject.toml` 的子包 | import 图 |
| `services` | `Dockerfile` / `docker-compose.yml` / k8s manifest / serverless 配置 / 二进制入口 | README 部署章节 |
| `domains` | `domain/` 目录、ADR、设计文档显式提到的 bounded context | 模块描述中的业务名词聚类 |
| `workflows` | 设计文档、README "工作流"章节、CI/CD 流水线 | 多模块协作的 import 链 |
| `conventions` | `.eslintrc*` / `.prettierrc*` / `ruff.toml` / `.editorconfig` / `CONTRIBUTING.md` / 仓库 commit 消息风格 | 代码实际风格 |
| `key_files` | 仓库根目录的常见文件 | — |

## 必看文件清单

无论项目大小，都要先扫这些：

- `README*` / `README.md`
- `package.json` / `pyproject.toml` / `go.mod` / `Cargo.toml` / `pom.xml` / `build.gradle*` / `Gemfile`
- `Makefile` / `justfile` / `Taskfile.yml`
- `Dockerfile*` / `docker-compose*.yml` / `compose.yml`
- `.github/workflows/*` / `.gitlab-ci.yml` / `.circleci/config.yml` / `Jenkinsfile`
- `CONTRIBUTING*` / `ARCHITECTURE*` / `docs/adr/*` / `docs/architecture/*`
- `.editorconfig` / `.eslintrc*` / `.prettierrc*` / `tsconfig.json` / `ruff.toml` / `pyproject.toml` 中的 `[tool.*]`

仓库顶层目录树（深度 2-3）必须扫一遍，用于推断 `modules` 与 `architecture.style`。

## 字段提取细则

### project
- `primary_language`：以源码文件数量加权决定，不要被脚本/配置文件干扰。
- `frameworks`：只列出在 dependencies 里实际存在的，不要从教程/blog 里推测。
- `package_manager`：以 lockfile 为准（`package-lock.json` → npm，`pnpm-lock.yaml` → pnpm，`yarn.lock` → yarn，`poetry.lock` → poetry）。

### modules
- 一个模块 = 一个有清晰职责的代码单元，**不是每个目录都是模块**。判定门槛：有自己的入口/导出、有内聚的职责、可以单独描述。
- `id` 用 kebab-case，尽量与目录/包名一致（如目录 `userService/` → id `user-service`）。
- `responsibilities`：3-5 条短句，动宾结构（"管理用户会话"、"校验登录请求"）。
- `depends_on` 只填能从 import / package dep 静态确认的，不要凭感觉。

### services
- 一个 service = 一个可独立运行的进程或可部署单元。
- 只有项目里真的存在多个独立部署目标时才填多个；单体应用就一个 service。
- `endpoints` 只在能从路由表/OpenAPI/路由装饰器中可靠提取时才填，**否则留空**。

### domains
- 只在项目显式做过 DDD/有 ADR 划分 bounded context、或目录有清晰业务命名（`order/` `payment/` `inventory/`）时才填。
- 强行划分的 domain 比没有 domain 更糟，宁可留空。

### workflows
- 仅在文档（README / ADR / 设计文档）显式描述了某个端到端流程时才填。
- `steps` 是有序的，每步一个简短描述。

### commands
- 全部从配置文件提取，**不要把 README 里的示例命令当 commands**（除非那是唯一入口）。
- 同名命令以 Makefile > package.json scripts 的顺序优先（如果两边都有）。

### conventions
- 必须有 `source` 字段指向规则出处，没有出处就不要写。
- 规则要可执行（"4 空格缩进"、"测试文件以 `.test.ts` 结尾"），不要写"代码要清晰"这种废话。

## 反模式（禁止）

- ❌ 写 "This project is a modern web application that..." 这类自然语言描述
- ❌ 复制 README 段落到字段里
- ❌ 编造不存在的模块/服务来"让结构更完整"
- ❌ 用 framework 默认值代替仓库实际值
- ❌ 在 `id` 字段使用空格、大写、中文
- ❌ 把临时脚本（`scripts/temp.sh`）当成 `commands`

## 输出协议

1. 先写 JSON 到内存中。
2. 自检：必填字段齐全？所有 `id` 满足正则？所有引用（`domains[].modules` 指向的 module id）都存在？
3. 写入目标仓库的 `.ddo/knowledge.json`（使用 Write 工具，2 空格缩进）。
4. 输出一段简短摘要给用户：识别出 N 个模块、M 个服务、K 个 domain、L 条 commands。
