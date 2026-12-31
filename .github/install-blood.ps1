$ErrorActionPreference = 'Stop'
$version = (Select-String '^    toolchain: "([^"]+)"' package.blood).Matches[0].Groups[1].Value
$base = "https://github.com/anomalyco/blood/releases/download/v$version"
$archive = "blood-$version-windows-x86_64.zip"
Set-Location $env:RUNNER_TEMP
Invoke-WebRequest "$base/$archive" -OutFile $archive
Invoke-WebRequest "$base/SHA256SUMS.txt" -OutFile sums
$expected = (Select-String -SimpleMatch "  $archive" sums).Line.Split(' ')[0]
if ((Get-FileHash $archive -Algorithm SHA256).Hash -ne $expected) { throw 'Blood checksum mismatch' }
Expand-Archive $archive blood-bin
(Get-ChildItem blood-bin -Recurse -Filter blood.exe | Select-Object -First 1).DirectoryName >> $env:GITHUB_PATH
