$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$imageDir = Join-Path $root 'images'

if (Test-Path -LiteralPath $imageDir -PathType Leaf) {
  $item = Get-Item -LiteralPath $imageDir
  if ($item.Length -eq 0) {
    Move-Item -LiteralPath $imageDir -Destination (Join-Path $root 'images.placeholder.txt') -Force
  } else {
    throw "Cannot create image directory because a non-empty file named images already exists."
  }
}

if (-not (Test-Path -LiteralPath $imageDir)) {
  New-Item -ItemType Directory -Path $imageDir | Out-Null
}

function New-Canvas {
  param(
    [int]$Width,
    [int]$Height
  )

  $bitmap = [System.Drawing.Bitmap]::new($Width, $Height)
  $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
  $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

  return @{
    Bitmap = $bitmap
    Graphics = $graphics
  }
}

function Save-Jpeg {
  param(
    [System.Drawing.Bitmap]$Bitmap,
    [string]$Path,
    [long]$Quality = 92
  )

  $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
  $encoder = [System.Drawing.Imaging.Encoder]::Quality
  $encoderParams = [System.Drawing.Imaging.EncoderParameters]::new(1)
  $encoderParams.Param[0] = [System.Drawing.Imaging.EncoderParameter]::new($encoder, $Quality)
  $Bitmap.Save($Path, $codec, $encoderParams)
  $encoderParams.Dispose()
}

function Save-Png {
  param(
    [System.Drawing.Bitmap]$Bitmap,
    [string]$Path
  )

  $Bitmap.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
}

function Add-GradientBackground {
  param(
    [System.Drawing.Graphics]$Graphics,
    [int]$Width,
    [int]$Height,
    [System.Drawing.Color]$Top,
    [System.Drawing.Color]$Bottom
  )

  $rect = [System.Drawing.Rectangle]::new(0, 0, $Width, $Height)
  $brush = [System.Drawing.Drawing2D.LinearGradientBrush]::new($rect, $Top, $Bottom, 90)
  $Graphics.FillRectangle($brush, $rect)
  $brush.Dispose()
}

function Add-SoftVignette {
  param(
    [System.Drawing.Graphics]$Graphics,
    [int]$Width,
    [int]$Height
  )

  for ($i = 0; $i -lt 26; $i++) {
    $alpha = [Math]::Max(2, 44 - ($i * 2))
    $pen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb($alpha, 83, 58, 32), 26)
    $Graphics.DrawRectangle($pen, 13 * $i, 13 * $i, $Width - (26 * $i), $Height - (26 * $i))
    $pen.Dispose()
  }
}

function Add-Petal {
  param(
    [System.Drawing.Graphics]$Graphics,
    [float]$X,
    [float]$Y,
    [float]$Size,
    [float]$Angle,
    [System.Drawing.Color]$Color
  )

  $state = $Graphics.Save()
  $Graphics.TranslateTransform($X, $Y)
  $Graphics.RotateTransform($Angle)
  $brush = [System.Drawing.SolidBrush]::new($Color)
  $Graphics.FillEllipse($brush, -$Size / 2, -$Size, $Size, $Size * 1.8)
  $brush.Dispose()
  $Graphics.Restore($state)
}

function Add-Flower {
  param(
    [System.Drawing.Graphics]$Graphics,
    [float]$X,
    [float]$Y,
    [float]$Size,
    [System.Drawing.Color]$PetalColor,
    [System.Drawing.Color]$CenterColor
  )

  foreach ($angle in 0, 45, 90, 135, 180, 225, 270, 315) {
    Add-Petal -Graphics $Graphics -X $X -Y $Y -Size $Size -Angle $angle -Color $PetalColor
  }

  $center = [System.Drawing.SolidBrush]::new($CenterColor)
  $Graphics.FillEllipse($center, $X - ($Size * 0.28), $Y - ($Size * 0.28), $Size * 0.56, $Size * 0.56)
  $center.Dispose()
}

function Add-Leaf {
  param(
    [System.Drawing.Graphics]$Graphics,
    [float]$X,
    [float]$Y,
    [float]$Width,
    [float]$Height,
    [float]$Angle,
    [System.Drawing.Color]$Color
  )

  $state = $Graphics.Save()
  $Graphics.TranslateTransform($X, $Y)
  $Graphics.RotateTransform($Angle)
  $path = [System.Drawing.Drawing2D.GraphicsPath]::new()
  $path.AddBezier(0, 0, $Width / 2, -$Height / 2, $Width, -$Height / 3, $Width, 0)
  $path.AddBezier($Width, 0, $Width / 2, $Height / 2, 0, $Height / 3, 0, 0)
  $brush = [System.Drawing.SolidBrush]::new($Color)
  $Graphics.FillPath($brush, $path)
  $brush.Dispose()
  $path.Dispose()
  $Graphics.Restore($state)
}

