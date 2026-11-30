# PH Video Downloader

跨平台视频下载管理器，目标平台：Windows + Android。

## 当前实现范围
- Flutter 跨平台客户端
- 简体中文、深色/浅色主题
- 下载任务列表与本地历史记录的项目骨架
- GitHub Actions 自动构建 Windows ZIP 与 Android APK
- 仅支持用户有权保存、且来源网站明确允许下载的媒体直链；不绕过 DRM、付费墙、登录限制或访问控制

## Pornhub 兼容说明
Pornhub 普通视频页面不代表存在可合法下载的媒体直链。应用不会抓取、破解或提取受保护的视频流。只有在创作者/平台明确授权并提供下载地址时，才可将地址导入下载器。

## 构建
工作流位于 `.github/workflows/build.yml`，推送代码或手动运行即可触发。
