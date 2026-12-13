# Repack the existing palette glyphs after an update to designtime/icons.
# Delphi looks up the 24px bitmap by class name and the others by size.
param([string]$Brcc32 = 'brcc32.exe')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$icons = Join-Path $PSScriptRoot '..\..\designtime\icons'
$temp = Join-Path ([IO.Path]::GetTempPath()) ([IO.Path]::GetRandomFileName())
$null = New-Item -ItemType Directory -Path $temp
Push-Location -LiteralPath $temp
try {
    $rc = foreach ($size in 16, 24, 32, 128) {
        $source = if ($size -eq 24) { 'TTyAdvanceChart.png' } else { 'TTyAdvanceChart_200.png' }
        $image = [Drawing.Image]::FromFile((Join-Path $icons $source))
        $format = if ($size -eq 128) { [Drawing.Imaging.PixelFormat]::Format32bppArgb }
                  else { [Drawing.Imaging.PixelFormat]::Format24bppRgb }
        $bitmap = [Drawing.Bitmap]::new($size, $size, $format)
        $graphics = [Drawing.Graphics]::FromImage($bitmap)
        try {
            if ($size -lt 128) { $graphics.Clear([Drawing.Color]::White) }
            $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $graphics.DrawImage($image, 0, 0, $size, $size)
            if ($size -eq 128) {
                $bitmap.Save((Join-Path $temp '128.png'), [Drawing.Imaging.ImageFormat]::Png)
                'TTYADVANCECHART128_PNG RCDATA "128.png"'
            } else {
                $bitmap.Save((Join-Path $temp "$size.bmp"), [Drawing.Imaging.ImageFormat]::Bmp)
                $suffix = if ($size -eq 24) { '' } else { "$size" }
                "TTYADVANCECHART$suffix BITMAP `"$size.bmp`""
            }
        } finally {
            $graphics.Dispose()
            $bitmap.Dispose()
            $image.Dispose()
        }
    }
    Set-Content -LiteralPath chart.rc -Value $rc -Encoding ascii
    & $Brcc32 '-fochart.dcr' 'chart.rc'
    if ($LASTEXITCODE -ne 0) { throw 'Failed to compile palette icons' }
    Copy-Item -LiteralPath chart.dcr -Destination (Join-Path $PSScriptRoot 'tyAdvanceChart.dcr')
} finally {
    Pop-Location
    foreach ($file in '16.bmp', '24.bmp', '32.bmp', '128.png', 'chart.rc', 'chart.dcr') {
        [IO.File]::Delete((Join-Path $temp $file))
    }
    [IO.Directory]::Delete($temp)
}
