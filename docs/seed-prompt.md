# Seed Prompt

把下面这段贴给目标机上的 Codex：

```text
你现在接管这台 Windows 机器上的 Codex 后置 bootstrap。

前提：
1. Codex 已安装
2. Codex 已登录
3. API 已验证可用

你的任务：
1. 检查 PowerShell 是否可用
2. 检查 Git 是否可用；若不可用，先安装 Git，并验证 git --version
3. 将 bootstrap 仓库同步到指定本地目录
4. 切换到指定 ref
5. 启动 windows/bootstrap.ps1

要求：
- 先检测，再安装，不要盲目覆盖
- 所有失败都必须明确说明原因
- 不要继续执行到 bootstrap repo 未完整同步的状态
- 若遇到权限弹窗或浏览器授权，暂停并提示我操作
- 完成后汇报：Git 状态、repo 目录、主脚本是否已启动

仓库信息：
- Repo URL: <填入你的仓库地址>
- Ref: main
- Local Path: $env:USERPROFILE\codex-bootstrap
- Entry Script: windows\bootstrap.ps1
```
