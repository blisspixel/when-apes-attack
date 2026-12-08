# Converts the archived 2000 DigiPen BMPs (with Win32 AND-masks) and WAVs into web-ready assets.
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$archive = Join-Path $root "archive-2000"
$outBg = Join-Path $root "game\assets\bg"
$outSpr = Join-Path $root "game\assets\sprites"
$outSfx = Join-Path $root "game\assets\sfx"

New-Item -ItemType Directory -Force -Path $outBg, $outSpr, $outSfx | Out-Null

function Convert-SpriteWithMask {
    param(
        [string]$SrcPath,
        [string]$DstPath,
        [int]$FrameW,
        [int]$OffsetY = 0,
        [int]$OutHeight = 0
    )
    $src = [System.Drawing.Bitmap]::FromFile($SrcPath)
    $h = if ($OutHeight -gt 0) { $OutHeight } else { $src.Height - $OffsetY }
    $dst = New-Object System.Drawing.Bitmap($FrameW, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)

    for ($y = 0; $y -lt $h; $y++) {
        $sy = $y + $OffsetY
        for ($x = 0; $x -lt $FrameW; $x++) {
            $col = $src.GetPixel($x, $sy)
            $msk = $src.GetPixel($x + $FrameW, $sy)
            # In Win32 GDI AND-mask: white (255) = transparent, black (0) = opaque
            $isOpaque = ($msk.R -lt 128 -or $msk.G -lt 128 -or $msk.B -lt 128)
            if ($isOpaque) {
                $dst.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, $col.R, $col.G, $col.B))
            } else {
                $dst.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
            }
        }
    }

    $dst.Save($DstPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $dst.Dispose()
    $src.Dispose()
    Write-Host "Extracted sprite: $DstPath (${FrameW}x${h})"
}

