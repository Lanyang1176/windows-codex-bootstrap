# Windows Codex Bootstrap

一个面向 Windows 的轻量 bootstrap 仓库。

使用方式：

1. 人工先在目标机安装 Codex、登录 Codex、跑通 API
2. 在 Codex 中使用 `docs/seed-prompt.md` 里的引导词
3. 由 Codex 先处理 Git，再拉起本仓库的 `windows/bootstrap.ps1`
4. Full Bootstrap 依次完成 prompts / AGENTS / skills / Superpowers / OMX / doctor / smoke-test

当前默认策略：

- Feishu 先按**手工配置**处理，不作为自动主流程的必过项
- 如需接管 Feishu，再单独启用 `06-feishu` 模块

项目级 Codex skill：

- `.codex/skills/windows-codex-bootstrap/SKILL.md`
- 用于让 Codex 在这个仓库里快速理解 bootstrap 结构、默认边界和执行顺序

当前目标：

- 先有一个结构完整、可继续填充的最小可行仓库
- 默认按 Windows amd64、用户级安装优先设计
- Feishu 默认先手工配置，后续可单独接回自动模块

安装源 GitHub 链接：

- Codex CLI: https://github.com/openai/codex
- Git for Windows: https://github.com/git-for-windows/git
- Feishu CLI: https://github.com/larksuite/cli
- Superpowers: https://github.com/obra/superpowers
- OMX / oh-my-codex: https://github.com/Yeachan-Heo/oh-my-codex

目录：

- `docs/`：操作文档
- `prompts/`：通用提示词
- `templates/`：AGENTS 模板
- `skills/`：curated skills 清单
- `windows/`：主脚本、manifest、模块和公共函数
