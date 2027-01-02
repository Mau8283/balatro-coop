@echo off
setlocal
title Balatro Coop - Add to Steam
cd /d "%~dp0"
call "%~dp0Play COOP.cmd" --check
if errorlevel 1 exit /b 1
set "COOP_DIR=%~dp0"
set "COOP_SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:COOP_SELF); iex $t.Substring($t.LastIndexOf('#BEGIN#')+7)"
set "RESULT=%errorlevel%"
if not defined COOP_TEST pause
exit /b %RESULT%
#BEGIN#
# Adds "Balatro Coop" to the Steam library of the account in use, as a non-Steam game.
# The other shortcuts are kept as they are and a copy of the file is saved first.
$ErrorActionPreference='Stop'
function Say($en,$es) { Write-Host ''; Write-Host $en; Write-Host $es }
function Fail($en,$es) { Say $en $es; Write-Host ''; exit 1 }
$dir=$env:COOP_DIR.TrimEnd('\')
$exe="$dir\Play COOP.cmd"
$art="$dir\Mods\BalatroCoop\steam"
$name='Balatro Coop'
$test=$env:COOP_TEST
$lat=[Text.Encoding]::GetEncoding(28591)
$utf=New-Object Text.UTF8Encoding($false)

$steam=$test
if (-not $steam) { $steam=(Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath }
if (-not $steam -or -not (Test-Path -LiteralPath "$steam\userdata")) { Fail 'Steam was not found on this PC.' 'No se ha encontrado Steam en este PC.' }
$steam=$steam.Replace('/','\')

# the account in use, or else the last one that signed in
$user=0
if (-not $test) { $user=[int64](Get-ItemProperty 'HKCU:\Software\Valve\Steam\ActiveProcess' -ErrorAction SilentlyContinue).ActiveUser }
if ($user -le 0 -and (Test-Path -LiteralPath "$steam\config\loginusers.vdf")) {
  $text=[IO.File]::ReadAllText("$steam\config\loginusers.vdf")
  foreach ($m in [regex]::Matches($text,'"(\d{17})"\s*\{([^{}]*)\}')) {
    if ($m.Groups[2].Value -match '"MostRecent"\s+"1"') { $user=[int64]$m.Groups[1].Value-76561197960265728 }
  }
}
if ($user -le 0) {
  $all=@(Get-ChildItem -LiteralPath "$steam\userdata" -Directory | Where-Object { $_.Name -match '^[1-9]\d*$' })
  if ($all.Count -eq 1) { $user=[int64]$all[0].Name }
}
if ($user -le 0 -or -not (Test-Path -LiteralPath "$steam\userdata\$user")) { Fail 'Open Steam, sign in and run this file again.' 'Abre Steam, inicia sesion y vuelve a abrir este archivo.' }
$config="$steam\userdata\$user\config"
$file="$config\shortcuts.vdf"

# Steam only reads this file when it starts and writes over it when it closes
$reopen=$false
if (-not $test -and (Get-Process steam -ErrorAction SilentlyContinue)) {
  if (Get-Process 'Balatro*' -ErrorAction SilentlyContinue) { Fail 'Close Balatro first.' 'Cierra Balatro primero.' }
  Say 'Steam has to restart. Close any Steam game or download first.' 'Steam tiene que reiniciarse. Cierra antes los juegos y descargas de Steam.'
  Write-Host ''
  [void](Read-Host 'Press Enter to continue / Pulsa Intro para continuar')
  Start-Process "$steam\steam.exe" '-shutdown'
  for ($i=0; $i -lt 60 -and (Get-Process steam -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 500 }
  if (Get-Process steam -ErrorAction SilentlyContinue) { Fail 'Steam did not close. Exit Steam and run this file again. Nothing was changed.' 'Steam no se ha cerrado. Sal de Steam y vuelve a abrir este archivo. No se ha cambiado nada.' }
  Start-Sleep 1
  $reopen=$true
}

# binary file: 00 key 00 <map> 08, 01 key 00 text 00, 02 key 00 int32
function Read-Text([byte[]]$b,[ref]$p) {
  $s=$p.Value; while ($b[$p.Value] -ne 0) { $p.Value++ }
  $t=$utf.GetString($b,$s,$p.Value-$s); $p.Value++; $t
}
function Skip-Map([byte[]]$b,[ref]$p,$found) {
  while ($true) {
    if ($p.Value -ge $b.Length) { throw 'shortcuts.vdf: unexpected end' }
    $type=$b[$p.Value]; $p.Value++
    if ($type -eq 8) { return }
    $key=Read-Text $b $p
    if ($type -eq 0) { Skip-Map $b $p $null }
    elseif ($type -eq 1) { $v=Read-Text $b $p; if ($found -and $key -eq 'AppName') { $found.name=$v } }
    elseif ($type -in 2,3,4,6) { $p.Value+=4 }
    elseif ($type -in 7,10) { $p.Value+=8 }
    else { throw "shortcuts.vdf: unknown type $type" }
  }
}
try {
  $keep=New-Object Collections.ArrayList; $slot=$null; $next=0; $old=$null
  if (Test-Path -LiteralPath $file) {
    $old=[IO.File]::ReadAllBytes($file)
    $p=[ref]1
    if ($old[0] -ne 0 -or (Read-Text $old $p) -ne 'shortcuts') { throw 'shortcuts.vdf: unknown format' }
    while ($old[$p.Value] -eq 0) {
      $start=$p.Value; $p.Value++
      $index=Read-Text $old $p; $info=@{name=''}
      Skip-Map $old $p $info
      if ([int]$index -ge $next) { $next=[int]$index+1 }
      if ($info.name -ceq $name) { if ($null -eq $slot) { $slot=$index } } else { [void]$keep.Add(@($start,($p.Value-$start))) }
    }
    if ($old[$p.Value] -ne 8) { throw 'shortcuts.vdf: unknown format' }
  }
  if ($null -eq $slot) { $slot="$next" }

  # the number Steam uses for the pictures of a shortcut: CRC-32 of program + name
  [uint32]$crc=4294967295
  foreach ($c in $utf.GetBytes("`"$exe`"$name")) {
    $crc=$crc -bxor $c
    for ($i=0; $i -lt 8; $i++) { if ($crc -band 1) { $crc=($crc -shr 1) -bxor [uint32]3988292384 } else { $crc=$crc -shr 1 } }
  }
  [uint32]$id=($crc -bxor [uint32]4294967295) -bor [uint32]2147483648

  $o=New-Object IO.MemoryStream
  function Put([byte[]]$x) { $o.Write($x,0,$x.Length) }
  function Put-Text($t) { Put $utf.GetBytes([string]$t); $o.WriteByte(0) }
  function Put-Value($type,$key,$v) {
    $o.WriteByte($type); Put-Text $key
    if ($type -eq 1) { Put-Text $v } else { Put ([BitConverter]::GetBytes([uint32]$v)) }
  }
  $o.WriteByte(0); Put-Text 'shortcuts'
  foreach ($k in $keep) { $o.Write($old,$k[0],$k[1]) }
  $o.WriteByte(0); Put-Text $slot
  Put-Value 2 'appid' $id
  Put-Value 1 'AppName' $name
  Put-Value 1 'Exe' "`"$exe`""
  Put-Value 1 'StartDir' "`"$dir\`""
  Put-Value 1 'icon' "$art\icon.ico"
  Put-Value 1 'ShortcutPath' ''
  Put-Value 1 'LaunchOptions' ''
  Put-Value 2 'IsHidden' 0
  Put-Value 2 'AllowDesktopConfig' 1
  Put-Value 2 'AllowOverlay' 1
  Put-Value 2 'OpenVR' 0
  Put-Value 2 'Devkit' 0
  Put-Value 1 'DevkitGameID' ''
  Put-Value 2 'DevkitOverrideAppID' 0
  Put-Value 2 'LastPlayTime' 0
  Put-Value 1 'FlatpakAppID' ''
  $o.WriteByte(0); Put-Text 'tags'; $o.WriteByte(8)
  $o.WriteByte(8); $o.WriteByte(8); $o.WriteByte(8)
  $new=$o.ToArray()

  [void](New-Item -ItemType Directory -Force "$config\grid")
  if ($old -and -not (Test-Path -LiteralPath "$file.balatro-coop-backup")) { [IO.File]::WriteAllBytes("$file.balatro-coop-backup",$old) }
  [IO.File]::WriteAllBytes("$file.new",$new)
  Move-Item -LiteralPath "$file.new" $file -Force
  foreach ($x in @('portrait.jpg','p.jpg'),@('wide.jpg','.jpg'),@('hero.jpg','_hero.jpg'),@('logo.png','_logo.png')) {
    if (Test-Path -LiteralPath "$art\$($x[0])") { Copy-Item -LiteralPath "$art\$($x[0])" "$config\grid\$id$($x[1])" -Force }
  }
  # size and place of the logo over the picture
  [IO.File]::WriteAllText("$config\grid\$id.json",'{"nVersion":1,"logoPosition":{"pinnedPosition":"BottomLeft","nWidthPct":36,"nHeightPct":78}}',$utf)
  $ok=$true
} catch { $ok=$false; $problem=$_ }
if ($reopen) { Start-Process "$steam\steam.exe" }
if (-not $ok) { Write-Host $problem; Fail 'Balatro Coop could not be added to Steam.' 'No se ha podido anadir Balatro Coop a Steam.' }
Say 'DONE: "Balatro Coop" is now in your Steam library. Open it from there to play.' 'LISTO: "Balatro Coop" ya esta en tu biblioteca de Steam. Abrelo desde ahi para jugar.'
Say 'If you move the game folder, run this file again.' 'Si mueves la carpeta del juego, vuelve a abrir este archivo.'
Write-Host ''
exit 0
