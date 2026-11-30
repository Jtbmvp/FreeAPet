# Draws the Daily Reward / Lucky Wheel UI images (PNG, transparent) with System.Drawing.
# Usage: pwsh tools/daily-ui/make_icons.ps1 <output dir>
param([string]$Out = "$PSScriptRoot/out")
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force $Out | Out-Null
$INK = [System.Drawing.Color]::FromArgb(255, 13, 17, 25)
function C([string]$h, [int]$a = 255) { $c = [System.Drawing.ColorTranslator]::FromHtml("#$h"); [System.Drawing.Color]::FromArgb($a, $c.R, $c.G, $c.B) }
function New-Canvas([int]$w, [int]$h) {
  $bmp = [System.Drawing.Bitmap]::new($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'; $g.CompositingQuality = 'HighQuality'
  $g.Clear([System.Drawing.Color]::Transparent)
  return @($bmp, $g)
}
function Pen([System.Drawing.Color]$c, [float]$w) { $p = [System.Drawing.Pen]::new($c, $w); $p.LineJoin = 'Round'; $p.StartCap = 'Round'; $p.EndCap = 'Round'; $p }
function RoundRect([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
  $p = [System.Drawing.Drawing2D.GraphicsPath]::new(); $d = $r * 2
  $p.AddArc($x, $y, $d, $d, 180, 90); $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90); $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90); $p.CloseFigure(); $p
}
function VGrad([float]$y1, [float]$y2, [System.Drawing.Color]$a, [System.Drawing.Color]$b) {
  [System.Drawing.Drawing2D.LinearGradientBrush]::new([System.Drawing.PointF]::new(0, $y1), [System.Drawing.PointF]::new(0, $y2), $a, $b)
}

# 1) wheel wedge: white 45-degree slice pointing up, shaded so the tint keeps some depth
$bmp, $g = New-Canvas 512 512
$path = [System.Drawing.Drawing2D.GraphicsPath]::new()
$path.AddPie(0, 0, 511, 511, -112.5, 45)
$brush = [System.Drawing.Drawing2D.PathGradientBrush]::new((& { $e = [System.Drawing.Drawing2D.GraphicsPath]::new(); $e.AddEllipse(-2, -2, 515, 515); $e }))
$brush.CenterColor = (C "D4D4D4"); $brush.SurroundColors = @((C 'FFFFFF'))
$brush.FocusScales = [System.Drawing.PointF]::new(0.15, 0.15)
$g.FillPath($brush, $path)
$bmp.Save("$Out/wheel_wedge.png"); $g.Dispose(); $bmp.Dispose()

# 2) pointer: rounded red triangle pointing down
$bmp, $g = New-Canvas 160 200
$p = [System.Drawing.Drawing2D.GraphicsPath]::new()
$p.AddPolygon([System.Drawing.PointF[]]@([System.Drawing.PointF]::new(22, 26), [System.Drawing.PointF]::new(138, 26), [System.Drawing.PointF]::new(80, 178)))
$thick = Pen $INK 34
$g.DrawPath($thick, $p)
$g.FillPath((VGrad 20 178 (C "FF7466") (C "C92A24")), $p)
$g.DrawPath((Pen (C "E0342A") 14), $p)
$hl = [System.Drawing.Drawing2D.GraphicsPath]::new()
$hl.AddPolygon([System.Drawing.PointF[]]@([System.Drawing.PointF]::new(40, 36), [System.Drawing.PointF]::new(120, 36), [System.Drawing.PointF]::new(112, 50), [System.Drawing.PointF]::new(48, 50)))
$g.FillPath([System.Drawing.SolidBrush]::new((C "FFFFFF" 110)), $hl)
$g.FillEllipse((VGrad 52 92 (C "FFE066") (C "F0AA1C")), 62, 52, 36, 36)
$g.DrawEllipse((Pen $INK 7), 62, 52, 36, 36)
$bmp.Save("$Out/wheel_pointer.png"); $g.Dispose(); $bmp.Dispose()

# 3) gift box icon
$bmp, $g = New-Canvas 256 256
$outline = Pen $INK 12
# box body
$body = RoundRect 34 118 188 116 14
$g.FillPath((VGrad 118 234 (C 'FF5A7A') (C 'D6304F')), $body)
$g.FillRectangle([System.Drawing.SolidBrush]::new((C '000000' 45)), 40, 118, 176, 18)
$g.DrawPath($outline, $body)
# lid
$lid = RoundRect 22 84 212 46 12
$g.FillPath((VGrad 84 130 (C 'FF7A93') (C 'E8405F')), $lid)
$g.FillPath([System.Drawing.SolidBrush]::new((C 'FFFFFF' 70)), (RoundRect 30 90 196 12 6))
$g.DrawPath($outline, $lid)
# ribbon vertical
$rb = (VGrad 84 234 (C 'FFE066') (C 'F0AA1C'))
$g.FillRectangle($rb, 110, 84, 36, 150)
$g.DrawRectangle((Pen $INK 9), 110, 84, 36, 150)
# bow
foreach ($side in @(-1, 1)) {
  $bow = [System.Drawing.Drawing2D.GraphicsPath]::new()
  $cx = 128
  if ($side -lt 0) { $bow.AddBezier($cx, 82, 70, 20, 30, 60, 70, 84) } else { $bow.AddBezier($cx, 82, 186, 20, 226, 60, 186, 84) }
  $bow.AddLine($bow.GetLastPoint(), [System.Drawing.PointF]::new($cx, 84)); $bow.CloseFigure()
  $g.FillPath((VGrad 30 84 (C 'FFE066') (C 'F0AA1C')), $bow)
  $g.DrawPath((Pen $INK 10), $bow)
}
$g.FillEllipse((VGrad 66 100 (C 'FFE066') (C 'F0AA1C')), 112, 66, 32, 30)
$g.DrawEllipse((Pen $INK 9), 112, 66, 32, 30)
$g.FillEllipse([System.Drawing.SolidBrush]::new((C 'FFFFFF' 90)), 52, 138, 22, 60)
$bmp.Save("$Out/gift.png"); $g.Dispose(); $bmp.Dispose()

