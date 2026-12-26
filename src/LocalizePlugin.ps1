# Converts a "tagified" Starfield plugin (CreationKit.exe -TagifyPlugin) into a
# localized plugin, the format Bethesda ships: sets the Localized flag (0x80) in
# the TES4 header and replaces every "<ID=xxxxxxxx>text" string subrecord with
# its 4-byte string ID. The texts then come from Strings\<plugin>_<lang>.*STRINGS
# (built with CreationKit.exe -CompileTextExport and packed into the plugin BA2).
# It also converts the plugin to a Small Master (.esm), as the Creation Kit's
# File > Convert Active File to > Small Master does: ESM (0x1) and Small (0x100)
# flags plus an INCC subrecord (0) in the TES4 header. TagifyPlugin only works
# on an .esp, so the whole pipeline goes .esp -> tagged .esp -> localized .esm.
param(
  [Parameter(Mandatory)] [string]$InputPath,
  [Parameter(Mandatory)] [string]$OutputPath
)
$ErrorActionPreference = 'Stop'
$ascii = [Text.Encoding]::ASCII
$script:replaced = 0

function Read-Type([byte[]]$b, [int]$p) { $ascii.GetString($b, $p, 4) }

function Convert-Subrecords([byte[]]$b, [int]$start, [int]$end) {
  $ms = New-Object IO.MemoryStream
  $p = $start
  while ($p -lt $end) {
    $type = Read-Type $b $p
    if ($type -eq 'XXXX') {
      # Large subrecord: XXXX (size 4) holds the real size of the next one.
      $big = [BitConverter]::ToUInt32($b, $p + 6)
      $len = 10 + 6 + $big
      $ms.Write($b, $p, $len)
      $p += $len
      continue
    }
    $size = [BitConverter]::ToUInt16($b, $p + 4)
    $data = $p + 6
    $isTag = $size -ge 14 -and $ascii.GetString($b, $data, 4) -eq '<ID='
    if ($isTag) {
      $close = [Array]::IndexOf($b, [byte][char]'>', $data)
      $hex = $ascii.GetString($b, $data + 4, $close - $data - 4)
      $id = [Convert]::ToUInt32($hex, 16)
      $ms.Write($b, $p, 4)
      $ms.Write([BitConverter]::GetBytes([uint16]4), 0, 2)
      $ms.Write([BitConverter]::GetBytes([uint32]$id), 0, 4)
      $script:replaced++
    } else {
      $ms.Write($b, $p, 6 + $size)
    }
    $p += 6 + $size
  }
  return ,$ms.ToArray()
}

function Convert-Range([byte[]]$b, [int]$start, [int]$end) {
  $ms = New-Object IO.MemoryStream
  $p = $start
  while ($p -lt $end) {
    $type = Read-Type $b $p
    $size = [int][BitConverter]::ToUInt32($b, $p + 4)
    $header = New-Object byte[] 24
    [Array]::Copy($b, $p, $header, 0, 24)
    if ($type -eq 'GRUP') {
      # GRUP size includes its own 24-byte header.
      $inner = Convert-Range $b ($p + 24) ($p + $size)
      [Array]::Copy([BitConverter]::GetBytes([uint32](24 + $inner.Length)), 0, $header, 4, 4)
      $ms.Write($header, 0, 24); $ms.Write($inner, 0, $inner.Length)
      $p += $size
    } else {
      $flags = [BitConverter]::ToUInt32($b, $p + 8)
      if ($flags -band 0x40000) { throw "Compressed record $type at $p is not supported." }
      $data = Convert-Subrecords $b ($p + 24) ($p + 24 + $size)
      if ($type -eq 'TES4' -and $ascii.GetString($data).IndexOf('INCC') -lt 0) {
        $data = $data + [byte[]](0x49, 0x4E, 0x43, 0x43, 4, 0, 0, 0, 0, 0)
      }
      [Array]::Copy([BitConverter]::GetBytes([uint32]$data.Length), 0, $header, 4, 4)
      $ms.Write($header, 0, 24); $ms.Write($data, 0, $data.Length)
      $p += 24 + $size
    }
  }
  return ,$ms.ToArray()
}

$bytes = [IO.File]::ReadAllBytes($InputPath)
if ((Read-Type $bytes 0) -ne 'TES4') { throw "$InputPath is not a plugin." }
$out = Convert-Range $bytes 0 $bytes.Length
$flags = [BitConverter]::ToUInt32($out, 8) -bor 0x181
[Array]::Copy([BitConverter]::GetBytes([uint32]$flags), 0, $out, 8, 4)
[IO.File]::WriteAllBytes($OutputPath, $out)
"Localized $script:replaced strings: $InputPath -> $OutputPath ($($bytes.Length) -> $($out.Length) bytes)"