function Extract-FloodFillSprite {
    param(
        [string]$SrcPath,
        [string]$DstPath,
        [int]$X0, [int]$Y0, [int]$W, [int]$H,
        [int]$BgR, [int]$BgG, [int]$BgB,
        [int]$Tolerance = 30
    )
    $src = [System.Drawing.Bitmap]::FromFile($SrcPath)
    $dst = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $visited = New-Object 'bool[,]' $W, $H
    $transparent = New-Object 'bool[,]' $W, $H

    $queue = New-Object System.Collections.Generic.Queue[System.Drawing.Point]

    # Seed from all 4 border edges
    for ($x = 0; $x -lt $W; $x++) {
        $queue.Enqueue([System.Drawing.Point]::new($x, 0))
        $queue.Enqueue([System.Drawing.Point]::new($x, $H - 1))
    }
    for ($y = 0; $y -lt $H; $y++) {
        $queue.Enqueue([System.Drawing.Point]::new(0, $y))
        $queue.Enqueue([System.Drawing.Point]::new($W - 1, $y))
    }

    while ($queue.Count -gt 0) {
        $p = $queue.Dequeue()
        if ($p.X -lt 0 -or $p.X -ge $W -or $p.Y -lt 0 -or $p.Y -ge $H) { continue }
        if ($visited[$p.X, $p.Y]) { continue }
        $visited[$p.X, $p.Y] = $true

        $c = $src.GetPixel($X0 + $p.X, $Y0 + $p.Y)
        $dr = [Math]::Abs($c.R - $BgR)
        $dg = [Math]::Abs($c.G - $BgG)
        $db = [Math]::Abs($c.B - $BgB)
        if ($dr -le $Tolerance -and $dg -le $Tolerance -and $db -le $Tolerance) {
            $transparent[$p.X, $p.Y] = $true
            $queue.Enqueue([System.Drawing.Point]::new($p.X + 1, $p.Y))
            $queue.Enqueue([System.Drawing.Point]::new($p.X - 1, $p.Y))
            $queue.Enqueue([System.Drawing.Point]::new($p.X, $p.Y + 1))
            $queue.Enqueue([System.Drawing.Point]::new($p.X, $p.Y - 1))
        }
    }

    # Find tight bounding box of non-transparent pixels
    $minX = $W; $minY = $H; $maxX = 0; $maxY = 0
    for ($y = 0; $y -lt $H; $y++) {
        for ($x = 0; $x -lt $W; $x++) {
            if (-not $transparent[$x, $y]) {
                $c = $src.GetPixel($X0 + $x, $Y0 + $y)
                $dst.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, $c.R, $c.G, $c.B))
                if ($x -lt $minX) { $minX = $x }
                if ($y -lt $minY) { $minY = $y }
                if ($x -gt $maxX) { $maxX = $x }
                if ($y -gt $maxY) { $maxY = $y }
            } else {
                $dst.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
            }
        }
    }

    $cw = $maxX - $minX + 1
    $ch = $maxY - $minY + 1
    $cropped = $dst.Clone([System.Drawing.Rectangle]::new($minX, $minY, $cw, $ch), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $cropped.Save($DstPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $cropped.Dispose()
    $dst.Dispose()
    $src.Dispose()
    Write-Host "Extracted boss sprite: $DstPath (${cw}x${ch})"
}

# 1. Sprites with AND-masks
Convert-SpriteWithMask "$archive\frodo\data\sprites\pistolfront.bmp" "$outSpr\frodo.png" 72 0 426
Convert-SpriteWithMask "$archive\frodo\data\sprites\monkey.bmp" "$outSpr\monkey.png" 81 0 920
Convert-SpriteWithMask "$archive\frodo\data\sprites\mdeath.bmp" "$outSpr\mdeath.png" 55 1 1092
Convert-SpriteWithMask "$archive\frodo\data\sprites\bullet.bmp" "$outSpr\bullet.png" 8 0 8

# 2. Extract KING BANANALATOR boss sprites cleanly from gameover.bmp & pause.bmp
# gameover.bmp has the flexing ape totally isolated on solid lavender (192, 192, 255)
Extract-FloodFillSprite "$archive\frodo\data\BackRounds\gameover.bmp" "$outSpr\boss_flex.png" 10 85 190 295 192 192 255 25

# pause.bmp has the roaring arms-up ape on hot magenta (255, 0, 255) touching a black top banner
$pSrc = [System.Drawing.Bitmap]::FromFile("$archive\frodo\data\BackRounds\pause.bmp")
$pw = 175; $ph = 260; $px0 = 235; $py0 = 248
$pDst = New-Object System.Drawing.Bitmap($pw, $ph, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$pVis = New-Object 'bool[,]' $pw, $ph
$pTrans = New-Object 'bool[,]' $pw, $ph
$pq = New-Object System.Collections.Generic.Queue[System.Drawing.Point]
# First mark all hot-magenta pixels transparent (never part of the ape)
for ($y = 0; $y -lt $ph; $y++) {
    for ($x = 0; $x -lt $pw; $x++) {
        $c = $pSrc.GetPixel($px0 + $x, $py0 + $y)
        if ($c.R -gt 220 -and $c.G -lt 40 -and $c.B -gt 220) {
            $pTrans[$x, $y] = $true
        }
    }
}
# Flood-fill pure black (0,0,0) only from the top banner row (y=0..16, x=0..pw-1) so black outlines stay intact except the banner bar
for ($x = 0; $x -lt $pw; $x++) {
    $c = $pSrc.GetPixel($px0 + $x, $py0)
    if ($c.R -lt 15 -and $c.G -lt 15 -and $c.B -lt 15) {
        $pq.Enqueue([System.Drawing.Point]::new($x, 0))
    }
}
while ($pq.Count -gt 0) {
    $pt = $pq.Dequeue()
    if ($pt.X -lt 0 -or $pt.X -ge $pw -or $pt.Y -lt 0 -or $pt.Y -ge 20) { continue }
    if ($pVis[$pt.X, $pt.Y]) { continue }
    $pVis[$pt.X, $pt.Y] = $true
    $c = $pSrc.GetPixel($px0 + $pt.X, $py0 + $pt.Y)
    if ($c.R -lt 15 -and $c.G -lt 15 -and $c.B -lt 15) {
        $pTrans[$pt.X, $pt.Y] = $true
        $pq.Enqueue([System.Drawing.Point]::new($pt.X + 1, $pt.Y))
        $pq.Enqueue([System.Drawing.Point]::new($pt.X - 1, $pt.Y))
        $pq.Enqueue([System.Drawing.Point]::new($pt.X, $pt.Y + 1))
    }
}
$minX = $pw; $minY = $ph; $maxX = 0; $maxY = 0
for ($y = 0; $y -lt $ph; $y++) {
    for ($x = 0; $x -lt $pw; $x++) {
        if (-not $pTrans[$x, $y]) {
            $c = $pSrc.GetPixel($px0 + $x, $py0 + $y)
            $pDst.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, $c.R, $c.G, $c.B))
            if ($x -lt $minX) { $minX = $x }
            if ($y -lt $minY) { $minY = $y }
            if ($x -gt $maxX) { $maxX = $x }
            if ($y -gt $maxY) { $maxY = $y }
        } else {
            $pDst.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
        }
    }
}
$pCrop = $pDst.Clone([System.Drawing.Rectangle]::new($minX, $minY, $maxX - $minX + 1, $maxY - $minY + 1), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$pCrop.Save("$outSpr\boss_roar.png", [System.Drawing.Imaging.ImageFormat]::Png)
$pCrop.Dispose(); $pDst.Dispose(); $pSrc.Dispose()
Write-Host "Extracted clean boss_roar.png ($($maxX - $minX + 1)x$($maxY - $minY + 1))"

# 3. Backgrounds
$bgMap = @{
    "frodo\data\BackRounds\title.bmp"               = "title.png"
    "frodo\data\BackRounds\menu.bmp"                = "menu.png"
    "frodo\data\BackRounds\Controls.bmp"            = "controls.png"
    "frodo\data\BackRounds\Credits.bmp"             = "credits.png"
    "frodo\data\BackRounds\pause.bmp"               = "pause.png"
    "frodo\data\BackRounds\gameover.bmp"            = "gameover.png"
    "frodo\data\BackRounds\background.bmp"          = "jungle.png"
    "background.bmp"                                = "andrew_did_nothing.png"
    "GAME BACKROUND\Sent\Forest bkrnd.bmp"          = "forest.png"
    "GAME BACKROUND\Sent\FutureBackround.bmp"       = "future.png"
    "GAME BACKROUND\Sent\InsideBP.bmp"              = "inside_bp.png"
    "GAME BACKROUND\Sent\Bannaplant OutsideBOSS.bmp"= "outside_bp.png"
    "GAME BACKROUND\Sent\BossBkrnd.bmp"             = "boss_arena.png"
}

foreach ($entry in $bgMap.GetEnumerator()) {
    $srcPath = Join-Path $archive $entry.Key
    $dstPath = Join-Path $outBg $entry.Value
    $img = [System.Drawing.Image]::FromFile($srcPath)
    $img.Save($dstPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $img.Dispose()
    Write-Host "Converted bg: $($entry.Value)"
}

# 4. Sounds
Copy-Item "$archive\frodo\data\Sounds\monkeydie.wav" "$outSfx\monkeydie.wav" -Force
Copy-Item "$archive\frodo\data\Sounds\Pistolshot.wav" "$outSfx\pistolshot.wav" -Force
Copy-Item "$archive\frodo\data\Sounds\herohit.wav" "$outSfx\herohit.wav" -Force
Copy-Item "$archive\frodo\data\Sounds\healthup.wav" "$outSfx\healthup.wav" -Force
Write-Host "Copied all 4 WAVs. Asset pipeline complete!"
