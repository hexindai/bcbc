# AGENTS.md

## 项目概述

`bcbc`（China UnionPay Bank Card BIN Checker）是一个查询中国银联银行卡 BIN 的 Go 工具，同时提供 CLI 和 HTTP 服务，也可作为 Go 包 `github.com/hexindai/bcbc/bank` 使用。

## 目录结构

- `main.go`、`cmd/`：Cobra CLI 入口及子命令（`search`、`list`、`random`、`serve`、`version`）
- `bank/`：BIN 查询核心（前缀树实现）、错误定义、测试，以及生成文件 `bin.go` / `name.go`
- `data/`：数据源 CSV
  - `data/bin.csv`：`bin,bank,type,length`
  - `data/name.csv`：`bank,name`
- `scripts/`：POSIX awk 脚本，用于 BIN 校验、排序和生成 Go 代码
- `response/`：查询结果格式化（text/json）与 HTTP 响应
- `.github/workflows/`：CI 与 release 工作流
- `.github/dependabot.yml`：Dependabot 配置（`gomod` + `github-actions`，每周）
- `.goreleaser.yml`：GoReleaser 发布配置

## 环境要求

- Go >= 1.26.0（见 `go.mod`）
- `make`
- POSIX `awk`（不需要 gawk）
- `curl`（仅 `make add` 需要）
- 发布由 GitHub Actions + GoReleaser 完成，本地无需安装 goreleaser

## 常用命令

- `make build`：排序 `data/bin.csv`，生成 `bank/bin.go` 和 `bank/name.go`，执行 gofmt 并构建
- `make test`：先 build，再运行 `go test github.com/hexindai/bcbc/bank`
- `make all`：clean + build + test（CI 使用）
- `make clean`：删除生成文件并清理 Go 缓存
- `make add len=16 bin=621245`：调用支付宝 BIN 校验接口验证并追加 BIN，然后排序；`DEBUG=1 make add ...` 可输出接口原始响应
- `go test ./...`
- `go run . search -c 6222021234567890123 -o json`
- `go run . serve -p :3232`

## 数据与生成文件

- `bank/bin.go` 和 `bank/name.go` 是生成文件，不要直接手动编辑；修改 `data/*.csv` 后运行 `make build`。
- `data/bin.csv` 由 `scripts/sort-bin.awk` 按 BIN 字符串字典序、再按 length 数值排序，并按 `bin:length` 去重（后出现的覆盖先出现的）。`make build` 会重写该文件，提交前检查 `git diff`，避免无关重排。
- `scripts/*.awk` 必须保持 POSIX awk 兼容，不要使用 gawk 扩展（如 `PROCINFO`、`|&`、`systime()`、三参数 `match()`）。
- 新增银行名称：在 `data/name.csv` 添加 `CODE,中文名称`，再运行 `make build`。
- 新增 BIN：优先使用 `make add`，或手动编辑 `data/bin.csv` 后运行 `make build`。

## 测试与 CI

- CI：`.github/workflows/ci.yml`，在 push 到 `master` 和 PR 时于 ubuntu/macOS/windows 运行 `make all`（忽略 markdown 变更）。
- Dependabot：`.github/dependabot.yml` 每周检查 `gomod` 和 `github-actions` 更新；仓库的 Dependabot security updates 已启用。
- 修改代码或数据后至少运行 `make all` 或 `go test ./...`。

## 发布流程

发布通过推送 `v*.*.*` 格式的 git tag 触发 `.github/workflows/release-bin.yml`。

### 发布步骤

1. 确保在 `master` 分支且工作区干净，拉取最新代码。
2. 更新 `cmd/bcbc.go` 中的 `BCBCVERSION` 常量，格式不带 `v`，例如 `0.0.17`。
3. 如本次发布包含数据更新，运行 `make build` 重新生成 `bank/bin.go` / `bank/name.go`，并确认 `data/bin.csv` 没有意外重排。
4. 运行 `make all`（或至少 `go test ./...`）确保通过。
5. 提交版本号变更，例如：
   ```bash
   git add cmd/bcbc.go
   git commit -m "Release v0.0.17"
   ```
6. 创建并推送 annotated tag：
   ```bash
   git tag -a v0.0.17 -m "Release v0.0.17"
   git push origin master
   git push origin v0.0.17
   ```
7. GitHub Actions 自动执行：
   - `make build`
   - `goreleaser release --clean`（使用 `.goreleaser.yml`）
   - 构建 linux/darwin/windows 二进制（`CGO_ENABLED=0`），生成 macOS universal binary、tar.gz 归档、sha256 checksums，并创建 GitHub Release
8. 发布后检查：
   - Actions 中 `bcbc-release-bin-wf` 工作流成功
   - `gh release view v0.0.17` 确认 assets 包含各平台包和 `bcbc_0.0.17_checksums.txt`
   - 下载/安装后运行 `bcbc version` 确认输出 `bcbc version 0.0.17`

### 发布注意事项

- tag 必须匹配 `v*.*.*`，否则不会触发 release workflow。
- `cmd/bcbc.go` 中的 `BCBCVERSION` 必须与 tag 一致（tag 带 `v`，常量不带）。
- 发布 workflow 使用仓库自带的 `GITHUB_TOKEN`，且未显式声明 `permissions`；若创建 Release 失败，先检查仓库默认 token 权限是否允许 `contents: write`。
- `.github/workflows/release-bin.yml` 使用 `goreleaser/goreleaser-action@v7` 且 `version: latest`，发布前可关注 GoReleaser 与 `.goreleaser.yml` 的兼容性。
- 不要手动上传 release 资产，由 release workflow 生成。
