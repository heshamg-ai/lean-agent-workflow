# Windows: runs setup.sh with the bash that comes with Git for Windows (not the one from WSL).
#   powershell -ExecutionPolicy Bypass -File setup.ps1 "C:\path\to\your project" [--update] [--guard] [--lane]
$git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $git) { Write-Host "Install Git for Windows first: https://git-scm.com/download/win"; exit 1 }
$dir = Split-Path $git.Source
$bash = $null
while ($dir) {
    $try = Join-Path $dir 'bin\bash.exe'
    if (Test-Path $try) { $bash = $try; break }
    $up = Split-Path $dir
    if ($up -eq $dir) { break }
    $dir = $up
}
if (-not $bash) { Write-Host "Git Bash was not found next to git. Open Git Bash and run: bash setup.sh <project folder>"; exit 1 }
# A path that ends in \ swallows the quote after it, or leaves one.
$clean = @($args | ForEach-Object { $a = "$_"; if ($a.Length -gt 3) { $a.TrimEnd('\', '"') } else { $a } })
& $bash (Join-Path $PSScriptRoot 'setup.sh') @clean
exit $LASTEXITCODE
