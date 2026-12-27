# Turns the downloaded WebP pictures into 16:9 JPEG (bars where needed, 640 wide at most), which VISE can read. Uses Windows' own decoder.
param([string]$From, [string]$To)
Add-Type -AssemblyName PresentationCore, WindowsBase
$bad = 0
foreach ($f in Get-ChildItem -LiteralPath $From -Filter *.webp) {
    try {
        $in = [IO.File]::OpenRead($f.FullName)
        $frame = [Windows.Media.Imaging.BitmapDecoder]::Create($in, 'PreservePixelFormat', 'OnLoad').Frames[0]
        $h = [Math]::Max($frame.PixelHeight, [Math]::Ceiling($frame.PixelWidth * 9 / 16)); $k = [Math]::Min(1.0, 360 / $h)
        $h = [int]($h * $k); $w = [int]($h * 16 / 9); $iw = $frame.PixelWidth * $k; $ih = $frame.PixelHeight * $k
        $v = New-Object Windows.Media.DrawingVisual
        [Windows.Media.RenderOptions]::SetBitmapScalingMode($v, 'HighQuality')
        $c = $v.RenderOpen()
        $c.DrawRectangle([Windows.Media.Brushes]::Black, $null, (New-Object Windows.Rect 0, 0, $w, $h))
        $c.DrawImage($frame, (New-Object Windows.Rect (($w - $iw) / 2), (($h - $ih) / 2), $iw, $ih))
        $c.Close()
        $r = New-Object Windows.Media.Imaging.RenderTargetBitmap $w, $h, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
        $r.Render($v)
        $jpg = New-Object Windows.Media.Imaging.JpegBitmapEncoder
        $jpg.QualityLevel = 90
        $jpg.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($r))
        $out = [IO.File]::Create((Join-Path $To ($f.BaseName + '.jpg')))
        $jpg.Save($out); $out.Close(); $in.Close()
        "$w x $h"
    } catch { $bad++; Write-Output "FAIL $($f.Name): $($_.Exception.Message)" }
}
"failed: $bad"
