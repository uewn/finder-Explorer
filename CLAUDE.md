# CLAUDE.md

这个仓库的接手文档在 **`HANDOFF.md`**（环境、构建、测试、打包、签名、同步上游、已知坑），
本地定制清单在 **`LOCAL-CHANGES.md`**，通用编码约定在 **`AGENTS.md`**。

三条硬性提醒：

1. 不要用裸 `dotnet test` 判断成败，用 `bash Tools/Testing/run-tests.sh fast`。
2. 不要修改 `ThirdParty/*/NOTICE.md`，打包校验会失败。
3. 改动前先看 `HANDOFF.md` 第 7 节：本仓库是 fork，有 20 多个文件是本地定制，
   同步上游必须走 `Tools/Upstream/sync-upstream.sh`，不能直接 merge。
