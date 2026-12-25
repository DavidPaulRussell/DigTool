# Port Alder Mini - repository launcher (single player). Windows PowerShell 5.1, no git needed.
# The terrain (geo.dat, 655,017,180 bytes) and surface (satveg surface.dat, 46,015,985 bytes) are stored in this
# folder as byte-contiguous parts of 16,777,216 bytes so that no shipped file exceeds 25,000,000 bytes.
# The environment is data\satveg_env.txt (SatVeg: 614,635 satellite trees + building heights) loaded with
# --pa-tree-fast --pa-tree-radius 250; the earlier data\buildings_env.txt (no trees) is kept as a fallback.
# This script joins the parts into %LOCALAPPDATA%\PortAlderMini-Repository-20261217-runtime (outside the
# repository), checks the joined files by SHA-256, and starts the game from there.
# -PrepareOnly joins and verifies without starting the game. Any other arguments are passed to the game.
param([switch]$PrepareOnly, [Parameter(ValueFromRemainingArguments=$true)][string[]]$GameArgs)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$rt = Join-Path $env:LOCALAPPDATA 'PortAlderMini-Repository-20261217-runtime'
function Join-Parts([string]$dir, [string]$pattern, [string]$dest, [string]$sha) {
  if ((Test-Path -LiteralPath $dest) -and ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash.ToLower() -eq $sha)) { return }
  New-Item -ItemType Directory -Force (Split-Path -Parent $dest) | Out-Null
  $tmp = "$dest.partial"
  $out = [IO.File]::Create($tmp)
  try {
    foreach ($p in (Get-ChildItem -LiteralPath $dir -Filter $pattern | Sort-Object Name)) {
      $in = [IO.File]::OpenRead($p.FullName)
      try { $in.CopyTo($out) } finally { $in.Close() }
    }
  } finally { $out.Close() }
  $h = (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash.ToLower()
  if ($h -ne $sha) { Remove-Item -LiteralPath $tmp -Force; throw "Joined $dest has sha256 $h, expected $sha" }
  Move-Item -LiteralPath $tmp -Destination $dest -Force
}
try {
  Write-Host 'Port Alder Mini: preparing terrain (first start joins the terrain parts, later starts reuse them)...'
  Join-Parts "$root\data\geo3" 'geo.0*.dat' "$rt\geo3\geo.dat" 'c93a0ce423b29f56b2d01b8a71600d444b74266defd0435987e20f49ed7a7179'
  Join-Parts "$root\data\surface" 'surface.0*.dat' "$rt\surface\surface.dat" 'cf1c5c5da7d4e10fe6b457c4b9525b7146741dedecadc324e317972d4c451638'
  foreach ($f in 'geo.idx','geo.json') { Copy-Item -LiteralPath "$root\data\geo3\$f" -Destination "$rt\geo3\$f" -Force }
  foreach ($f in 'surface.idx','surface.json') { Copy-Item -LiteralPath "$root\data\surface\$f" -Destination "$rt\surface\$f" -Force }
  if ($PrepareOnly) { Write-Host "Prepared and verified: $rt"; exit 0 }
  $exe = "$root\voxel\bin\wa-voxel-gui.exe"
  if (-not (Test-Path -LiteralPath $exe)) { throw "missing $exe (antivirus may have removed it)" }
  $a = @(
    '--assets','voxel/assets',
    '--geo-stream',"$rt\geo3",'--geo-index-sha256','3f65baf67dd5361d597921312d4119dfb6db6a9b11745462d2430c9c4dc083b2',
    '--geo-surface',"$rt\surface",'--geo-surface-sha256','ae39b05f6c88b1c93d50d111bc4da5721c09a8e97c958e64c41a080dc814097c',
    '--geo-provenance',"$root\data\provenance_manifest_satveg.json",'--geo-provenance-sha256','26bc168df6dd05884d91bdc3ff74f817837ab466f0f742fb7ede8f3f4becf9d1',
    '--region-pack',"$root\data\port-alder-region.parg",'--region-pack-sha256','fc10e5974551038044312f00cf52b06353e95e5809df416c2ca2b236ac809fd3',
    '--x','-112128','--z','79360',
    '--horizon','--pbr','--extended','--horizon-no-refine','--horizon-triangle-budget','6000000','--horizon-dense-tiles','4096',
    '--horizon-water-mask','--horizon-land-skirt',
    '--road-mesh',"$root\data\roads.bin",'--road-mesh-sha256','021a493d9aa6aa61859d62924486e39c3a01ad754b54be5fbe5b63aa933c4532',
    '--environment',"$root\data\satveg_env.txt",'--environment-sha256','7ee6365fd25d1ce7b128f070e626a1b2069fddbb590c6159695954eebdcd4395',
    '--near-radius','250','--preload-all',
    '--citizens',"$root\citizens",'--citizens-sha256','c6db6b1783fc3ca8cea49e3ce557c9ac9296736f99c19cb3c8ef37cda5c3c942',
    '--clock-day','5','--clock-time','08:00',
    '--pa-tree-fast','--pa-tree-radius','250'
  )
  if ($GameArgs) { $a += $GameArgs }
  $quoted = $a | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
  Start-Process -FilePath $exe -ArgumentList $quoted -WorkingDirectory $root
  exit 0
} catch {
  Write-Host "Port Alder Mini launcher error: $($_.Exception.Message)"
  exit 1
}

