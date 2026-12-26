# Builds the localized plugin and its string tables, with no Creation Kit window:
#   1. Takes the plugin: Data\<plugin>.esp when it has no string tags (just saved
#      in the Creation Kit; it is copied to esp\), otherwise esp\<plugin>.esp.
#   2. CreationKit.exe -TagifyPlugin and -ExportText (English texts).
#   3. Writes one text export per language: English as exported, the others
#      translated with loc\<lang>.txt (English<TAB>translation, keyed by the
#      English text, so string IDs may change freely).
#   4. CreationKit.exe -CompileTextExport per language -> output\Strings.
#   5. LocalizePlugin.ps1: tagged .esp -> localized Small Master output\<plugin>.esm.
#   6. Puts the untagged esp\<plugin>.esp back in Data, ready for the Creation Kit.
# Then run Pack.cmd to build the BA2 archives.
param(
  [string]$GameDir = 'C:\Program Files (x86)\Steam\steamapps\common\Starfield',
  [string]$Plugin = 'FastTravelRestrictions'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$data = Join-Path $GameDir 'Data'
$ck = Join-Path $GameDir 'CreationKit.exe'
$esp = "$Plugin.esp"
$dataEsp = Join-Path $data $esp
$repoEsp = Join-Path $root "esp\$esp"
$outDir = Join-Path $root 'output'
$stringsOut = Join-Path $outDir 'Strings'
$exportDir = Join-Path $GameDir "TextExport\$esp"
$utf8 = New-Object Text.UTF8Encoding($false)

function Test-Tagged([string]$path) {
  [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($path)).Contains('<ID=')
}

function Invoke-CK([string]$arguments) {
  Write-Host "  CreationKit.exe $arguments"
  $p = Start-Process -FilePath $ck -ArgumentList $arguments -WorkingDirectory $GameDir -Wait -PassThru
  if ($p.ExitCode -ne 0) { throw "CreationKit.exe $arguments failed (exit code $($p.ExitCode))." }
}

if (Get-Process CreationKit, Starfield -ErrorAction SilentlyContinue) {
  throw 'Close the Creation Kit and the game first.'
}

Write-Host '[1/6] Plugin'
if ((Test-Path $dataEsp) -and -not (Test-Tagged $dataEsp)) {
  Copy-Item $dataEsp $repoEsp -Force
  Write-Host "  Data\$esp -> esp\$esp"
} else {
  Copy-Item $repoEsp $dataEsp -Force
  Write-Host "  esp\$esp -> Data\$esp"
}

Write-Host '[2/6] Tagify and export'
Invoke-CK "-TagifyPlugin:$esp"
if (-not (Test-Tagged $dataEsp)) { throw 'TagifyPlugin did not tag the plugin.' }
if (Test-Path $exportDir) { Remove-Item $exportDir -Recurse -Force }
Invoke-CK "-ExportText:$esp"
$exportFile = Join-Path $exportDir 'TextExport.txt'
if (-not (Test-Path $exportFile)) { throw "ExportText did not create $exportFile." }
$enLines = [IO.File]::ReadAllLines($exportFile, $utf8) | Where-Object { $_ -ne '' }
$enMsgs = @(Get-ChildItem (Join-Path $exportDir 'Messages') -File -ErrorAction SilentlyContinue)

Write-Host '[3/6] Text exports'
$langs = @('en') + @(Get-ChildItem (Join-Path $root 'loc') -Filter '*.txt' | ForEach-Object { $_.BaseName })
foreach ($lang in $langs) {
  $map = @{}
  if ($lang -ne 'en') {
    foreach ($line in [IO.File]::ReadAllLines((Join-Path $root "loc\$lang.txt"), $utf8)) {
      if ($line -match '^\s*(#|$)') { continue }
      $pair = $line -split "`t", 2
      if ($pair.Count -ne 2) { throw "loc\$lang.txt: no tab in line: $line" }
      $map[$pair[0]] = $pair[1]
    }
  }
  $translate = {
    param([string]$text)
    # Trailing spaces, tabs or line breaks typed by mistake in the Creation Kit.
    $text = $text -replace '(\[TAB\]|\[CRLF\]|\s)+$', ''
    if ($lang -eq 'en') { return $text }
    if (-not $map.ContainsKey($text)) { throw "loc\$lang.txt: missing translation for: $text" }
    return $map[$text]
  }
  $dir = Join-Path $GameDir "TextExport\FTR_$lang"
  if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
  New-Item -ItemType Directory -Force "$dir\Messages", "$dir\Books" | Out-Null
  $out = foreach ($line in $enLines) {
    $cols = $line -split "`t"
    $cols[5] = & $translate $cols[5]
    $cols -join "`t"
  }
  [IO.File]::WriteAllText("$dir\TextExport.txt", (($out -join "`n") + "`n"), $utf8)
  foreach ($f in $enMsgs) {
    # Message files hold real line breaks; loc\<lang>.txt writes them as [CRLF].
    # Trailing line breaks are kept (bottom margin in the Help menu).
    $text = [IO.File]::ReadAllText($f.FullName, $utf8) -replace "`r?`n", '[CRLF]'
    $trail = [regex]::Match($text, '(\[CRLF\]|\s)+$').Value
    $text = ((& $translate $text) + $trail) -replace '\[CRLF\]', "`r`n"
    [IO.File]::WriteAllText("$dir\Messages\$($f.Name)", $text, $utf8)
  }
  Write-Host "  $lang"
}

Write-Host '[4/6] String tables'
$dataStrings = Join-Path $data 'STRINGS'
Get-ChildItem $dataStrings -Filter "${Plugin}_*" -ErrorAction SilentlyContinue | Remove-Item -Force
if (Test-Path $stringsOut) { Remove-Item $stringsOut -Recurse -Force }
New-Item -ItemType Directory -Force $stringsOut | Out-Null
foreach ($lang in $langs) {
  # The CK rejects paths with spaces: the folder is passed relative to the game folder.
  Invoke-CK "-CompileTextExport:$esp $lang TextExport\FTR_$lang"
  foreach ($ext in 'STRINGS', 'DLSTRINGS', 'ILSTRINGS') {
    $file = Join-Path $dataStrings "${Plugin}_$lang.$ext"
    if (-not (Test-Path $file)) { throw "CompileTextExport did not create $file." }
    Move-Item $file $stringsOut -Force
  }
}

Write-Host '[5/6] Localized plugin'
Copy-Item $dataEsp (Join-Path $outDir "${Plugin}_tagged.esp") -Force
& (Join-Path $PSScriptRoot 'LocalizePlugin.ps1') -InputPath $dataEsp -OutputPath (Join-Path $outDir "$Plugin.esm")

Write-Host '[6/6] Restore untagged plugin in Data'
Copy-Item $repoEsp $dataEsp -Force

Write-Host "Done: output\$Plugin.esm and output\Strings ($($langs -join ', ')). Run Pack.cmd next."