function Add-FloralCorner {
  param(
    [System.Drawing.Graphics]$Graphics,
    [int]$Width,
    [int]$Height,
    [string]$Corner
  )

  $mirrorX = if ($Corner -like '*Right') { -1 } else { 1 }
  $mirrorY = if ($Corner -like 'Bottom*') { -1 } else { 1 }
  $originX = if ($mirrorX -eq -1) { $Width } else { 0 }
  $originY = if ($mirrorY -eq -1) { $Height } else { 0 }
  $state = $Graphics.Save()
  $Graphics.TranslateTransform($originX, $originY)
  $Graphics.ScaleTransform($mirrorX, $mirrorY)

  $stemPen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(145, 126, 141, 90), 7)
  $Graphics.DrawBezier($stemPen, 18, 138, 106, 50, 214, 62, 338, 22)
  $Graphics.DrawBezier($stemPen, 24, 204, 130, 126, 238, 142, 366, 102)
  $stemPen.Dispose()

  Add-Leaf -Graphics $Graphics -X 92 -Y 92 -Width 58 -Height 28 -Angle -18 -Color ([System.Drawing.Color]::FromArgb(185, 141, 154, 101))
  Add-Leaf -Graphics $Graphics -X 188 -Y 58 -Width 64 -Height 30 -Angle 22 -Color ([System.Drawing.Color]::FromArgb(185, 141, 154, 101))
  Add-Leaf -Graphics $Graphics -X 244 -Y 132 -Width 62 -Height 32 -Angle -24 -Color ([System.Drawing.Color]::FromArgb(185, 126, 141, 90))
  Add-Flower -Graphics $Graphics -X 148 -Y 76 -Size 38 -PetalColor ([System.Drawing.Color]::FromArgb(236, 245, 218, 213)) -CenterColor ([System.Drawing.Color]::FromArgb(235, 184, 139, 62))
  Add-Flower -Graphics $Graphics -X 258 -Y 80 -Size 30 -PetalColor ([System.Drawing.Color]::FromArgb(236, 248, 230, 221)) -CenterColor ([System.Drawing.Color]::FromArgb(235, 216, 184, 109))
  Add-Flower -Graphics $Graphics -X 220 -Y 150 -Size 34 -PetalColor ([System.Drawing.Color]::FromArgb(236, 238, 202, 196)) -CenterColor ([System.Drawing.Color]::FromArgb(235, 184, 139, 62))

  $Graphics.Restore($state)
}

function Add-Monogram {
  param(
    [System.Drawing.Graphics]$Graphics,
    [int]$Width,
    [int]$Height,
    [string]$Text,
    [float]$Scale = 1
  )

  $gold = [System.Drawing.Color]::FromArgb(183, 139, 62)
  $dark = [System.Drawing.Color]::FromArgb(82, 66, 48)
  $fontFamily = 'Georgia'
  $largeFont = [System.Drawing.Font]::new($fontFamily, 76 * $Scale, [System.Drawing.FontStyle]::Italic)
  $smallFont = [System.Drawing.Font]::new($fontFamily, 24 * $Scale, [System.Drawing.FontStyle]::Regular)
  $goldPen = [System.Drawing.Pen]::new($gold, 5 * $Scale)
  $thinPen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(220, 216, 184, 109), 2 * $Scale)
  $goldBrush = [System.Drawing.SolidBrush]::new($gold)
  $darkBrush = [System.Drawing.SolidBrush]::new($dark)

  $circleSize = [Math]::Min($Width, $Height) * 0.78
  $circleX = ($Width - $circleSize) / 2
  $circleY = ($Height - $circleSize) / 2
  $Graphics.DrawEllipse($goldPen, $circleX, $circleY, $circleSize, $circleSize)
  $Graphics.DrawEllipse($thinPen, $circleX + 14, $circleY + 14, $circleSize - 28, $circleSize - 28)

  $format = [System.Drawing.StringFormat]::new()
  $format.Alignment = [System.Drawing.StringAlignment]::Center
  $format.LineAlignment = [System.Drawing.StringAlignment]::Center
  $Graphics.DrawString($Text, $largeFont, $goldBrush, [System.Drawing.RectangleF]::new(0, ($Height * 0.18), $Width, $Height * 0.42), $format)
  $Graphics.DrawString('WALIMATUL URUS', $smallFont, $darkBrush, [System.Drawing.RectangleF]::new(0, ($Height * 0.58), $Width, $Height * 0.16), $format)

  $largeFont.Dispose()
  $smallFont.Dispose()
  $goldPen.Dispose()
  $thinPen.Dispose()
  $goldBrush.Dispose()
  $darkBrush.Dispose()
  $format.Dispose()
}

