#requires -Version 7.0
<#
.SYNOPSIS
    中国国家图书馆《正统道藏》高清 PDF 批量下载（PowerShell 7）。

.DESCRIPTION
    读取同目录 nlc-volumes.csv（由国图页内嵌数据生成，4,752 册，含书别、册次、对象号、bid），
    逐册从 read.nlc.cn 取 token 并下载 PDF 到上一级目录：
        国图藏正统道藏/道藏/第0001册_SBGJ00145_00001.pdf
        国图藏正统道藏/續道藏/第0001册_SBGJ12036_00001.pdf
    已存在且大于 10 KB 的 PDF 自动跳过（断点续传）。

.PARAMETER Book
    要下载的书别：all（默认）、正统道藏、万历续道藏。

.PARAMETER Throttle
    并发数，默认 3。

.PARAMETER Max
    最多处理前 N 册（0 = 全部），便于先测试。

.PARAMETER Cookie
    可选的国图登录 Cookie。一般无需登录即可下载；若取 token 失败，
    可在浏览器登录 read.nlc.cn 后复制 Cookie，或通过环境变量 NLC_COOKIE 提供。

.PARAMETER DryRun
    只列出将要下载的册，不实际下载。

.EXAMPLE
    pwsh -File scripts/download-nlc-daozang-pdfs.ps1
    pwsh -File scripts/download-nlc-daozang-pdfs.ps1 -Book 万历续道藏 -Throttle 4
    pwsh -File scripts/download-nlc-daozang-pdfs.ps1 -Max 20
    pwsh -File scripts/download-nlc-daozang-pdfs.ps1 -Book 正统道藏 -DryRun
#>
[CmdletBinding()]
param(
    [ValidateSet('all', '正统道藏', '万历续道藏')]
    [string]$Book = 'all',
    [int]$Throttle = 3,
    [int]$Max = 0,
    [string]$Cookie = $env:NLC_COOKIE,
    [switch]$DryRun
)

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

# 统一 UTF-8，避免中文输出／路径乱码
$utf8 = [System.Text.UTF8Encoding]::new($false)
try {
    [Console]::InputEncoding  = $utf8
    [Console]::OutputEncoding = $utf8
    $OutputEncoding = $utf8
} catch { }
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

$base = Split-Path -Path $PSScriptRoot -Parent
$root = Join-Path $base '国图藏正统道藏'
$csv  = Join-Path $PSScriptRoot 'nlc-volumes.csv'
if (-not (Test-Path -LiteralPath $csv))  { throw "找不到清单：$csv" }
if (-not (Test-Path -LiteralPath $root)) { throw "找不到影像目录：$root" }

$rows = Import-Csv -LiteralPath $csv -Encoding utf8
if ($Book -ne 'all') { $rows = $rows | Where-Object { $_.'书别' -eq $Book } }
$rows = @($rows)
if ($Max -gt 0) { $rows = @($rows | Select-Object -First $Max) }

# 断点续传：已存在且大于 10 KB 的 PDF 视为已完成
$done = @{}
foreach ($b in @('正统道藏', '万历续道藏')) {
    $dirBook = if ($b -eq '正统道藏') { '道藏' } else { '續道藏' }
    $dir = Join-Path $root $dirBook
    Get-ChildItem -LiteralPath $dir -Filter '第*册_*.pdf' -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Length -gt 10240 } |
        ForEach-Object { $done["$b|$($_.Name.Substring(0, 6))"] = $true }
}
$todo = @($rows | Where-Object { -not $done["$($_.'书别')|$('第{0:D4}册' -f [int]$_.'册次')"] })

Write-Host ("待下载 {0} 册（范围共 {1} 册，并发 {2}）" -f $todo.Count, $rows.Count, $Throttle)
if ($todo.Count -eq 0) { Write-Host '全部已存在，无需下载。'; return }

if ($DryRun) {
    $todo | Select-Object -First ([Math]::Min(10, $todo.Count)) | ForEach-Object {
        "  {0} 第{1:D4}册 bid={2} 对象号={3}" -f $_.'书别', [int]$_.'册次', $_.bid, $_.'对象号'
    }
    Write-Host '（-DryRun：只列出，不下载）'
    return
}

$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/160.0.0.0 Safari/537.36 Edg/160.0.0.0'
$referer = 'http://read.nlc.cn/static/webpdf/lib/WebPDFJRWorker.js?h=0.29527337592322755'
$useCookie = -not [string]::IsNullOrWhiteSpace($Cookie)
$progressLog = Join-Path $PSScriptRoot '_下载进度-nlc.log'

