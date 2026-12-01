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
$jsonFiles = Get-ChildItem -Path $root -Recurse -Force -File -Filter *.json |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' }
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
$mdFiles = Get-ChildItem -Path $root -Recurse -Force -File -Filter *.md |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' }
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

# 설치기(_agentkit) 쪽 허용 목록과 반드시 일치해야 하는 고정값들(계약, 임의로
# 늘리지 말 것) — 늘리려면 설치기 쪽 허용 목록도 같이 바꿔야 한다.
$ALLOWED_PACK_ENV = @('ELEVENLABS_API_KEY', 'COUPANG_ACCESS_KEY', 'COUPANG_SECRET_KEY')
$ALLOWED_WINGET = @('Gyan.FFmpeg')
$ID_TO_PLUGIN = @{
    basic    = 'ask-basic'
    video    = 'ask-video'
    shopping = 'ask-shopping-shorts'
    coupang  = 'ask-coupang-partners'
    web      = 'ask-web-design'
}

$defaultTrueCount = 0
foreach ($p in $packs) {
    if ($mpNames -notcontains $p.plugin) {
        Write-Fail "packs.json id '$($p.id)' 의 plugin '$($p.plugin)' 이 marketplace.json에 없음"
    }
    if ($ID_TO_PLUGIN.ContainsKey($p.id) -and $ID_TO_PLUGIN[$p.id] -ne $p.plugin) {
        Write-Fail "packs.json id '$($p.id)' 은 plugin '$($ID_TO_PLUGIN[$p.id])' 여야 하는데 '$($p.plugin)' 임"
    }
    if ($p.default -eq $true) {
        $defaultTrueCount++
        if ($p.plugin -ne 'ask-basic') {
            Write-Fail "packs.json: 'ask-basic'이 아닌 '$($p.plugin)'이 default:true 로 설정됨"
        }
    }
    foreach ($k in $p.requires_keys) {
        if (-not $k.env -or -not $k.label -or -not $k.how_to_get -or -not $k.url) {
            Write-Fail "packs.json '$($p.id)' 의 requires_keys 항목에 env/label/how_to_get/url 중 빠진 값이 있음"
        }
        if ($k.env -and $ALLOWED_PACK_ENV -notcontains $k.env) {
            Write-Fail "packs.json '$($p.id)' 의 requires_keys.env '$($k.env)' 가 허용 목록 밖임(설치기 allowlist와 불일치)"
        }
        if ($k.url -and $k.url -notmatch '^https://[^\s]+$') {
            Write-Fail "packs.json '$($p.id)' 의 requires_keys.url '$($k.url)' 이 순수 https URL이 아님(설명 문장이 섞여 있으면 안 됨)"
        }
    }
    foreach ($t in $p.external_tools) {
        if ($t.winget -and $ALLOWED_WINGET -notcontains $t.winget) {
            Write-Fail "packs.json '$($p.id)' 의 external_tools.winget '$($t.winget)' 이 허용 목록 밖임(설치기 allowlist와 불일치)"
        }
    }
}
if ($defaultTrueCount -ne 1) {
    Write-Fail "packs.json 에서 default:true 인 항목이 1개가 아니라 $defaultTrueCount 개"
}
Write-Pass "marketplace.json <-> plugins\ <-> packs.json 정합성 확인(+id/env/winget/url 고정값)"

# 4) SKILL.md frontmatter (name + description) + allowed-tools 범위 검사 ------
# allowed-tools 문법 참고(공식 문서 WebFetch로 확인, 2026-12-01):
#   Bash(ls *) 와 Bash(ls:*) 는 동일하다(":*"는 트레일링 와일드카드의 대체 표기일 뿐).
#   둘 다 아래 정규식에서 같이 잡는다([\s:]로 공백/콜론 모두 매치).
$skillFiles = Get-ChildItem -Path $root -Recurse -Force -File -Filter 'SKILL.md' |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' }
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

    # 범위 없는 Bash 허용(= 전체 셸 허용) 금지
    if ($frontmatter -match '(?m)^\s*-\s*["\x27]?Bash["\x27]?\s*$' -or
        $frontmatter -match '(?m)allowed-tools:\s*["\x27]?Bash["\x27]?\s*(,|$)' -or
        $frontmatter -match 'Bash\(\s*\*\s*\)') {
        Write-Fail "$($f.FullName) : allowed-tools에 범위 없는 Bash(또는 Bash(*)) 허용이 있음"
    }
    # rm / mv 사전 허용 금지(승인 절차를 건너뜀 — file-organizer도 포함, 이동은 매번 승인받아야 함)
    if ($frontmatter -match 'Bash\(\s*(rm|mv)\b[\s:]') {
        Write-Fail "$($f.FullName) : allowed-tools에 rm/mv 사전 허용이 있음"
    }
    # claude plugin 허용은 list / marketplace list 까지만
    if ($frontmatter -match 'Bash\(\s*claude\s+plugin\b[\s:]' -and
        -not (
            $frontmatter -match 'Bash\(\s*claude plugin list[\s:]' -or
            $frontmatter -match 'Bash\(\s*claude plugin marketplace list[\s:]'
        )) {
        Write-Fail "$($f.FullName) : allowed-tools의 'claude plugin' 허용 범위가 list/marketplace list를 넘어섬"
    }
    # git 허용은 log / status 까지만
    if ($frontmatter -match 'Bash\(\s*git\b[\s:]' -and
        -not (
            $frontmatter -match 'Bash\(\s*git log[\s:]' -or
            $frontmatter -match 'Bash\(\s*git status[\s:]'
        )) {
        Write-Fail "$($f.FullName) : allowed-tools의 'git' 허용 범위가 log/status를 넘어섬"
    }
    # Write 허용 + 작업 폴더 밖 경로 언급이 같이 있으면 의심(작업 폴더 밖 쓰기 패턴)
    if (($frontmatter -match '(?m)^\s*-\s*["\x27]?Write["\x27]?\s*$' -or
         $frontmatter -match 'allowed-tools:.*\bWrite\b') -and
        (Get-Content $f.FullName -Raw) -match 'LOCALAPPDATA|AgentStarterKit') {
        Write-Fail "$($f.FullName) : Write 허용 + 작업 폴더 밖 경로(LOCALAPPDATA/AgentStarterKit) 언급이 같이 있음"
    }

    # 본문(frontmatter 밖)에 실행 유도 파이프 금지 — curl/iwr를 bash/iex/irm으로 넘기는 패턴
    $body = ($lines[($endIdx + 1)..($lines.Count - 1)]) -join "`n"
    if ($body -match '(curl|Invoke-WebRequest|iwr)\b[^\n]*\|\s*(bash|sh|iex|irm|Invoke-Expression)\b') {
        Write-Fail "$($f.FullName) : 본문에 curl/Invoke-WebRequest 결과를 bash/iex/irm으로 실행하는 지시가 있음"
    }
    if ($body -match '\|\s*(iex|irm|Invoke-Expression)\b') {
        Write-Fail "$($f.FullName) : 본문에 결과를 iex/irm/Invoke-Expression으로 실행하는 지시가 있음"
    }
}
Write-Pass "SKILL.md $($skillFiles.Count)개 frontmatter + allowed-tools 범위 + 실행유도 문구 검사"

