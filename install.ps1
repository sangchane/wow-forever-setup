$ErrorActionPreference = "Stop"
$roots = @()
foreach ($key in "HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft", "HKLM:\SOFTWARE\Blizzard Entertainment\World of Warcraft") {
    $found = (Get-ItemProperty -Path $key -ErrorAction SilentlyContinue).InstallPath
    if ($found) { $roots += $found; $roots += (Split-Path -Parent $found.TrimEnd("\")) }
}
foreach ($drive in "C", "D", "E", "F") { foreach ($dir in "Program Files (x86)", "Program Files", "Games", "") { $roots += (($drive + ":\" + $dir).TrimEnd("\") + "\World of Warcraft") } }
$game = $roots | ForEach-Object { "$_\_forever_" } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
while (-not $game) {
    $typed = (Read-Host "World of Warcraft 폴더 안의 _forever_ 폴더 경로를 붙여 넣으세요").Trim('" ')
    if ($typed -and (Split-Path -Leaf $typed) -eq "_forever_" -and (Test-Path -LiteralPath $typed)) { $game = $typed } else { Write-Host "그런 폴더가 없습니다." }
}
Write-Host "설치할 곳: $game"
if (Get-Process | Where-Object { $_.ProcessName -like "Wow*" }) { Write-Host "게임을 끄고 다시 하세요."; exit 1 }
$here = "$env:TEMP\wow-forever-setup"
New-Item -ItemType Directory -Force -Path $here | Out-Null
[IO.File]::WriteAllText("$here\scale.txt", "SET uiScale `"0.75`"`r`nSET useUiScale `"1`"`r`n")
Write-Host "586MB 를 받는 중입니다."
& "$env:SystemRoot\System32\curl.exe" -L --fail --retry 3 -o "$here\setup.bin" "https://github.com/sangchane/wow-forever-setup/releases/download/setup/setup.bin"
if ($LASTEXITCODE -ne 0) { Write-Host "받지 못했습니다. 인터넷을 확인하고 다시 여세요."; exit 1 }
if ((Get-FileHash -LiteralPath "$here\setup.bin" -Algorithm SHA256).Hash -ne "13f5db482b9ee50538d05ce125556a7776938b6a36e099eb872609902b33d6ce") { Write-Host "받은 파일이 온전하지 않습니다. 5분 뒤에 다시 여세요."; exit 1 }
while ($true) {
    $pw = $env:WOW_SETUP_PW
    if (-not $pw) { $pw = (Read-Host "비밀번호").Trim() }
    if (-not $pw) { continue }
    $in = [IO.File]::OpenRead("$here\setup.bin")
    $head = New-Object byte[] 16
    [void]$in.Read($head, 0, 16)
    $kdf = [Security.Cryptography.Rfc2898DeriveBytes]::new([Text.Encoding]::UTF8.GetBytes($pw), [byte[]]$head[8..15], 600000, [Security.Cryptography.HashAlgorithmName]::SHA256)
    $key = $kdf.GetBytes(32); $iv = $kdf.GetBytes(16)
    $open = [Security.Cryptography.CryptoStream]::new($in, [Security.Cryptography.Aes]::Create().CreateDecryptor($key, $iv), [Security.Cryptography.CryptoStreamMode]::Read)
    $b1 = $open.ReadByte(); $b2 = $open.ReadByte()
    if ($b1 -eq 0x1f -and $b2 -eq 0x8b) { break }
    $in.Dispose()
    Write-Host "비밀번호가 다릅니다."
    if ($env:WOW_SETUP_PW) { exit 1 }
}
Write-Host "잠금을 푸는 중입니다."
$out = [IO.File]::Create("$here\setup.tgz")
$out.WriteByte($b1); $out.WriteByte($b2)
$open.CopyTo($out)
$out.Dispose(); $in.Dispose()
$old = "$game\before-" + (Get-Date -Format "yyyyMMdd-HHmmss")
New-Item -ItemType Directory -Force -Path $old, "$game\Interface", "$game\WTF" | Out-Null
Copy-Item -LiteralPath "$game\WTF" -Destination "$old\WTF" -Recurse
if (Test-Path -LiteralPath "$game\Interface\AddOns") { Move-Item -LiteralPath "$game\Interface\AddOns" -Destination "$old\AddOns" }
Write-Host "푸는 중입니다. 몇 분 걸릴 수 있습니다."
& "$env:SystemRoot\System32\tar.exe" -xzf "$here\setup.tgz" -C "$game"
$failed = $LASTEXITCODE
Remove-Item -LiteralPath "$here\setup.bin", "$here\setup.tgz" -Force
if ($failed -ne 0) {
    if (Test-Path -LiteralPath "$game\Interface\AddOns") { Move-Item -LiteralPath "$game\Interface\AddOns" -Destination "$old\AddOns-broken" }
    if (Test-Path -LiteralPath "$old\AddOns") { Move-Item -LiteralPath "$old\AddOns" -Destination "$game\Interface\AddOns" }
    Write-Host "풀지 못해 애드온을 되돌렸습니다. 앞의 설정: $old"; exit 1
}
$conf = "$game\WTF\Config.wtf"
$lines = @()
if (Test-Path -LiteralPath $conf) { $lines = @([IO.File]::ReadAllLines($conf) | Where-Object { $_ -notmatch "^SET (useUiScale|uiScale) " }) }
$lines += [IO.File]::ReadAllLines("$here\scale.txt")
[IO.File]::WriteAllLines($conf, [string[]]$lines)
Write-Host "됐습니다. 앞에 있던 것: $old"
