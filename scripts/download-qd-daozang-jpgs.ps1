#requires -Version 7.0
<#
.SYNOPSIS
    青岛市博物馆《正统道藏》高清 JPG 批量下载（PowerShell 7）。

.DESCRIPTION
    读取同目录 qingdao-figures.csv（4,487 幅，由青岛页内嵌数据与馆方影像直链生成），
    下载到上一级目录：
        青岛藏正统道藏/道藏/0001_天/天_0001.jpg
        ……
    已存在且大于 1 KB 的 JPG 自动跳过（断点续传）。全部 4,487 幅，约 57.8 GB。

.PARAMETER Throttle
    并发数，默认 4。

.PARAMETER Max
    最多处理前 N 幅（0 = 全部）。

.PARAMETER Fun
    只处理指定千字文序（1–480，例如 -Fun 480），0 = 全部。缺函 169（知）、201（景）无影像。

.PARAMETER Force
    已存在也重新下载。

.PARAMETER DryRun
    只列出将要下载的幅，不实际下载。

.EXAMPLE
    pwsh -File scripts/download-qd-daozang-jpgs.ps1
    pwsh -File scripts/download-qd-daozang-jpgs.ps1 -Fun 480
    pwsh -File scripts/download-qd-daozang-jpgs.ps1 -Max 5 -DryRun
#>
[CmdletBinding()]
param(
    [int]$Throttle = 4,
    [int]$Max = 0,
    [int]$Fun = 0,
    [switch]$Force,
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
$root = Join-Path $base '青岛藏正统道藏'
$csv  = Join-Path $PSScriptRoot 'qingdao-figures.csv'
if (-not (Test-Path -LiteralPath $csv))  { throw "找不到清单：$csv" }
if (-not (Test-Path -LiteralPath $root)) { throw "找不到影像目录：$root" }

$rows = Import-Csv -LiteralPath $csv -Encoding utf8
if ($Fun -gt 0) { $rows = $rows | Where-Object { [int]$_.'千字文序' -eq $Fun } }
$rows = @($rows)
if ($Max -gt 0) { $rows = @($rows | Select-Object -First $Max) }

if ($Force) {
    $todo = $rows
} else {
    $todo = @($rows | Where-Object {
        $p = Join-Path $root ($_.'相对路径' -replace '/', '\')
        -not ((Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -gt 1024))
    })
}

Write-Host ("待下载 {0} 幅（范围共 {1} 幅，并发 {2}）" -f $todo.Count, $rows.Count, $Throttle)
if ($todo.Count -eq 0) { Write-Host '全部已存在，无需下载。'; return }

if ($DryRun) {
    $todo | Select-Object -First ([Math]::Min(10, $todo.Count)) | ForEach-Object {
        "  第{0}函 {1} 第{2}幅 → {3}" -f $_.'千字文序', $_.'函', $_.'幅序', $_.'相对路径'
    }
    Write-Host '（-DryRun：只列出，不下载）'
    return
}

$URLBASE = 'https://sit-qingdaobwg.4dage.com'
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/160.0.0.0 Safari/537.36 Edg/160.0.0.0'
$progressLog = Join-Path $PSScriptRoot '_下载进度-qd.log'

Write-Host "进度日志：$progressLog"
$sw = [System.Diagnostics.Stopwatch]::StartNew()

$results = $todo | ForEach-Object -ThrottleLimit $Throttle -Parallel {
    $r = $_
    $root = $using:root
    $URLBASE = $using:URLBASE
    $ua = $using:ua
    $utf8 = $using:utf8
    $progressLog = $using:progressLog

    $rel = $r.'相对路径'
    $file = Join-Path $root ($rel -replace '/', '\')
    $dir = Split-Path -Path $file -Parent
    if (-not (Test-Path -LiteralPath $dir)) { $null = New-Item -ItemType Directory -Force -Path $dir }

    $url = $URLBASE + $r.thumb
    $tmp = $file + '.part'
    $ok = $false
    $len = 0
    for ($try = 1; $try -le 2 -and -not $ok; $try++) {
        $null = & curl.exe -s --max-time 300 -A $ua -o $tmp $url
        $len = if (Test-Path -LiteralPath $tmp) { (Get-Item -LiteralPath $tmp).Length } else { 0 }
        if ($len -gt 1024) {
            $fs = [IO.File]::OpenRead($tmp)
            $buf = New-Object byte[] 2
            $null = $fs.Read($buf, 0, 2)
            $fs.Close()
            if ($buf[0] -eq 0xFF -and $buf[1] -eq 0xD8) { $ok = $true }
        }
        if (-not $ok -and (Test-Path -LiteralPath $tmp)) { Remove-Item -LiteralPath $tmp -Force }
    }

    if ($ok) {
        Move-Item -LiteralPath $tmp -Destination $file -Force
        $res = [pscustomobject]@{ 千字文序 = $r.'千字文序'; 函 = $r.'函'; 幅序 = $r.'幅序'; 结果 = 'OK'; 大小 = $len; 相对路径 = $rel }
    } else {
        $res = [pscustomobject]@{ 千字文序 = $r.'千字文序'; 函 = $r.'函'; 幅序 = $r.'幅序'; 结果 = "失败(size=$len)"; 大小 = 0; 相对路径 = $rel }
    }

    try {
        [IO.File]::AppendAllText($progressLog, ("{0} {1} 第{2}幅 {3} {4}`r`n" -f $rel, $r.'函', $r.'幅序', $res.结果, $len), $utf8)
    } catch { }
    $res
}

$sw.Stop()
$ok  = @($results | Where-Object { $_.结果 -eq 'OK' })
$bad = @($results | Where-Object { $_.结果 -ne 'OK' })
$sum = ($ok | Measure-Object -Property 大小 -Sum).Sum

Write-Host ("完成 {0} 幅 / 失败 {1} 幅，合计 {2:N2} GB，用时 {3:N1} 分钟" -f $ok.Count, $bad.Count, ($sum / 1GB), $sw.Elapsed.TotalMinutes)
if ($bad.Count -gt 0) {
    $log = Join-Path $PSScriptRoot '_失败清单-qd.txt'
    $lines = @($bad | ForEach-Object { "第{0}函 {1} 第{2}幅 {3} → {4}" -f $_.'千字文序', $_.'函', $_.'幅序', $_.'结果', $_.'相对路径' })
    [IO.File]::AppendAllLines($log, [string[]]$lines, $utf8)
    Write-Host "失败明细见 $log"
    $bad | Select-Object -First 10 | Format-Table -AutoSize | Out-String | Write-Host
}
