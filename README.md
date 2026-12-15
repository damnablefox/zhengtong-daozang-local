# 正统道藏藏本 · 本地影像资源

明正统十年（1445）内府刻本《正统道藏》三家藏本的本地影像目录、总览索引页与批量下载脚本。影像文件（PDF／JPG）体积过大，**不纳入本仓库**；仓库只保留索引页面、目录结构与下载工具，把影像放入对应目录（或运行下载脚本）后即可离线使用。

> 藏本顺序约定：凡涉及三家藏本的介绍、列表与数据来源，一律按 **国图藏本 → 青博藏本 → 日本宫内厅藏本** 排列。

---

## 藏本一览

| 顺序 | 藏本 | 收藏机构 | 规模 | 影像形态 | 存放位置／取用 |
|---|---|---|---|---|---|
| 1 | **国图藏本** | 中国国家图书馆（善本 02607《道藏》、02608《續道藏》） | 4,752 册（道藏 4,568 册 187,883 页 + 續道藏 184 册 11,476 页）／199,359 页／35.22 GB | PDF，每册一份，内嵌 JPEG2000 单页影像 | `国图藏正统道藏/道藏/`、`国图藏正统道藏/續道藏/` |
| 2 | **青博藏本** | 青岛市博物馆（万历二十七年敕赐嶗山太清宫） | 478 函（480 函位）／4,487 幅／57.79 GB | JPG，整册展开长卷（约 23,674 × 720 像素，单幅约 13–15 MB） | `青岛藏正统道藏/道藏/{函序4位}_{函號}/` |
| 3 | **日本宫内厅藏本** | 日本宫内厅书陵部（图书寮文库，书志 A007074） | 4,139 帖／97,868 叶 | 官网 IIIF 直链，**不入本地** | 合览页内嵌网络版索引；书影需联网 |

**合计**：3 家藏本、9,371 册／帖／函（青博按 480 函位计）、301,714 页／幅。

### 馆藏实情备注

- **国图藏本**：每册一个 PDF，命名 `第{册次4位}册_{对象号}.pdf`（对象号形如 `SBGJ00145_00001`），每册对应馆藏对象号与 `bid`。目录页提供严格的单页阅读：需要浏览器启动参数或一次目录授权，详见下方「页面使用」。
- **青博藏本**：馆藏缺第 169「知」、第 201「景」二函，编号留空不补，故 480 个函位实存 478 函。官方平台把第 102「發」与第 148「髮」都写作「发」，本地目录按函序分别建为 `0102_發`、`0148_髮`。
- **日本宫内厅藏本**：本仓库不保存其影像。合览页中的日本宫内厅页面取自「网络影像资源」仓库，已完整内嵌在合览页内；书影来自官网 IIIF 直链，需要联网。

---

## 目录结构

```text
本地影像资源/
├─ 正统道藏藏本·总览与索引·本地影像资源.html          # 合览版：左侧切换三家藏本
├─ 国家图书馆藏正统道藏-总览与索引-本地影像资源.html    # 国图藏本
├─ 青岛博物馆藏正统道藏-总览与索引-本地影像资源.html     # 青博藏本
├─ 国图藏正统道藏/
│   ├─ 道藏/            # 第0001册_SBGJ00145_00001.pdf …
│   └─ 續道藏/          # 第0001册_SBGJ12036_00001.pdf …
├─ 青岛藏正统道藏/
│   └─ 道藏/
│       └─ 0001_天/天_0001.jpg …   # 478 个函目录，4,487 幅 JPG
├─ scripts/
│   ├─ download-nlc-daozang-pdfs.ps1   # 国图藏本 PDF 批量下载（PowerShell 7）
│   ├─ download-qd-daozang-jpgs.ps1    # 青博藏本 JPG 批量下载（PowerShell 7）
│   ├─ nlc-volumes.csv                 # 国图藏本 4,752 册下载清单
│   └─ qingdao-figures.csv             # 青博藏本 4,487 幅下载清单
├─ .gitignore                          # 忽略 *.pdf、*.jpg 与脚本运行产物
└─ README.md
```

仓库用各目录下的 `.gitkeep` 保留目录骨架。克隆后把影像放回上述路径（或运行下载脚本），页面即可离线使用。

---

## 页面使用

- **合览版**（推荐）：直接打开 `正统道藏藏本·总览与索引·本地影像资源.html`。三家藏本页面已完整内嵌（`iframe srcdoc`），不依赖其他 HTML 文件；需与本仓库根目录的 `国图藏正统道藏/`、`青岛藏正统道藏/` 同级（克隆仓库本身即满足）。
- **国图藏本单页**：`国家图书馆藏正统道藏-总览与索引-本地影像资源.html`。PDF 阅览器基于 PDF.js 严格单页显示；`file://` 下直读本地 PDF 需给 Edge／Chrome 加启动参数 `--allow-file-access-from-files`（建议只用于专用快捷方式），不加参数时也可按页面提示点「本機檔案」授权目录。
- **青博藏本单页**：`青岛博物馆藏正统道藏-总览与索引-本地影像资源.html`。本地 JPG 直接按相对路径加载，无需授权。
- **日本宫内厅藏本**：合览版内嵌其索引，书影走官网 IIIF 直链，需联网。

