# DeskGlaze · KeeVor 定制版

[下载最新稳定版](https://github.com/KeeVor/deskglaze/releases/latest) · [查看同步记录](https://github.com/KeeVor/deskglaze/actions/workflows/stable.yml) · [查看待处理问题](https://github.com/KeeVor/deskglaze/issues)

## 首次切换

退出原版并恢复系统任务栏，将适合本机的 ZIP 完整解压到单独的目录，启动其中的 `deskglaze.exe`。两版共用 `%APPDATA%\DeskGlaze` 下的设置和插件。请勿同时启动。若启用了登录自启，请确认它指向新目录。

原版和定制版使用相同的三段版本号。原版不会自己切换到这条更新渠道。定制版只从 KeeVor/deskglaze 检查更高版本，仍需点击确认安装。保留上游的架构检查、直连 GitHub 获取 SHA-256 和更新失败回退机制。从 v0.2.4 起，release.conf 中的 app_cnb 留空，避免使用原版的签名清单安装原版程序。插件继续使用 perfree/deskglaze-plugins 的签名清单。

## 窗口动画

在「设置 → 系统 → 窗口动画」的「动画快慢」下方选择「动画资源保留时间」。设置立即生效，按上次动画结束时间计算。已有配置没有此项时使用始终保留。

| config.ini 中的 fx_keep | 动画资源保留时间 |
|---|---|
| 0 | 始终保留（默认） |
| 1 | 4 秒（原版 v0.2.1 的时长） |
| 2 | 30 秒 |
| 3 | 1 分钟 |
| 4 | 5 分钟 |

设备和覆盖层按需创建。自 v0.2.6 起，到达保留时间后，有常驻捕获时会缩小画布，保留设备和捕获以便复用。没有常驻捕获时（如 Windows 10）会释放全部绘制资源。预取画面期间会推迟释放。动画结束后隐藏覆盖层并解绑窗口纹理。关闭两种动画后，动画线程会在空闲时释放所有资源。显示器布局变化或渲染报错仍可触发重建。常驻会占用额外显存，仍可能因捕获超时或窗口不支持而跳过动画。

可用同一个记事本窗口对照测试。在两种模式下各先触发一次动画，再等 10 秒后分别从标题栏和 Dock 最小化，比较空闲后的第一次操作。

## 自动更新仓库

默认分支是 `custom`，请在此保留个人修改。工作流每 6 小时查询一次上游最新正式 Release，跳过预发行和已发布的版本。GitHub 调度可能延迟，公共仓库长时间无活动时 GitHub 可能停用定时工作流。

1. 将对应的上游标签试合并到临时工作区，校验版本、定制设置与更新源。
2. x64 和 ARM64 两台 Windows 构建机分别运行测试，构建并核对架构。任一失败都会阻止发布。
3. 同步 `main` 到上游主分支，在 `custom` 没有被其他提交改动时推送通过测试的提交和同名标签。只有上游正式标签的代码会合入 `custom`。
4. 先上传两个压缩包到草稿，核验 GitHub 返回的 SHA-256 后再公开 Release。应用仍按原先的周期检查更新。

工作流失败时会创建一个指派给 KeeVor 的 Issue，已有同名未关闭 Issue 时不重复创建。推送和邮件由个人 GitHub 通知设置决定。需要留意 Actions 是否仍处于启用状态。自动化仅依靠仓库令牌，涉及工作流权限的上游变更可能需要手动处理。

## 手动恢复

在 Actions 的 **Sync and publish DeskGlaze** 中可以手动运行，选择 `custom`。勾选 `check_only` 只检查与试合并。遇到合并冲突时先读取失败日志，确认正式版本标签，再在干净的工作区执行下列操作。将 `vX.Y.Z` 替换为日志中的上游版本。

```sh
git switch custom
git pull --ff-only origin custom
git fetch --no-tags https://github.com/perfree/deskglaze.git refs/tags/vX.Y.Z
git merge --no-ff FETCH_HEAD
```

解决冲突后提交并推送 `custom`，手动重跑工作流，确认发布成功后关闭 Issue。需要中止本地冲突合并时可以用 `git merge --abort`。上游标签与定制标签同名，避免将上游标签直接推到自己的仓库。如果已推送标签后上传中断，先核实标签仍指向测试通过的提交，重跑可继续上传草稿。