function Add-TextCentered {
  param(
    [System.Drawing.Graphics]$Graphics,
    [string]$Text,
    [System.Drawing.Font]$Font,
    [System.Drawing.Brush]$Brush,
    [System.Drawing.RectangleF]$Rect
  )

  $format = [System.Drawing.StringFormat]::new()
  $format.Alignment = [System.Drawing.StringAlignment]::Center
  $format.LineAlignment = [System.Drawing.StringAlignment]::Center
  $Graphics.DrawString($Text, $Font, $Brush, $Rect, $format)
  $format.Dispose()
}

function Add-SilhouetteCouple {
  param(
    [System.Drawing.Graphics]$Graphics,
    [float]$X,
    [float]$Y,
    [float]$Scale,
    [System.Drawing.Color]$Color
  )

  $brush = [System.Drawing.SolidBrush]::new($Color)
  $Graphics.FillEllipse($brush, $X - (46 * $Scale), $Y - (188 * $Scale), 64 * $Scale, 64 * $Scale)
  $Graphics.FillEllipse($brush, $X + (28 * $Scale), $Y - (184 * $Scale), 68 * $Scale, 68 * $Scale)
  $Graphics.FillPie($brush, $X - (86 * $Scale), $Y - (120 * $Scale), 145 * $Scale, 190 * $Scale, 198, 145)
  $Graphics.FillPie($brush, $X + (4 * $Scale), $Y - (116 * $Scale), 160 * $Scale, 190 * $Scale, 196, 148)
  $Graphics.FillRectangle($brush, $X - (38 * $Scale), $Y - (90 * $Scale), 86 * $Scale, 180 * $Scale)
  $Graphics.FillRectangle($brush, $X + (34 * $Scale), $Y - (86 * $Scale), 82 * $Scale, 176 * $Scale)
  $brush.Dispose()
}

function New-HeroImage {
  $canvas = New-Canvas -Width 1800 -Height 1200
  $g = $canvas.Graphics
  Add-GradientBackground -Graphics $g -Width 1800 -Height 1200 -Top ([System.Drawing.Color]::FromArgb(248, 241, 228)) -Bottom ([System.Drawing.Color]::FromArgb(171, 129, 73))

  $sunBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(90, 255, 244, 210))
  $g.FillEllipse($sunBrush, 1180, 150, 360, 360)
  $sunBrush.Dispose()

  $aisleBrush = [System.Drawing.Drawing2D.LinearGradientBrush]::new([System.Drawing.Rectangle]::new(0, 730, 1800, 470), [System.Drawing.Color]::FromArgb(220, 250, 247, 238), [System.Drawing.Color]::FromArgb(230, 168, 130, 85), 90)
  $g.FillRectangle($aisleBrush, 0, 730, 1800, 470)
  $aisleBrush.Dispose()

  $archPen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(230, 245, 232, 210), 24)
  $g.DrawArc($archPen, 535, 130, 730, 840, 190, 160)
  $g.DrawLine($archPen, 565, 485, 565, 935)
  $g.DrawLine($archPen, 1235, 485, 1235, 935)
  $archPen.Dispose()

  Add-FloralCorner -Graphics $g -Width 1800 -Height 1200 -Corner 'TopLeft'
  Add-FloralCorner -Graphics $g -Width 1800 -Height 1200 -Corner 'TopRight'
  Add-SilhouetteCouple -Graphics $g -X 910 -Y 880 -Scale 1.95 -Color ([System.Drawing.Color]::FromArgb(155, 58, 45, 35))
  Add-SoftVignette -Graphics $g -Width 1800 -Height 1200

  Save-Jpeg -Bitmap $canvas.Bitmap -Path (Join-Path $imageDir 'hero-bg.jpg')
  $g.Dispose()
  $canvas.Bitmap.Dispose()
}