阅览器按键统一为：`←` `→` 翻页／换幅（不跨册、不跨函），`↑` `↓` 换册／换函，`Home`／`End` 首末页，`Esc` 关闭。

---

## 下载影像

两个脚本均为 **PowerShell 7** 脚本（首行 `#requires -Version 7.0`，UTF-8 with BOM 并自动把控制台／输出设为 UTF-8，避免中文乱码），支持断点续传与文件头校验；运行产物（`scripts/_下载进度-*.log`、`scripts/_失败清单-*.txt`）不进仓库。

### 国图藏本（PDF）

```powershell
# 全部 4,752 册（约 35.22 GB）
pwsh -ExecutionPolicy Bypass -File scripts\download-nlc-daozang-pdfs.ps1

# 只下《續道藏》（184 册）
pwsh -ExecutionPolicy Bypass -File scripts\download-nlc-daozang-pdfs.ps1 -Book 續道藏

# 先试 5 册 / 只查看待下载清单
pwsh -ExecutionPolicy Bypass -File scripts\download-nlc-daozang-pdfs.ps1 -Max 5
pwsh -ExecutionPolicy Bypass -File scripts\download-nlc-daozang-pdfs.ps1 -DryRun
```

- 参数：`-Book all|道藏|續道藏`、`-Throttle`（并发，默认 3）、`-Max`、`-DryRun`、`-Cookie`（一般无需登录即可下载；若取 token 失败，可在浏览器登录 read.nlc.cn 后通过 `-Cookie` 或环境变量 `NLC_COOKIE` 提供）。
- 输出：`国图藏正统道藏/{道藏|續道藏}/第{册次4位}册_{对象号}.pdf`。
- 清单：`scripts/nlc-volumes.csv`，4,752 行；列 `书,册次,对象号,bid,页数,大小`，由国图藏本索引页内嵌数据导出。

### 青博藏本（JPG）

```powershell
# 全部 4,487 幅（约 57.79 GB）
pwsh -ExecutionPolicy Bypass -File scripts\download-qd-daozang-jpgs.ps1

# 只下一函（如第 480 函「英」）/ 只查看待下载清单
pwsh -ExecutionPolicy Bypass -File scripts\download-qd-daozang-jpgs.ps1 -Fun 480
pwsh -ExecutionPolicy Bypass -File scripts\download-qd-daozang-jpgs.ps1 -Max 5 -DryRun
```

- 参数：`-Throttle`（并发，默认 4）、`-Max`、`-Fun`（函序 1–480，0 为全部；缺 169、201）、`-Force`（重新下载已有文件）、`-DryRun`。
- 输出：`青岛藏正统道藏/道藏/{函序4位}_{函號}/{函號}_{幅序4位}.jpg`。
- 清单：`scripts/qingdao-figures.csv`，4,487 行；列 `函序,函字,幅序,相对路径,thumb`，由青博藏本索引页函目数据与官方影像直链对应生成。

> 全量下载前请预留空间：国图藏本 PDF 约 35.22 GB，青博藏本 JPG 约 57.79 GB。日本宫内厅藏本不使用本仓库脚本，其书影直接来自官网 IIIF。

---

## 数据来源与版权

三家藏本影像的著作权及相关权利归各收藏机构所有，本仓库不含影像副本：

1. **国图藏本** — 中国国家图书馆 · [中华古籍资源库](http://read.nlc.cn/)
2. **青博藏本** — 青岛市博物馆 · [数字展览](https://www.4dmodel.com/SuperTwoCustom/QingDao/#/text/24)
3. **日本宫内厅藏本** — 日本宫内厅书陵部 · [书志条目](https://db2.sido.keio.ac.jp/kanseki/bib_detail?bibid=007074)

浏览、下载、引用影像请遵守各馆的公开声明与使用条款；商业使用请自行取得授权。目录数据（册次、页数、经名等）系从各馆公开书目与清单整理。

---

## 相关仓库

- 本仓库（本地影像资源）：<https://github.com/damnablefox/zhengtong-daozang-local>
- 网络影像资源（网络版索引；日本宫内厅藏本页面来源）：<https://github.com/damnablefox/zhengtong-daozang>

## 说明

本项目为个人整理的古籍目录与本地阅读工具，非各收藏机构的官方产品。页面内嵌字体为京华老宋体（免费商用）与霞鹜文楷 LXGW WenKai（SIL Open Font License 1.1）。若发现册次、页数或路径有误，欢迎提交 Issue。
