# Văn phòng AI 3D – server Tổng quản (chạy bằng PowerShell có sẵn trên Windows, không cần cài gì)
# Mở: bấm đúp "MO VAN PHONG.bat" rồi vào http://localhost:8787
param([switch]$KhongMo)
$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$Port = 8787
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.Net.Http
$Http = New-Object System.Net.Http.HttpClient
$Http.Timeout = [TimeSpan]::FromMinutes(10)
$Utf8 = New-Object System.Text.UTF8Encoding($false)

# ---------- đọc khoá trong .env (bạn tự dán, không gửi đi đâu khác) ----------
function Read-Env {
  $cfg = @{
    CLAUDE_MODEL = 'claude-opus-5-5'
    OPENAI_MODEL = 'gpt-5'
    GEMINI_MODEL = 'gemini-2.5-flash'
  }
  $f = Join-Path $Root '.env'
  if (Test-Path $f) {
    foreach ($line in [IO.File]::ReadAllLines($f, $Utf8)) {
      $l = $line.Trim()
      if (-not $l -or $l.StartsWith('#') -or -not $l.Contains('=')) { continue }
      $i = $l.IndexOf('=')
      $k = $l.Substring(0, $i).Trim(); $v = $l.Substring($i + 1).Trim().Trim('"')
      if ($v) { $cfg[$k] = $v }
    }
  }
  return $cfg
}

function Send-Json($url, $headers, $body) {
  $req = New-Object System.Net.Http.HttpRequestMessage([System.Net.Http.HttpMethod]::Post, $url)
  foreach ($k in $headers.Keys) { [void]$req.Headers.TryAddWithoutValidation($k, $headers[$k]) }
  $json = $body | ConvertTo-Json -Depth 20 -Compress
  $req.Content = New-Object System.Net.Http.StringContent($json, $Utf8, 'application/json')
  $res = $Http.SendAsync($req).GetAwaiter().GetResult()
  $bytes = $res.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
  $text = $Utf8.GetString($bytes)
  if (-not $res.IsSuccessStatusCode) {
    $msg = $text
    try { $e = $text | ConvertFrom-Json; if ($e.error.message) { $msg = $e.error.message } } catch {}
    $code = [int]$res.StatusCode
    $hint = switch ($code) {
      400 { if ($msg -match 'key') { 'Khoá API sai. ' } else { '' } }
      401 { 'Khoá API sai hoặc đã bị xoá. ' }
      403 { 'Khoá không có quyền dùng bộ não này. ' }
      404 { 'Tên bộ não (MODEL) trong .env không đúng. ' }
      429 { 'Hết hạn mức hoặc hết tiền trong tài khoản API. ' }
      default { '' }
    }
    throw "$($hint)Lỗi $($code): $msg"
  }
  return ($text | ConvertFrom-Json)
}

# ---------- 3 bộ não ----------
function Ask-Claude($cfg, $system, $prompt) {
  $h = @{
    'x-api-key' = $cfg.ANTHROPIC_API_KEY
    'anthropic-version' = '2026-10-21'
    'anthropic-beta' = 'server-side-fallback-2026-07-01'
  }
  $b = @{
    model = $cfg.CLAUDE_MODEL
    max_tokens = 16000
    system = $system
    fallbacks = 'default'
    output_config = @{ effort = 'medium' }
    messages = @(@{ role = 'user'; content = $prompt })
  }
  $r = Send-Json 'https://api.anthropic.com/v1/messages' $h $b
  if ($r.stop_reason -eq 'refusal') { throw 'Claude từ chối việc này. Bạn đổi cách giao việc nhé.' }
  return (($r.content | Where-Object { $_.type -eq 'text' } | ForEach-Object { $_.text }) -join "`n").Trim()
}