# 4) lucky wheel icon
$bmp, $g = New-Canvas 256 256
$cols = @('5FBF10', '3A9CF5', 'FFD23C', 'A06CF0', 'F7962B', '2787E0', 'F06CBA', 'F0AA1C')
$g.FillEllipse((VGrad 20 240 (C 'FFE066') (C 'E0961C')), 14, 26, 228, 228)
$g.DrawEllipse((Pen $INK 12), 14, 26, 228, 228)
for ($i = 0; $i -lt 8; $i++) {
  $g.FillPie([System.Drawing.SolidBrush]::new((C $cols[$i])), 38, 50, 180, 180, -90 + $i * 45, 45)
  $g.DrawPie((Pen $INK 5), 38, 50, 180, 180, -90 + $i * 45, 45)
}
for ($i = 0; $i -lt 12; $i++) {
  $a = $i * [Math]::PI / 6; $x = 128 + 103 * [Math]::Cos($a); $y = 140 + 103 * [Math]::Sin($a)
  $g.FillEllipse([System.Drawing.SolidBrush]::new((C 'FFFFFF')), $x - 6, $y - 6, 12, 12)
}
$g.FillEllipse((VGrad 116 164 (C 'FFE066') (C 'F0AA1C')), 104, 116, 48, 48)
$g.DrawEllipse((Pen $INK 8), 104, 116, 48, 48)
$pt = [System.Drawing.Drawing2D.GraphicsPath]::new()
$pt.AddPolygon([System.Drawing.PointF[]]@([System.Drawing.PointF]::new(102, 6), [System.Drawing.PointF]::new(154, 6), [System.Drawing.PointF]::new(128, 58)))
$g.FillPath((VGrad 6 58 (C 'FF6A5C') (C 'C92A24')), $pt)
$g.DrawPath((Pen $INK 9), $pt)
$bmp.Save("$Out/wheel_icon.png"); $g.Dispose(); $bmp.Dispose()

# 5) soft round glow (white, tinted in game)
$bmp, $g = New-Canvas 256 256
$e = [System.Drawing.Drawing2D.GraphicsPath]::new(); $e.AddEllipse(0, 0, 255, 255)
$br = [System.Drawing.Drawing2D.PathGradientBrush]::new($e)
$br.CenterColor = (C 'FFFFFF' 255); $br.SurroundColors = @((C 'FFFFFF' 0))
$g.FillPath($br, $e)
$bmp.Save("$Out/soft_glow.png"); $g.Dispose(); $bmp.Dispose()

# 6) quest scroll icon (parchment, check rows, gold star)
$bmp, $g = New-Canvas 256 256
$paper = RoundRect 46 40 164 184 14
$g.FillPath((VGrad 40 224 (C 'FFF4D6') (C 'F2D59A')), $paper)
$g.DrawPath((Pen $INK 12), $paper)
foreach ($y in @(28, 204)) {
  $roll = RoundRect 30 $y 196 30 15
  $g.FillPath((VGrad $y ($y + 30) (C 'D9A35A') (C 'A8692A')), $roll)
  $g.FillPath([System.Drawing.SolidBrush]::new((C 'FFFFFF' 70)), (RoundRect 40 ($y + 5) 176 8 4))
  $g.DrawPath((Pen $INK 10), $roll)
}
foreach ($row in @(@(96, '5FBF10'), @(132, '5FBF10'), @(168, 'C9B48A'))) {
  $y = $row[0]
  $g.FillEllipse([System.Drawing.SolidBrush]::new((C $row[1])), 66, ($y - 11), 22, 22)
  $g.DrawEllipse((Pen $INK 6), 66, ($y - 11), 22, 22)
  $g.DrawLine((Pen (C 'A8692A') 10), 102, $y, 170, $y)
}
$pts = for ($i = 0; $i -lt 10; $i++) { $r = if ($i % 2) { 20 } else { 44 }; $a = -[Math]::PI / 2 + $i * [Math]::PI / 5; [System.Drawing.PointF]::new(196 + $r * [Math]::Cos($a), 78 + $r * [Math]::Sin($a)) }
$star = [System.Drawing.Drawing2D.GraphicsPath]::new()
$star.AddPolygon([System.Drawing.PointF[]]$pts)
$g.DrawPath((Pen $INK 14), $star)
$g.FillPath((VGrad 34 122 (C 'FFE066') (C 'F0AA1C')), $star)
$bmp.Save("$Out/quest_icon.png"); $g.Dispose(); $bmp.Dispose()
Get-ChildItem $Out | Select-Object Name, Length