Write-Host "进度日志：$progressLog"
$sw = [System.Diagnostics.Stopwatch]::StartNew()

$results = $todo | ForEach-Object -ThrottleLimit $Throttle -Parallel {
    $r = $_
    $root = $using:root
    $ua = $using:ua
    $referer = $using:referer
    $Cookie = $using:Cookie
    $useCookie = $using:useCookie
    $utf8 = $using:utf8
    $progressLog = $using:progressLog

    $bid = [string]$r.bid
    $vol = [int]$r.'册次'
    $book = $r.'书别'
    $dirBook = if ($book -eq '正统道藏') { '道藏' } else { '續道藏' }
    $dir = Join-Path $root $dirBook

    $hdr = @()
    if ($useCookie) { $hdr = @('-H', "Cookie: $Cookie") }

    $pageUrl = "http://read.nlc.cn/OutOpenBook/OpenObjectBook?aid=892&bid=${bid}.0"
    $s = (& curl.exe -s --max-time 60 -A $ua @hdr $pageUrl) -join "`n"
    $tk = [regex]::Match($s, 'tokenKey="([^"]*)"').Groups[1].Value
    $tm = [regex]::Match($s, 'timeKey="([^"]*)"').Groups[1].Value
    $pdf = [regex]::Match($s, "pdfname= '([^']*)'").Groups[1].Value

    if (-not $tk) {
        $res = [pscustomobject]@{ 书别 = $book; 册次 = $vol; bid = $bid; 结果 = '取token失败'; 大小 = 0; 文件 = '' }
        try { [IO.File]::AppendAllText($progressLog, ("{0} 第{1:D4}册 取token失败`r`n" -f $book, $vol), $utf8) } catch { }
        return $res
    }

    $name = if ($pdf) { ($pdf -split '/')[-1] } elseif ($r.'对象号') { $r.'对象号' + '.pdf' } else { "SBGJ_$bid.pdf" }
    $file = Join-Path $dir ("第{0:D4}册_{1}" -f $vol, $name)
    $tmp  = $file + '.part'
    $u = "http://read.nlc.cn/menhu/OutOpenBook/getReaderNew?aid=892&bid=${bid}.0&kime=$tm&fime=$tm"
    $null = & curl.exe -s --max-time 600 -o $tmp -A $ua @hdr -H "Referer: $referer" -H "myreader: $tk" -H 'Range: bytes=0-' $u

    $len = if (Test-Path -LiteralPath $tmp) { (Get-Item -LiteralPath $tmp).Length } else { 0 }
    $isPdf = $false
    if ($len -gt 1024) {
        $fs = [IO.File]::OpenRead($tmp)
        $buf = New-Object byte[] 5
        $null = $fs.Read($buf, 0, 5)
        $fs.Close()
        $isPdf = ([Text.Encoding]::ASCII.GetString($buf) -eq '%PDF-')
    }
    if ($isPdf) {
        Move-Item -LiteralPath $tmp -Destination $file -Force
        $res = [pscustomobject]@{ 书别 = $book; 册次 = $vol; bid = $bid; 结果 = 'OK'; 大小 = $len; 文件 = (Split-Path -Path $file -Leaf) }
    } else {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
        $res = [pscustomobject]@{ 书别 = $book; 册次 = $vol; bid = $bid; 结果 = "失败(size=$len)"; 大小 = 0; 文件 = '' }
    }

    try {
        [IO.File]::AppendAllText($progressLog, ("{0} 第{1:D4}册 {2} {3}`r`n" -f $book, $vol, $res.结果, $res.文件), $utf8)
    } catch { }
    $res
}

$sw.Stop()
$ok  = @($results | Where-Object { $_.结果 -eq 'OK' })
$bad = @($results | Where-Object { $_.结果 -ne 'OK' })
$sum = ($ok | Measure-Object -Property 大小 -Sum).Sum

Write-Host ("完成 {0} 册 / 失败 {1} 册，合计 {2:N2} GB，用时 {3:N1} 分钟" -f $ok.Count, $bad.Count, ($sum / 1GB), $sw.Elapsed.TotalMinutes)
if ($bad.Count -gt 0) {
    $log = Join-Path $PSScriptRoot '_失败清单-nlc.txt'
    $lines = @($bad | ForEach-Object { "{0} 第{1:D4}册 bid={2} {3}" -f $_.'书别', [int]$_.册次, $_.bid, $_.结果 })
    [IO.File]::AppendAllLines($log, [string[]]$lines, $utf8)
    Write-Host "失败明细见 $log"
    $bad | Select-Object -First 10 | Format-Table -AutoSize | Out-String | Write-Host
}