# Không có khoá API: dùng Claude Code đã đăng nhập bằng tài khoản Claude hằng tháng
$ClaudeExe = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
if (-not (Test-Path $ClaudeExe)) { $c = Get-Command claude -ErrorAction SilentlyContinue; if ($c) { $ClaudeExe = $c.Source } }
$script:CliOk = $null; $script:CliLuc = [datetime]::MinValue
function Test-ClaudeCli {
  if (-not (Test-Path $ClaudeExe)) { return $false }
  if ($script:CliOk -and ((Get-Date) - $script:CliLuc).TotalMinutes -lt 10) { return $true }
  try {
    $j = (& $ClaudeExe auth status 2>$null | Out-String) | ConvertFrom-Json
    $script:CliOk = [bool]$j.loggedIn
  } catch { $script:CliOk = $false }
  $script:CliLuc = Get-Date
  return $script:CliOk
}
function Ask-ClaudeCli($system, $prompt) {
  $q = { param($s) '"' + ($s -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"' }
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $ClaudeExe
  $psi.Arguments = '-p --output-format text --no-session-persistence --restricted --strict-mcp-config --tools "" --system-prompt ' + (& $q $system)
  $psi.UseShellExecute = $false
  $psi.RedirectStandardInput = $true
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.StandardOutputEncoding = $Utf8
  $psi.StandardErrorEncoding = $Utf8
  $psi.CreateNoWindow = $true
  $psi.WorkingDirectory = $env:TEMP
  $p = [System.Diagnostics.Process]::Start($psi)
  $errTask = $p.StandardError.ReadToEndAsync()
  $b = $Utf8.GetBytes($prompt)
  $p.StandardInput.BaseStream.Write($b, 0, $b.Length)
  $p.StandardInput.Close()
  $out = $p.StandardOutput.ReadToEnd()
  $p.WaitForExit()
  if ($p.ExitCode -ne 0) {
    $e = ($out + ' ' + $errTask.Result).Trim()
    if ($e -match 'log ?in') { $script:CliOk = $false; throw 'Claude chưa đăng nhập. Chạy "claude auth login" rồi bấm Authorize.' }
    throw "Claude lỗi: $e"
  }
  return $out.Trim()
}

function Ask-OpenAI($cfg, $system, $prompt) {
  $h = @{ 'Authorization' = "Bearer $($cfg.OPENAI_API_KEY)" }
  $b = @{
    model = $cfg.OPENAI_MODEL
    messages = @(@{ role = 'system'; content = $system }, @{ role = 'user'; content = $prompt })
  }
  $r = Send-Json 'https://api.openai.com/v1/chat/completions' $h $b
  return ([string]$r.choices[0].message.content).Trim()
}

function Ask-Gemini($cfg, $system, $prompt) {
  $h = @{ 'x-goog-api-key' = $cfg.GEMINI_API_KEY }
  $b = @{
    systemInstruction = @{ parts = @(@{ text = $system }) }
    contents = @(@{ role = 'user'; parts = @(@{ text = $prompt }) })
  }
  $r = Send-Json "https://generativelanguage.googleapis.com/v1beta/models/$($cfg.GEMINI_MODEL):generateContent" $h $b
  return (($r.candidates[0].content.parts | ForEach-Object { $_.text }) -join "`n").Trim()
}

function Get-Brains($cfg) {
  $o = [ordered]@{}
  if ($cfg.ANTHROPIC_API_KEY) { $o.claude = 'Claude' }
  elseif (Test-ClaudeCli) { $o.claude = 'Claude (tài khoản)' }
  if ($cfg.OPENAI_API_KEY) { $o.openai = 'ChatGPT' }
  if ($cfg.GEMINI_API_KEY) { $o.gemini = 'Gemini' }
  return $o
}

# Phòng ghi "ChatGPT" thì dùng ChatGPT, ghi "Gemini" thì dùng Gemini, còn lại dùng Claude.
# Thiếu khoá bộ não đó thì mượn bộ não khác đang có.
function Ask-Brain($cfg, $aiText, $system, $prompt) {
  $brains = Get-Brains $cfg
  if ($brains.Count -eq 0) { throw 'Chưa có khoá AI nào. Bạn mở file .env và dán khoá vào.' }
  $want = 'claude'
  if ($aiText -match 'chatgpt|openai|gpt') { $want = 'openai' }
  elseif ($aiText -match 'gemini') { $want = 'gemini' }
  $order = @($want) + @('claude', 'openai', 'gemini' | Where-Object { $_ -ne $want })
  $use = $order | Where-Object { $brains.Contains($_) } | Select-Object -First 1
  $text = switch ($use) {
    'claude' { if ($cfg.ANTHROPIC_API_KEY) { Ask-Claude $cfg $system $prompt } else { Ask-ClaudeCli $system $prompt } }
    'openai' { Ask-OpenAI $cfg $system $prompt }
    'gemini' { Ask-Gemini $cfg $system $prompt }
  }
  return @{ text = $text; nao = $brains[$use]; muon = ($use -ne $want) }
}

# ---------- việc của Tổng quản và nhân viên ----------
function Invoke-TongQuan($cfg, $d) {
  $ds = for ($i = 0; $i -lt $d.phongs.Count; $i++) { "$i. $($d.phongs[$i].ten): $($d.phongs[$i].viec)" }
  $system = 'Bạn là Tổng quản AI của văn phòng. Đọc việc bạn giao và chọn MỘT phòng hợp nhất. Chỉ trả lời đúng một số thứ tự phòng, không viết gì thêm.'
  $prompt = "Các phòng:`n$($ds -join "`n")`n`nViệc bạn giao: $($d.viec)"
  $r = Ask-Brain $cfg 'claude' $system $prompt
  $m = [regex]::Match($r.text, '\d+')
  $pi = if ($m.Success) { [int]$m.Value } else { -1 }
  if ($pi -lt 0 -or $pi -ge $d.phongs.Count) { $pi = -1 }
  return @{ pi = $pi; nao = $r.nao }
}

function Invoke-Lam($cfg, $d) {
  $system = @"
Bạn là $($d.nv), nhân viên $($d.phong) trong một văn phòng AI làm nội dung mạng xã hội.
Gọi người giao việc là "anh/chị", xưng "em". Trả lời bằng tiếng Việt, rõ ràng, dùng được ngay.
Các bước quen thuộc của phòng: $($d.buoc -join ' → ').
Làm phần việc bằng chữ thật đầy đủ: kịch bản, lời thoại, caption, câu lệnh tạo ảnh hoặc quay video, kế hoạch, báo cáo.
Việc cần thao tác bên ngoài (đăng bài, quay Flow, nhắn khách) thì em KHÔNG tự làm: soạn sẵn mọi thứ rồi ghi rõ bạn cần bấm gì.
Không bịa số liệu. Thiếu dữ liệu thì nói rõ cần bạn đưa gì.
"@
  $r = Ask-Brain $cfg $d.ai $system $d.viec
  # lưu kết quả ra file để bạn xem lại
  $dir = Join-Path $Root 'ket-qua'
  if (-not (Test-Path $dir)) { [void](New-Item -ItemType Directory $dir) }
  $safe = ($d.viec -replace '[\\/:*?"<>|\r\n]', ' ')
  if ($safe.Length -gt 50) { $safe = $safe.Substring(0, 50) }
  $file = Join-Path $dir ("{0:yyyy-MM-dd HHmm} {1}.md" -f (Get-Date), $safe.Trim())
  $md = "# $($d.viec)`n`n$($d.nv) – $($d.phong) · bộ não: $($r.nao)`n`n$($r.text)`n"
  [IO.File]::WriteAllText($file, $md, $Utf8)
  return @{ kq = $r.text; nao = $r.nao; muon = $r.muon; file = $file }
}

# ---------- máy chủ web chỉ cho máy này ----------
function Write-Out($ctx, $code, $type, [string]$text) {
  $b = $Utf8.GetBytes($text)
  $ctx.Response.StatusCode = $code
  $ctx.Response.ContentType = $type
  $ctx.Response.Headers['Cache-Control'] = 'no-store'
  $ctx.Response.OutputStream.Write($b, 0, $b.Length)
  $ctx.Response.Close()
}

$L = New-Object System.Net.HttpListener
$L.Prefixes.Add("http://localhost:$Port/")
$L.Start()
Write-Host ''
Write-Host "  VĂN PHÒNG AI 3D đang chạy: http://localhost:$Port" -ForegroundColor Green
$b0 = Get-Brains (Read-Env)
if ($b0.Count) { Write-Host "  Bộ não đã nối: $($b0.Values -join ', ')" } else { Write-Host '  Chưa có khoá AI nào: mở file .env để dán khoá.' -ForegroundColor Yellow }
Write-Host '  Đóng cửa sổ này là tắt văn phòng.'
Write-Host ''
if (-not $KhongMo) { Start-Process "http://localhost:$Port" }

while ($L.IsListening) {
  $ctx = $L.GetContext()
  $path = $ctx.Request.Url.AbsolutePath
  try {
    if ($ctx.Request.HttpMethod -eq 'GET' -and ($path -eq '/' -or $path -eq '/index.html')) {
      Write-Out $ctx 200 'text/html; charset=utf-8' ([IO.File]::ReadAllText((Join-Path $Root 'index.html'), $Utf8))
      continue
    }
    if ($ctx.Request.HttpMethod -eq 'GET' -and $path -eq '/api/trangthai') {
      $cfg = Read-Env
      Write-Out $ctx 200 'application/json; charset=utf-8' (@{ ok = $true; nao = @((Get-Brains $cfg).Values) } | ConvertTo-Json -Compress)
      continue
    }
    if ($ctx.Request.HttpMethod -eq 'POST' -and $path -like '/api/*') {
      # chặn trang web lạ gọi lén: phải có header riêng của văn phòng
      if ($ctx.Request.Headers['X-VP'] -ne '1') { Write-Out $ctx 403 'text/plain; charset=utf-8' 'Không cho phép'; continue }
      $sr = New-Object IO.StreamReader($ctx.Request.InputStream, $Utf8)
      $d = $sr.ReadToEnd() | ConvertFrom-Json
      $cfg = Read-Env
      $t0 = Get-Date
      $out = switch ($path) {
        '/api/tongquan' { Invoke-TongQuan $cfg $d }
        '/api/lam' { Invoke-Lam $cfg $d }
        default { $null }
      }
      if ($null -eq $out) { Write-Out $ctx 404 'text/plain; charset=utf-8' 'Không có'; continue }
      Write-Host ("  {0:HH:mm} {1} xong sau {2:n0} giây" -f (Get-Date), $path, ((Get-Date) - $t0).TotalSeconds)
      Write-Out $ctx 200 'application/json; charset=utf-8' ($out | ConvertTo-Json -Compress -Depth 5)
      continue
    }
    Write-Out $ctx 404 'text/plain; charset=utf-8' 'Không có'
  } catch {
    $m = $_.Exception.Message
    Write-Host "  Lỗi: $m" -ForegroundColor Red
    try { Write-Out $ctx 500 'application/json; charset=utf-8' (@{ loi = $m } | ConvertTo-Json -Compress) } catch {}
  }
}
