# check-packs.ps1 — wildeconforce-packs 자가검증 (PowerShell 5.1 호환)
# 확인 항목: marketplace.json <-> plugins/ <-> packs.json 정합성, SKILL.md
# frontmatter(name/description), 비밀값/개인정보 패턴, JSON 파싱, UTF-8(BOM 없음).
# ponytail: 외부 모듈 없이 표준 cmdlet + 정규식만 사용.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$failCount = 0

function Write-Fail([string]$Message) {
    Write-Host "FAIL: $Message" -ForegroundColor Red
    $script:failCount++
}
function Write-Pass([string]$Message) {
    Write-Host "OK: $Message" -ForegroundColor Green
}

function Test-Utf8NoBom([System.IO.FileInfo]$File) {
    $bytes = [System.IO.File]::ReadAllBytes($File.FullName)
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        Write-Fail "$($File.FullName) : UTF-8 BOM이 있습니다 (BOM 없이 저장해야 함)"
    }
}

# 1) JSON 전부 파싱 + BOM 없음 ------------------------------------------------
$jsonFiles = Get-ChildItem -Path $root -Recurse -File -Filter *.json |
    Where-Object { $_.FullName -notmatch '\\\.git\\' }
foreach ($f in $jsonFiles) {
    Test-Utf8NoBom $f
    try {
        $null = Get-Content $f.FullName -Raw | ConvertFrom-Json
    } catch {
        Write-Fail "$($f.FullName) : JSON 파싱 실패 - $($_.Exception.Message)"
    }
}
Write-Pass "JSON 파일 $($jsonFiles.Count)개 파싱 + BOM 검사"

# 2) Markdown BOM 없음 --------------------------------------------------------
$mdFiles = Get-ChildItem -Path $root -Recurse -File -Filter *.md |
    Where-Object { $_.FullName -notmatch '\\\.git\\' }
foreach ($f in $mdFiles) { Test-Utf8NoBom $f }
Write-Pass "Markdown 파일 $($mdFiles.Count)개 BOM 검사"

# 3) marketplace.json <-> plugins/ <-> packs.json 정합성 ---------------------
$marketplace = Get-Content "$root\.claude-plugin\marketplace.json" -Raw | ConvertFrom-Json
$packs = Get-Content "$root\packs.json" -Raw | ConvertFrom-Json

if ($marketplace.name -ne 'wildeconforce-packs') {
    Write-Fail "marketplace.json name이 'wildeconforce-packs'가 아니라 '$($marketplace.name)'"
}

$mpNames = @($marketplace.plugins | ForEach-Object { $_.name })

foreach ($name in $mpNames) {
    $pluginDir = Join-Path $root "plugins\$name"
    $manifestPath = Join-Path $pluginDir ".claude-plugin\plugin.json"
    if (-not (Test-Path $pluginDir)) {
        Write-Fail "marketplace.json이 '$name'을 참조하지만 plugins\$name 폴더가 없음"
        continue
    }
    if (-not (Test-Path $manifestPath)) {
        Write-Fail "plugins\$name\.claude-plugin\plugin.json 이 없음"
        continue
    }
    $manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json
    if ($manifest.name -ne $name) {
        Write-Fail "plugins\$name\.claude-plugin\plugin.json name이 '$($manifest.name)' (폴더/마켓플레이스 이름과 불일치)"
    }
}

$actualPluginDirs = Get-ChildItem -Path "$root\plugins" -Directory | ForEach-Object { $_.Name }
foreach ($d in $actualPluginDirs) {
    if ($mpNames -notcontains $d) {
        Write-Fail "plugins\$d 폴더가 있지만 marketplace.json에 등록돼 있지 않음"
    }
}

$defaultTrueCount = 0
foreach ($p in $packs) {
    if ($mpNames -notcontains $p.plugin) {
        Write-Fail "packs.json id '$($p.id)' 의 plugin '$($p.plugin)' 이 marketplace.json에 없음"
    }
    if ($p.default -eq $true) {
        $defaultTrueCount++
        if ($p.plugin -ne 'ask-basic') {
            Write-Fail "packs.json: 'ask-basic'이 아닌 '$($p.plugin)'이 default:true 로 설정됨"
        }
    }
    foreach ($k in $p.requires_keys) {
        if (-not $k.env -or -not $k.label -or -not $k.how_to_get) {
            Write-Fail "packs.json '$($p.id)' 의 requires_keys 항목에 env/label/how_to_get 중 빠진 값이 있음"
        }
    }
}
if ($defaultTrueCount -ne 1) {
    Write-Fail "packs.json 에서 default:true 인 항목이 1개가 아니라 $defaultTrueCount 개"
}
Write-Pass "marketplace.json <-> plugins\ <-> packs.json 정합성 확인"