# 4.5) plugins\ 아래 실행 코드·훅·MCP 설정 금지 (tests\ 는 저장소 루트에 있어 범위 밖) ---
$forbiddenNames = @('hooks.json', '.mcp.json')
$forbiddenExt = @('.sh', '.ps1', '.cmd', '.bat', '.js', '.py')
$forbiddenFiles = Get-ChildItem -Path "$root\plugins" -Recurse -Force -File |
    Where-Object { $forbiddenNames -contains $_.Name -or $forbiddenExt -contains $_.Extension }
foreach ($f in $forbiddenFiles) {
    Write-Fail "$($f.FullName) : 팩에는 실행 파일·훅·MCP 설정을 둘 수 없음(공개 배포 정책)"
}
$forbiddenDirs = Get-ChildItem -Path "$root\plugins" -Recurse -Force -Directory -Filter 'hooks'
foreach ($d in $forbiddenDirs) {
    Write-Fail "$($d.FullName) : 팩에는 hooks\ 폴더를 둘 수 없음"
}
Write-Pass "plugins\ 아래 실행 코드/훅/MCP 설정 없음 확인"

# 5) 비밀값 / 개인정보 패턴 검사 ----------------------------------------------
# tests\ 폴더 자체는 제외한다 — 이 스크립트 안에 검사용 패턴 문자열이
# 리터럴로 들어있어 자기 자신을 오탐할 수 있기 때문이다.
$secretPatterns = @(
    @{ Name = 'Windows 사용자 경로(C:\Users\user)'; Regex = 'C:\\Users\\user\b' },
    @{ Name = '이메일 주소'; Regex = '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' },
    @{ Name = '한국 휴대폰 번호'; Regex = '01[0-9]-?\d{3,4}-?\d{4}' },
    @{ Name = 'OpenAI 스타일 키(sk-)'; Regex = 'sk-[A-Za-z0-9]{16,}' },
    @{ Name = '밑줄형 sk_ 스타일 키(ElevenLabs/Stripe 등)'; Regex = 'sk_[A-Za-z0-9]{16,}' },
    @{ Name = 'Google API 키'; Regex = 'AIza[A-Za-z0-9_\-]{20,}' },
    @{ Name = 'GitHub 토큰'; Regex = 'ghp_[A-Za-z0-9]{30,}' },
    @{ Name = 'Slack 토큰'; Regex = 'xox[baprs]-[A-Za-z0-9-]{10,}' },
    # \b(단어 경계)는 밑줄을 "단어 문자"로 취급해서 "KEY_<32자16진수>"처럼 밑줄 바로
    # 뒤에 붙은 토큰을 놓친다(2차 점검 10.1 지적) — 16진수 문자 자체를 기준으로
    # lookaround해서 밑줄이 앞에 붙어도 잡히게 한다.
    @{ Name = '32자 이상 16진수 토큰'; Regex = '(?<![0-9a-fA-F])[0-9a-fA-F]{32,}(?![0-9a-fA-F])' },
    @{ Name = '잭의 비공개 채널/프로젝트 실명'; Regex = '(베리쿰|파스티|문베어|moonbear|사람사이이야기|daily-econ-history|wild-issue|wild[-_]?sniper|wildeconforce-site|3am tapes|husbands\.day)' }
)
$scanFiles = Get-ChildItem -Path $root -Recurse -Force -File -Include *.md, *.json, *.ps1, *.sh |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' -and $_.FullName -notmatch '[\\/]tests[\\/]' }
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
