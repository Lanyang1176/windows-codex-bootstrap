# Windows Codex Bootstrap

一个面向 Windows 的轻量 bootstrap 仓库。

使用方式：

1. 人工先在目标机安装 Codex、登录 Codex、跑通 API
2. 在 Codex 中使用 `docs/seed-prompt.md` 里的引导词
3. 由 Codex 先处理 Git，再拉起本仓库的 `windows/bootstrap.ps1`
4. Full Bootstrap 依次完成 prompts / AGENTS / skills / Superpowers / OMX / Feishu / doctor / smoke-test

当前目标：

- 先有一个结构完整、可继续填充的最小可行仓库
- 默认按 Windows amd64、用户级安装优先设计
- Feishu 模块包含最后的人工登录节点

目录：

- `docs/`：操作文档
- `prompts/`：通用提示词
- `templates/`：AGENTS 模板
- `skills/`：curated skills 清单
- `windows/`：主脚本、manifest、模块和公共函数
