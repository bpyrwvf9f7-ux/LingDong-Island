Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'

function New-RoundedPath {
    param([single]$x,[single]$y,[single]$w,[single]$h,[single]$r)
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = [single](2*$r)
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc(($x+$w-$d), $y, $d, $d, 270, 90)
    $p.AddArc(($x+$w-$d), ($y+$h-$d), $d, $d, 0, 90)
    $p.AddArc($x, ($y+$h-$d), $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

$W = 1000; $H = 720
$bmp = New-Object System.Drawing.Bitmap -ArgumentList @([int]$W,[int]$H)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

$bgRect = New-Object System.Drawing.RectangleF -ArgumentList @([single]0,[single]0,[single]$W,[single]$H)
$bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush -ArgumentList @(
    $bgRect,
    [System.Drawing.Color]::FromArgb(255,26,26,44),
    [System.Drawing.Color]::FromArgb(255,4,4,8),
    [single]90)
$g.FillRectangle($bgBrush, $bgRect)

$glow = New-Object System.Drawing.Drawing2D.GraphicsPath
$glow.AddEllipse([single]-260, [single]-420, [single]1520, [single]900)
$glowBrush = New-Object System.Drawing.Drawing2D.PathGradientBrush -ArgumentList $glow
$glowBrush.CenterColor = [System.Drawing.Color]::FromArgb(64,110,90,255)
$glowBrush.SurroundColors = @([System.Drawing.Color]::FromArgb(0,0,0,0))
$g.FillPath($glowBrush, $glow)

$white = New-Object System.Drawing.SolidBrush -ArgumentList ([System.Drawing.Color]::FromArgb(255,255,255,255))
$gray  = New-Object System.Drawing.SolidBrush -ArgumentList ([System.Drawing.Color]::FromArgb(255,168,168,182))
$timeFont = New-Object System.Drawing.Font -ArgumentList @("Microsoft YaHei",[single]34,[System.Drawing.FontStyle]::Bold)
$g.DrawString("9:41", $timeFont, $white, [single]64, [single]52)

$sbPen = New-Object System.Drawing.Pen -ArgumentList @([System.Drawing.Color]::FromArgb(255,250,250,255),[single]4)
$g.DrawLines($sbPen, @(
    (New-Object System.Drawing.PointF -ArgumentList @([single]812,[single]82)),
    (New-Object System.Drawing.PointF -ArgumentList @([single]830,[single]64)),
    (New-Object System.Drawing.PointF -ArgumentList @([single]848,[single]82))))
$g.DrawLines($sbPen, @(
    (New-Object System.Drawing.PointF -ArgumentList @([single]864,[single]82)),
    (New-Object System.Drawing.PointF -ArgumentList @([single]882,[single]64)),
    (New-Object System.Drawing.PointF -ArgumentList @([single]900,[single]82))))
$battery = New-RoundedPath 918 60 54 24 8
$g.DrawPath($sbPen, $battery)
$g.FillRectangle($white, [single]924, [single]66, [single]36, [single]12)
$g.FillRectangle($white, [single]974, [single]66, [single]3, [single]12)

$x = [single]129; $y = [single]126; $w = [single]742; $h = [single]214; $r = [single]78
$island = New-RoundedPath $x $y $w $h $r
$islandBrush = New-Object System.Drawing.SolidBrush -ArgumentList ([System.Drawing.Color]::FromArgb(255,0,0,0))
$g.FillPath($islandBrush, $island)

$ix = $x + 32; $iy = $y + 34; $is = 84
$iconPath = New-RoundedPath $ix $iy $is $is 24
$iconRect = New-Object System.Drawing.RectangleF -ArgumentList @([single]$ix,[single]$iy,[single]$is,[single]$is)
$iconBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush -ArgumentList @(
    $iconRect,
    [System.Drawing.Color]::FromArgb(255,86,196,94),
    [System.Drawing.Color]::FromArgb(255,28,150,60),
    [single]90)
$g.FillPath($iconBrush, $iconPath)
$bubble = New-RoundedPath ($ix+16) ($iy+20) 52 36 16
$g.FillPath($white, $bubble)
$tail = New-Object System.Drawing.Drawing2D.GraphicsPath
$tail.AddPolygon(@(
    (New-Object System.Drawing.PointF -ArgumentList @([single]($ix+30),[single]($iy+52))),
    (New-Object System.Drawing.PointF -ArgumentList @([single]($ix+34),[single]($iy+66))),
    (New-Object System.Drawing.PointF -ArgumentList @([single]($ix+46),[single]($iy+54)))))
$g.FillPath($white, $tail)

$tx = [single]($ix + $is + 28)
$appFont   = New-Object System.Drawing.Font -ArgumentList @("Microsoft YaHei",[single]23,[System.Drawing.FontStyle]::Regular)
$titleFont = New-Object System.Drawing.Font -ArgumentList @("Microsoft YaHei",[single]34,[System.Drawing.FontStyle]::Bold)
$bodyFont  = New-Object System.Drawing.Font -ArgumentList @("Microsoft YaHei",[single]22,[System.Drawing.FontStyle]::Regular)
$metaFont  = New-Object System.Drawing.Font -ArgumentList @("Microsoft YaHei",[single]21,[System.Drawing.FontStyle]::Regular)

$g.DrawString("信息", $appFont, $gray, $tx, [single]($y+32))
$g.DrawString("灵动动动岛", $titleFont, $white, $tx, [single]($y+64))
$g.DrawString("通知已经登上灵动岛，点按可打开 App。", $bodyFont, $gray, $tx, [single]($y+120))
$g.DrawString("现在", $metaFont, $gray, [single]($x+$w-108), [single]($y+34))

$cx = [single]374; $cy = [single]430; $cw = [single]252; $ch = [single]76; $cr = [single]38
$capsule = New-RoundedPath $cx $cy $cw $ch $cr
$g.FillPath($islandBrush, $capsule)
$mini = New-RoundedPath ($cx+16) ($cy+17) 42 42 12
$g.FillPath($iconBrush, $mini)
$miniFont = New-Object System.Drawing.Font -ArgumentList @("Microsoft YaHei",[single]23,[System.Drawing.FontStyle]::Bold)
$g.DrawString("微信 · 新消息", $miniFont, $white, [single]($cx+72), [single]($cy+20))

$captionFont = New-Object System.Drawing.Font -ArgumentList @("Microsoft YaHei",[single]24,[System.Drawing.FontStyle]::Regular)
$g.DrawString("展开：与原生灵动岛同位置、同材质", $captionFont, $gray, [single]64, [single]560)
$g.DrawString("数秒后收起为胶囊，点按打开 App", $captionFont, $gray, [single]64, [single]614)

$g.Dispose()
$bmp.Save("$PSScriptRoot\..\docs\preview.png", [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output "preview written"