# 4) SKILL.md frontmatter (name + description) -------------------------------
$skillFiles = Get-ChildItem -Path $root -Recurse -File -Filter 'SKILL.md' |
    Where-Object { $_.FullName -notmatch '\\\.git\\' }
foreach ($f in $skillFiles) {
    $lines = Get-Content $f.FullName
    if ($lines.Count -lt 2 -or $lines[0] -ne '---') {
        Write-Fail "$($f.FullName) : YAML frontmatter(---)로 시작하지 않음"
        continue
    }
    $endIdx = -1
    for ($i = 1; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -eq '---') { $endIdx = $i; break }
    }
    if ($endIdx -lt 1) {
        Write-Fail "$($f.FullName) : frontmatter가 닫히지 않음"
        continue
    }
    $frontmatter = ($lines[1..($endIdx - 1)]) -join "`n"
    if ($frontmatter -notmatch '(?m)^name:\s*\S+') {
        Write-Fail "$($f.FullName) : frontmatter에 name: 없음"
    }
    if ($frontmatter -notmatch '(?m)^description:\s*\S+') {
        Write-Fail "$($f.FullName) : frontmatter에 description: 없음"
    }
}
Write-Pass "SKILL.md $($skillFiles.Count)개 frontmatter 검사"

# 5) 비밀값 / 개인정보 패턴 검사 ----------------------------------------------
# tests\ 폴더 자체는 제외한다 — 이 스크립트 안에 검사용 패턴 문자열이
# 리터럴로 들어있어 자기 자신을 오탐할 수 있기 때문이다.
$secretPatterns = @(
    @{ Name = 'Windows 사용자 경로(C:\Users\user)'; Regex = 'C:\\Users\\user\b' },
    @{ Name = '이메일 주소'; Regex = '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' },
    @{ Name = '한국 휴대폰 번호'; Regex = '01[0-9]-?\d{3,4}-?\d{4}' },
    @{ Name = 'OpenAI 스타일 키'; Regex = 'sk-[A-Za-z0-9]{16,}' },
    @{ Name = 'Google API 키'; Regex = 'AIza[A-Za-z0-9_\-]{20,}' },
    @{ Name = 'GitHub 토큰'; Regex = 'ghp_[A-Za-z0-9]{30,}' },
    @{ Name = 'Slack 토큰'; Regex = 'xox[baprs]-[A-Za-z0-9-]{10,}' },
    @{ Name = '32자 이상 16진수 토큰'; Regex = '\b[0-9a-fA-F]{32,}\b' },
    @{ Name = '잭의 비공개 채널/프로젝트 실명'; Regex = '(베리쿰|파스티|문베어|moonbear|사람사이이야기|daily-econ-history|wild-issue|wild[-_]?sniper|wildeconforce-site|3am tapes|husbands\.day)' }
)
$scanFiles = Get-ChildItem -Path $root -Recurse -File -Include *.md, *.json, *.ps1, *.sh |
    Where-Object { $_.FullName -notmatch '\\\.git\\' -and $_.FullName -notmatch '\\tests\\' }
foreach ($f in $scanFiles) {
    $text = Get-Content $f.FullName -Raw
    foreach ($pattern in $secretPatterns) {
        $m = [regex]::Match($text, $pattern.Regex)
        if ($m.Success) {
            Write-Fail "$($f.FullName) : 의심 패턴 '$($pattern.Name)' 발견 - $($m.Value)"
        }
    }
}
Write-Pass "비밀값/개인정보 패턴 검사 ($($scanFiles.Count)개 파일, tests\ 제외)"

# 결과 ------------------------------------------------------------------------
Write-Host ""
if ($failCount -gt 0) {
    Write-Host "$failCount 건 실패" -ForegroundColor Red
    exit 1
} else {
    Write-Host "전부 통과" -ForegroundColor Green
    exit 0
}
