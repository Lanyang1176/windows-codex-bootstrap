# Operator Runbook

## 部署前

1. 在目标机安装 Codex
2. 登录 Codex
3. 配好 API
4. 确认能在 Codex 中执行基本命令

## 现场执行

1. 打开目标机 Codex
2. 粘贴 `seed-prompt.md` 中的引导词
3. 确认 Seed 阶段完成：
   - Git 可用
   - 仓库同步成功
   - `windows/bootstrap.ps1` 已启动
4. 观察 Full Bootstrap 依次执行
5. 在 Feishu 节点完成浏览器 / SSO 授权
6. 记录最终结果：Core Success 或 Full Success

## 不要做

- 不要跳过 state-backup
- 不要在 Git 失败时强行进入模块脚本
- 不要中途手改 manifest 再继续跑