function New-Logo {
  $canvas = New-Canvas -Width 800 -Height 800
  $g = $canvas.Graphics
  Add-GradientBackground -Graphics $g -Width 800 -Height 800 -Top ([System.Drawing.Color]::FromArgb(255, 253, 251, 247)) -Bottom ([System.Drawing.Color]::FromArgb(255, 248, 236, 216))
  Add-FloralCorner -Graphics $g -Width 800 -Height 800 -Corner 'TopLeft'
  Add-FloralCorner -Graphics $g -Width 800 -Height 800 -Corner 'BottomRight'
  Add-Monogram -Graphics $g -Width 800 -Height 800 -Text 'H & A' -Scale 1.55
  Save-Png -Bitmap $canvas.Bitmap -Path (Join-Path $imageDir 'logo.png')
  $g.Dispose()
  $canvas.Bitmap.Dispose()
}

function New-FloralDecor {
  param(
    [string]$FileName,
    [string]$Corner
  )

  $canvas = New-Canvas -Width 900 -Height 420
  $g = $canvas.Graphics
  $g.Clear([System.Drawing.Color]::Transparent)
  Add-FloralCorner -Graphics $g -Width 900 -Height 420 -Corner $Corner
  Save-Png -Bitmap $canvas.Bitmap -Path (Join-Path $imageDir $FileName)
  $g.Dispose()
  $canvas.Bitmap.Dispose()
}

function New-Portrait {
  param(
    [string]$FileName,
    [string]$Label,
    [System.Drawing.Color]$Top,
    [System.Drawing.Color]$Bottom,
    [System.Drawing.Color]$Clothing
  )

  $canvas = New-Canvas -Width 900 -Height 1200
  $g = $canvas.Graphics
  Add-GradientBackground -Graphics $g -Width 900 -Height 1200 -Top $Top -Bottom $Bottom
  Add-FloralCorner -Graphics $g -Width 900 -Height 1200 -Corner 'TopRight'
  Add-FloralCorner -Graphics $g -Width 900 -Height 1200 -Corner 'BottomLeft'

  $halo = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(90, 255, 255, 255))
  $g.FillEllipse($halo, 180, 145, 540, 540)
  $halo.Dispose()

  $skin = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(226, 187, 145))
  $g.FillEllipse($skin, 352, 220, 196, 218)
  $skin.Dispose()

  $hair = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(70, 54, 45))
  $g.FillPie($hair, 325, 180, 250, 245, 180, 180)
  $hair.Dispose()

  $clothBrush = [System.Drawing.SolidBrush]::new($Clothing)
  $g.FillPie($clothBrush, 215, 470, 470, 650, 180, 180)
  $g.FillRectangle($clothBrush, 270, 690, 360, 340)
  $clothBrush.Dispose()

  $veilPen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(180, 255, 255, 252), 14)
  $g.DrawArc($veilPen, 255, 175, 390, 520, 190, 160)
  $g.DrawLine($veilPen, 278, 435, 222, 1000)
  $g.DrawLine($veilPen, 625, 435, 680, 1000)
  $veilPen.Dispose()

  $font = [System.Drawing.Font]::new('Georgia', 48, [System.Drawing.FontStyle]::Italic)
  $brush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(100, 76, 52))
  Add-TextCentered -Graphics $g -Text $Label -Font $font -Brush $brush -Rect ([System.Drawing.RectangleF]::new(80, 1030, 740, 90))
  $font.Dispose()
  $brush.Dispose()

  Save-Jpeg -Bitmap $canvas.Bitmap -Path (Join-Path $imageDir $FileName)
  $g.Dispose()
  $canvas.Bitmap.Dispose()
}

function New-GalleryCard {
  param(
    [string]$FileName,
    [string]$Title,
    [int]$Variant
  )

  $canvas = New-Canvas -Width 1200 -Height 900
  $g = $canvas.Graphics
  $palettes = @(
    @([System.Drawing.Color]::FromArgb(250, 239, 228), [System.Drawing.Color]::FromArgb(184, 139, 98)),
    @([System.Drawing.Color]::FromArgb(253, 250, 242), [System.Drawing.Color]::FromArgb(214, 185, 129)),
    @([System.Drawing.Color]::FromArgb(241, 225, 214), [System.Drawing.Color]::FromArgb(126, 88, 68)),
    @([System.Drawing.Color]::FromArgb(252, 245, 235), [System.Drawing.Color]::FromArgb(156, 128, 91)),
    @([System.Drawing.Color]::FromArgb(249, 244, 236), [System.Drawing.Color]::FromArgb(191, 157, 103)),
    @([System.Drawing.Color]::FromArgb(248, 235, 232), [System.Drawing.Color]::FromArgb(142, 105, 87))
  )
  Add-GradientBackground -Graphics $g -Width 1200 -Height 900 -Top $palettes[$Variant][0] -Bottom $palettes[$Variant][1]

  if ($Variant -eq 0) {
    Add-SilhouetteCouple -Graphics $g -X 610 -Y 650 -Scale 1.45 -Color ([System.Drawing.Color]::FromArgb(150, 78, 60, 48))
    Add-FloralCorner -Graphics $g -Width 1200 -Height 900 -Corner 'TopLeft'
    Add-FloralCorner -Graphics $g -Width 1200 -Height 900 -Corner 'BottomRight'
  } elseif ($Variant -eq 1) {
    Add-Monogram -Graphics $g -Width 1200 -Height 900 -Text 'H & A' -Scale 1.1
  } elseif ($Variant -eq 2) {
    $sun = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(170, 255, 210, 143))
    $g.FillEllipse($sun, 820, 115, 220, 220)
    $sun.Dispose()
    Add-SilhouetteCouple -Graphics $g -X 585 -Y 670 -Scale 1.55 -Color ([System.Drawing.Color]::FromArgb(190, 44, 35, 30))
  } elseif ($Variant -eq 3) {
    $table = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(235, 255, 250, 240))
    $g.FillRectangle($table, 0, 585, 1200, 315)
    $table.Dispose()
    foreach ($x in 160, 360, 560, 760, 960) {
      Add-Flower -Graphics $g -X $x -Y 545 -Size 38 -PetalColor ([System.Drawing.Color]::FromArgb(238, 248, 226, 218)) -CenterColor ([System.Drawing.Color]::FromArgb(238, 183, 139, 62))
    }
  } elseif ($Variant -eq 4) {
    $ringPen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(225, 235, 193, 90), 20)
    $g.DrawEllipse($ringPen, 420, 250, 240, 240)
    $g.DrawEllipse($ringPen, 540, 310, 240, 240)
    $ringPen.Dispose()
    Add-FloralCorner -Graphics $g -Width 1200 -Height 900 -Corner 'BottomLeft'
  } else {
    Add-FloralCorner -Graphics $g -Width 1200 -Height 900 -Corner 'TopLeft'
    Add-FloralCorner -Graphics $g -Width 1200 -Height 900 -Corner 'TopRight'
    Add-FloralCorner -Graphics $g -Width 1200 -Height 900 -Corner 'BottomLeft'
    Add-FloralCorner -Graphics $g -Width 1200 -Height 900 -Corner 'BottomRight'
  }

  Add-SoftVignette -Graphics $g -Width 1200 -Height 900

  $font = [System.Drawing.Font]::new('Georgia', 44, [System.Drawing.FontStyle]::Italic)
  $brush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(230, 255, 252, 244))
  Add-TextCentered -Graphics $g -Text $Title -Font $font -Brush $brush -Rect ([System.Drawing.RectangleF]::new(120, 760, 960, 80))
  $font.Dispose()
  $brush.Dispose()

  Save-Jpeg -Bitmap $canvas.Bitmap -Path (Join-Path $imageDir $FileName)
  $g.Dispose()
  $canvas.Bitmap.Dispose()
}

New-Logo
New-FloralDecor -FileName 'flower-top.png' -Corner 'TopLeft'
New-FloralDecor -FileName 'flower-bottom.png' -Corner 'BottomRight'
New-HeroImage
New-Portrait -FileName 'bride.jpg' -Label 'Nur Ain Syafiqah' -Top ([System.Drawing.Color]::FromArgb(252, 242, 236)) -Bottom ([System.Drawing.Color]::FromArgb(213, 170, 141)) -Clothing ([System.Drawing.Color]::FromArgb(245, 245, 238))
New-Portrait -FileName 'groom.jpg' -Label 'Muhammad Hazri' -Top ([System.Drawing.Color]::FromArgb(245, 239, 228)) -Bottom ([System.Drawing.Color]::FromArgb(171, 139, 105)) -Clothing ([System.Drawing.Color]::FromArgb(75, 67, 58))
New-GalleryCard -FileName 'gallery1.jpg' -Title 'Romance' -Variant 0
New-GalleryCard -FileName 'gallery2.jpg' -Title 'Invitation' -Variant 1
New-GalleryCard -FileName 'gallery3.jpg' -Title 'Sunset' -Variant 2
New-GalleryCard -FileName 'gallery4.jpg' -Title 'Reception' -Variant 3
New-GalleryCard -FileName 'gallery5.jpg' -Title 'Rings' -Variant 4
New-GalleryCard -FileName 'gallery6.jpg' -Title 'Florals' -Variant 5

Get-ChildItem -LiteralPath $imageDir | Select-Object Name, Length
