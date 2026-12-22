# Анимации для start.bat и stop.bat. Запуск: animation.ps1 start | python | stop
# start — звёздочки слетаются в надпись, под ней проступает Чешир,
# python — питон обползает надпись и скалит зубы,
# stop — ковбой выбивает надпись тремя выстрелами
param([string]$Name = 'start')

$pictures = @{
    start  = @'
*   *  *   *     *   *  *****   ***      * * *
*   *  *   *     *   *    *    *   *     * * *
*****   ****      ****    *    *   *      ***
*   *      *         *    *    *   *     * * *   *
*   *  ****          *    *     ***      * * *  *

       *   *    **    ***   *   *  *   *  *
       *   *   * *   *   *  *   *  *  **  *
        ****   * *   *****   ****  * * *  *
           *  *****  *   *      *  **  *
       ****   *   *  *   *      *  *   *  *
'@
    python = @'
****   *   *  *****  *   *   ***   *   *
*   *   * *     *    *   *  *   *  **  *
****     *      *    *****  *   *  * * *
*        *      *    *   *  *   *  *  **
*        *      *    *   *   ***   *   *
'@
    stop   = @'
 ***     **   *   *   ***    ****  *
*   *   * *   *  **  *   *  *      *
*****   * *   * * *  *   *  *      *
*   *  *****  **  *  *   *  *
*   *  *   *  *   *   ***    ****  *
'@
}

# Головы питона: ползёт вправо, вверх, влево; смотрит на нас; скалится.
# o и 0 — глаз и зрачок, ~ — пасть, V и A — зубы
$heads = @{
    right = @'
 .---.
(   0o)
 '---'
'@
    up    = @'
 .---.
(0   0)
 '---'
'@
    left  = @'
 .---.
(o0   )
 '---'
'@
    front = @'
    .-------.
  .'         '.
 /  ooo   ooo  \
|   o0o   o0o   |
|               |
 \     . .     /
  '.  _____  .'
    '-------'
'@
    grin  = @'
    .-------.
  .'         '.
 /  o\\   //o  \
|   o0\   /0o   |
|      . .      |
| ~~~~~~~~~~~~~ |
| VVVVVVVVVVVVV |
 \ V~~~~~~~~~V /
  \ AAAAAAAAA /
   '---------'
'@
}

function Show-Python($word) {
    $width = 70; $height = 21; $wordX = 10; $wordY = 11
    if ([Console]::WindowWidth -le $width -or [Console]::WindowHeight -le $height + 2) { throw 'Окно слишком маленькое' }
    [Console]::CursorVisible = $false

    # Путь: волной под надписью, вверх справа от неё и назад над ней. Шаг по вертикали вдвое длиннее
    $path = New-Object Collections.Generic.List[object]
    for ($x = -8; $x -lt 56; $x++) { $path.Add(@($x, (18 + [Math]::Sin($x / 3.5)), 'right')) }
    for ($a = 0.0; $a -lt 3.14; $a += 0.11) {
        $path.Add(@((56 + 8 * [Math]::Sin($a)), (12.8 + 5.2 * [Math]::Cos($a)), 'up'))
    }
    for ($x = 56; $x -ge 31; $x--) { $path.Add(@($x, (7.6 - 0.7 * [Math]::Sin((56 - $x) / 4)), 'left')) }
    for ($y = 7.0; $y -ge 3; $y -= 0.5) { $path.Add(@(30, $y, 'up')) }  # поднимает голову
    $length = 88

    # Цвет клетки: буква + 16 * фон (номера цветов консоли)
    $cyan = 11; $scale = 10 + 16 * 2; $spotted = 2 + 16 * 14; $eye = 0 + 16 * 14; $mouth = 15 + 16 * 4; $red = 12
    $cells = $width * $height
    $shownChars = (' ' * $cells).ToCharArray()
    $shownColors = New-Object 'int[]' $cells

    # Кадр: голова в точке пути $at, сама голова $face, язык $tongue строк вниз (или вперёд, пока ползёт)
    function Show-Frame($at, $face, $headX, $headY, $tongue) {
        $chars = (' ' * $cells).ToCharArray()
        $colors = New-Object 'int[]' $cells

        # Буквы появляются, когда голова проползает под ними
        $open = if ($at -lt 64) { $path[$at][0] - 1 } else { $width }
        for ($r = 0; $r -lt $word.Count; $r++) {
            for ($c = 0; $c -lt $word[$r].Length -and $c + $wordX -le $open; $c++) {
                if ($word[$r][$c] -eq '*') {
                    $i = ($r + $wordY) * $width + $c + $wordX
                    $chars[$i] = '*'; $colors[$i] = $cyan
                }
            }
        }

        # Тело: сначала вся толщина, потом узор по середине. К хвосту сужается
        for ($pass = 0; $pass -lt 2; $pass++) {
            for ($n = [Math]::Min($length, $at); $n -ge 0; $n--) {
                $p = $path[$at - $n]
                $x0 = [int]$p[0]; $y0 = [int]$p[1]
                $rest = $length - $n
                if ($pass) {
                    if ($rest -lt 10 -or $n % 8 -gt 3) { continue }
                    $half = 0; $tall = 0
                    $char = ' '; $color = $spotted
                } else {
                    $half = if ($rest -gt 18) { 2 } elseif ($rest -gt 6) { 1 } else { 0 }
                    $tall = if ($rest -gt 18) { 1 } else { 0 }
                    $char = ':'; $color = $scale
                }
                for ($dy = -$tall; $dy -le $tall; $dy++) {
                    $y = $y0 + $dy
                    $w = if ($dy) { $half - 1 } else { $half }
                    for ($x = $x0 - $w; $x -le $x0 + $w; $x++) {
                        if ($x -ge 0 -and $x -lt $width -and $y -ge 0 -and $y -lt $height) {
                            $chars[$y * $width + $x] = $char; $colors[$y * $width + $x] = $color
                        }
                    }
                }
            }
        }

        # Голова и язык
        $picture = $heads[$face] -split "`r?`n"
        for ($r = 0; $r -lt $picture.Count; $r++) {
            $row = $picture[$r]
            for ($c = $row.Length - $row.TrimStart().Length; $c -lt $row.Length; $c++) {
                $x = $headX + $c; $y = $headY + $r
                if ($x -ge 0 -and $x -lt $width -and $y -ge 0 -and $y -lt $height) {
                    $char = $row[$c]; $color = $scale
                    if ($char -ceq 'o') { $char = ' '; $color = $eye }
                    elseif ($char -eq '0') { $char = '|'; $color = $eye }
                    elseif ('~VA'.Contains($char)) { $color = $mouth; if ($char -eq '~') { $char = ' ' } }
                    $chars[$y * $width + $x] = $char; $colors[$y * $width + $x] = $color
                }
            }
        }
        if ($tongue) {
            $marks = @(switch ($face) {
                'right' { @(6, 1, '-'), @(7, 1, '<') }
                'up'    { , @(3, -1, 'Y') }
                'left'  { @(-1, 1, '-'), @(-2, 1, '>') }
                default {
                    for ($r = 0; $r -lt $tongue; $r++) { , @(8, (7 + $r), '|') }
                    @(7, (7 + $tongue), '/'), @(9, (7 + $tongue), '\')
                }
            })
            foreach ($m in $marks) {
                $x = $headX + $m[0]; $y = $headY + $m[1]
                if ($x -ge 0 -and $x -lt $width) {
                    $i = $y * $width + $x
                    $chars[$i] = $m[2]; $colors[$i] = $colors[$i] -band 240 -bor $red
                }
            }
        }

        # Выводим только то, что изменилось, кусками одного цвета
        for ($i = 0; $i -lt $cells; $i++) {
            if ($chars[$i] -ceq $shownChars[$i] -and $colors[$i] -eq $shownColors[$i]) { continue }
            $from = $i; $end = $i - $i % $width + $width
            while ($i + 1 -lt $end -and $colors[$i + 1] -eq $colors[$from] -and
                   ($chars[$i + 1] -cne $shownChars[$i + 1] -or $colors[$i + 1] -ne $shownColors[$i + 1])) { $i++ }
            [Console]::SetCursorPosition($from % $width, [Math]::Floor($from / $width))
            [Console]::ResetColor()
            [Console]::ForegroundColor = $colors[$from] -band 15
            if ($colors[$from] -gt 15) { [Console]::BackgroundColor = $colors[$from] -shr 4 }
            [Console]::Write($chars, $from, $i - $from + 1)
        }
        [Array]::Copy($chars, $shownChars, $cells)
        [Array]::Copy($colors, $shownColors, $cells)
    }

    # Выползает и ползёт
    for ($at = 0; $at -lt $path.Count; $at += 2) {
        $p = $path[$at]
        Show-Frame $at $p[2] ([int]$p[0] - 3) ([int]$p[1] - 1) ($at % 24 -lt 10)
        Start-Sleep -Milliseconds 30
    }
    # Смотрит на нас
    $at = $path.Count - 1
    Show-Frame $at 'front' 22 1 0; Start-Sleep -Milliseconds 500
    # Высовывает язык
    foreach ($t in 1, 2, 1, 0, 1, 2, 1, 2, 1, 0) { Show-Frame $at 'front' 22 1 $t; Start-Sleep -Milliseconds 90 }
    Start-Sleep -Milliseconds 300
    # Скалит зубы
    Show-Frame $at 'grin' 22 0 0; Start-Sleep -Milliseconds 1500
    [Console]::SetCursorPosition(0, $height)
}

# Картинки из цветных точек: одна буква — одна точка.
# Цвета точек: номер цвета — место буквы в $codes, точка — пусто
$codes = '.HhSseMRVCcBYLJjTtGgWKDOPQFAXZUINqiEnovkmpa'
$palette = '', '150;98;48', '70;40;22', '238;190;148', '190;138;100', '35;25;25', '92;52;24', '205;45;45', '104;62;32',
    '150;185;225', '92;125;170', '58;34;20', '245;205;70', '165;100;48', '58;90;155', '42;66;118', '112;66;32', '55;32;18',
    '200;205;215', '125;130;140', '235;222;190', '60;130;60', '196;150;86', '250;190;70', '240;130;50', '205;80;50',
    '255;255;255', '255;235;120', '255;160;40', '150;150;155',
    '178;176;184', '122;120;130', '70;68;78', '45;195;225', '25;120;160', '70;215;160', '25;135;140',
    '170;240;120', '10;10;14', '238;220;150', '150;122;66', '210;95;140', '205;150;145'
function Get-Color([char]$code) { $codes.IndexOf($code) }
$up = [string][char]0x2580; $down = [string][char]0x2584; $esc = [string][char]27

# Кладёт картинку в $base: место — в точках
function Add-Picture($picture, $left, $top) {
    $rows = $picture -split "`r?`n"
    for ($r = 0; $r -lt $rows.Count; $r++) {
        for ($c = 0; $c -lt $rows[$r].Length; $c++) {
            $color = $codes.IndexOf($rows[$r][$c])
            if ($color) { $base[($top + $r) * $width + $left + $c] = $color }
        }
    }
}

# Выводит из кадра $px то, чего ещё нет на экране ($shown). Место — в клетках окна, в клетке две точки: верхняя и нижняя
function Show-Pixels($left, $top) {
    $out = New-Object Text.StringBuilder
    for ($y = 0; $y -lt $height; $y += 2) {
        $next = -1; $last = ''
        for ($x = 0; $x -lt $width; $x++) {
            $i = $y * $width + $x; $j = $i + $width
            $a = $px[$i]; $b = $px[$j]
            if ($a -eq $shown[$i] -and $b -eq $shown[$j]) { continue }
            if ($x -ne $next) { [void]$out.Append("$esc[$($top + $y / 2 + 1);$($left + $x + 1)H") }
            $next = $x + 1
            $style = if ($a -and $b) { "$esc[38;2;$($palette[$a]);48;2;$($palette[$b])m" }
                     elseif ($a -or $b) { "$esc[0;38;2;$($palette[$a + $b])m" }
                     else { "$esc[0m" }
            if ($style -ne $last) { [void]$out.Append($style); $last = $style }
            [void]$out.Append($(if ($a) { $up } elseif ($b) { $down } else { ' ' }))
        }
    }
    [Console]::Write($out.ToString() + "$esc[0m")
    [Array]::Copy($px, $shown, $cells)
}

$cowboy = @'
.......HHH..HHH.......
......HHHHHHHHHH......
......HHHHHHHHHH......
......HHHHHHHHHH......
......hhhhhhhhhh......
HH....HHHHHHHHHH....HH
.HHHHHHHHHHHHHHHHHHHH.
...HHHHHHHHHHHHHHHH...
......ssssssssss......
......SSFeSSFeSS......
......SSFeSSFeSS......
......SSSSSssSSS......
......SSMMMMMMMM......
......SMMSSSSSMM......
.......SSSSSSSS.......
......RRRRRRRRRR......
....VVRRRRRRRRRRVV....
...VVVVCRRRRRRCVVVV...
...VVVVCCRRRRCCVVVV...
...VVVVVCCRRCCVVVVV...
....VVVVCCCCCCVVVV....
....VVVVCCCCCCVVVV....
....VVVVCCCCCCVVVV....
....VVVVCCCCCCVVVV....
....BBBBBBYYBBBBBB....
...BBBBBBBYYBBBBBBB...
..LLLJJJJJJJJJJJJLLL..
..LLLJJJJJJJJJJJJLLL..
..LLLJJJJJjjJJJJJLLL..
..LLLJJJJj..jJJJJLLL..
...LLJJJJ....JJJJLL...
....JJJJj....jJJJJ....
....JJJJ......JJJJ....
...JJJJj......jJJJJ...
...JJJJ........JJJJ...
...TTTT........TTTT...
...TTTT........TTTT...
..TTTTT........TTTTT..
.TTTTTT........TTTTTT.
.tttttt........tttttt.
'@
$cactus = @'
....KK....
...KKKK...
...KKKK...
K..KKKK...
KK.KKKK..K
KK.KKKK.KK
KK.KKKK.KK
KKKKKKK.KK
.KKKKKKKKK
...KKKKKK.
...KKKK...
...KKKK...
...KKKK...
...KKKK...
'@

function Show-Cowboy($word) {
    $width = 78; $height = 42  # в точках: в клетке окна их две, одна над другой
    if (-not $Host.UI.SupportsVirtualTerminal) { throw 'Нужно окно с RGB' }
    if ([Console]::WindowWidth -le $width -or [Console]::WindowHeight -le $height / 2 + 2) { throw 'Окно слишком маленькое' }
    [Console]::CursorVisible = $false

    $skin = Get-Color 'S'; $sleeve = Get-Color 'C'; $fold = Get-Color 'c'; $metal = Get-Color 'G'; $drum = Get-Color 'g'; $grip = Get-Color 'W'
    $white = Get-Color 'F'; $light = Get-Color 'A'; $fire = Get-Color 'X'; $smoke = Get-Color 'Z'; $gold = Get-Color 'Y'

    $cells = $width * $height
    $base = New-Object 'int[]' $cells   # всё, что не двигается
    $px = New-Object 'int[]' $cells     # собираемый кадр
    $shown = New-Object 'int[]' $cells  # что уже на экране

    # Закат, кактус, песок, ковбой
    $bodyX = 2
    for ($y = 28; $y -lt 40; $y++) {
        $half = [int][Math]::Sqrt(144 - (39.5 - $y) * (39.5 - $y))
        $color = Get-Color $(if ($y -lt 32) { 'O' } elseif ($y -lt 36) { 'P' } else { 'Q' })
        for ($x = 58 - $half; $x -le 58 + $half; $x++) { $base[$y * $width + $x] = $color }
    }
    Add-Picture $cactus 62 26
    for ($i = 40 * $width; $i -lt $cells; $i++) { $base[$i] = Get-Color 'D' }
    Add-Picture $cowboy $bodyX 0

    function Add-Line($x0, $y0, $x1, $y1, $size, $color) {
        $steps = [Math]::Max(1, [Math]::Ceiling([Math]::Max([Math]::Abs($x1 - $x0), [Math]::Abs($y1 - $y0))))
        for ($s = 0; $s -le $steps; $s++) {
            $cx = [int]($bodyX + $x0 + ($x1 - $x0) * $s / $steps)
            $cy = [int]($y0 + ($y1 - $y0) * $s / $steps)
            for ($y = $cy; $y -lt $cy + $size; $y++) {
                for ($x = [Math]::Max(0, $cx); $x -lt $cx + $size; $x++) { $px[$y * $width + $x] = $color }
            }
        }
    }

    # Рука: локоть, кисть, наклон пистолета (0 — вперёд, 90 — вниз), пистолет в руке или в кобуре
    function Add-Arm($shoulderX, $shoulderY, $holsterX, $arm) {
        $ex, $ey, $hx, $hy, $angle, $drawn = $arm
        if (-not $drawn) { Add-Line $holsterX 23 $holsterX 25 2 $grip }
        Add-Line $shoulderX ($shoulderY + 1) $ex ($ey + 1) 3 $fold
        Add-Line $ex ($ey + 1) $hx ($hy + 1) 3 $fold
        Add-Line $shoulderX $shoulderY $ex $ey 3 $sleeve
        Add-Line $ex $ey $hx $hy 3 $sleeve
        if ($drawn) {
            $cos = [Math]::Cos($angle * [Math]::PI / 180); $sin = [Math]::Sin($angle * [Math]::PI / 180)
            Add-Line ($hx + 1) ($hy + 1) ($hx + 1 - 2 * $sin) ($hy + 1 + 2 * $cos) 2 $grip
            Add-Line ($hx + 3 * $cos) ($hy + 3 * $sin) ($hx + 5 * $cos) ($hy + 5 * $sin) 3 $drum
            Add-Line ($hx + 2 * $cos) ($hy + 2 * $sin) ($hx + 10 * $cos) ($hy + 10 * $sin) 2 $metal
        }
        Add-Line $hx $hy $hx $hy 3 $skin
    }

    # Кадр: левая и правая рука и отдельные точки (x, y, цвет) поверх
    function Show-Scene($left, $right, $dots) {
        [Array]::Copy($base, $px, $cells)
        Add-Arm 17 17 18 $right
        Add-Arm 2 17 2 $left
        foreach ($d in $dots) {
            $x = [int]$d[0]; $y = [int]$d[1]
            if ($x -ge 0 -and $x -lt $width -and $y -ge 0 -and $y -lt 40) { $px[$y * $width + $x] = $d[2] }
        }
        Show-Pixels 0 0
    }

    function Move-Arms($left, $right, $newLeft, $newRight, $frames) {
        for ($f = 1; $f -le $frames; $f++) {
            $t = 1 - [Math]::Pow(1 - $f / $frames, 2)
            $l = @(for ($k = 0; $k -lt 5; $k++) { $left[$k] + ($newLeft[$k] - $left[$k]) * $t }) + $newLeft[5]
            $r = @(for ($k = 0; $k -lt 5; $k++) { $right[$k] + ($newRight[$k] - $right[$k]) * $t }) + $newRight[5]
            Show-Scene $l $r @()
            Start-Sleep -Milliseconds 20
        }
    }

    $restL = -2, 22, -2, 27, 90, 0;  $restR = 21, 22, 21, 27, 90, 0
    $gripL = -2, 20, 1, 23, 90, 0;   $gripR = 22, 20, 18, 23, 90, 0
    $pullL = -2, 21, 3, 18, 60, 1;   $pullR = 22, 21, 19, 17, 60, 1
    $aimL = 8, 23, 19, 22, 0, 1;     $aimR = 21, 17, 24, 15, 0, 1
    $blowR = 24, 21, 19, 21, -90, 1

    # Стоит, кладёт руки на пистолеты, выхватывает
    Show-Scene $restL $restR @(); Start-Sleep -Milliseconds 600
    Move-Arms $restL $restR $gripL $gripR 4
    Start-Sleep -Milliseconds 350
    Move-Arms $gripL $gripR $pullL $pullR 4
    Move-Arms $pullL $pullR $aimL $aimR 5
    Start-Sleep -Milliseconds 350

    # Три выстрела по очереди, каждый выбивает свой слог: столбцы надписи с первого по последний
    $wordX = 40; $wordY = 10
    foreach ($shot in @('right', 0, 5), @('left', 6, 19), @('right', 20, 40)) {
        $hand = if ($shot[0] -eq 'left') { $aimL } else { $aimR }
        $gunX = $bodyX + $hand[2] + 12; $gunY = $hand[3]
        $stars = @(for ($r = 0; $r -lt $word.Count; $r++) {
            for ($c = $shot[1]; $c -le $shot[2] -and $c -lt $word[$r].Length; $c++) {
                if ($word[$r][$c] -eq '*') { , @(($wordX + $c), ($wordY + 2 * $r)) }
            }
        })
        $size = $stars | ForEach-Object { $_[0] } | Measure-Object -Minimum -Maximum
        $hitX = ($size.Minimum + $size.Maximum) / 2; $hitY = $wordY + 4.5

        for ($f = 0; $f -lt 14; $f++) {
            $dots = New-Object Collections.Generic.List[object]
            # Дымок из ствола
            for ($k = 0; $k -lt [Math]::Min(4, $f - 2); $k++) {
                $dots.Add(@(($gunX + [Math]::Sin($f / 2 + $k)), ($gunY - ($f - 2) * 0.6 - $k), $smoke))
            }
            # Вспышка
            if ($f -lt 2) {
                for ($k = 0; $k -lt 5 - 2 * $f; $k++) {
                    for ($h = -2 + [Math]::Floor(($k + 1) / 2); $h -le 3 - [Math]::Floor(($k + 1) / 2); $h++) {
                        $dots.Add(@(($gunX + $k), ($gunY + $h), $(if ($k -lt 2 -and $h -ge 0 -and $h -le 1) { $white } elseif ($k -lt 3) { $light } else { $fire })))
                    }
                }
            }
            # Пуля
            if ($f -ge 1 -and $f -lt 4) {
                for ($k = 0; $k -lt 6; $k++) {
                    $t = ($f - 0.08 * $k) / 4
                    $dots.Add(@(($gunX + ($hitX - $gunX) * $t), ($gunY + ($hitY - $gunY) * $t), $(if ($k) { $light } else { $white })))
                }
            }
            # Слог разлетается из точки попадания
            if ($f -ge 4) {
                $t = 1 - [Math]::Pow(1 - ($f - 3) / 10, 3)
                $color = if ($f -lt 6) { $white } elseif ($f -lt 9) { $light } else { $gold }
                foreach ($s in $stars) {
                    $x = $hitX + ($s[0] - $hitX) * $t; $y = [int]($hitY + ($s[1] - $hitY) * $t)
                    $dots.Add(@($x, $y, $color)); $dots.Add(@($x, ($y + 1), $color))
                }
                if ($f -lt 8) {
                    for ($k = 0; $k -lt 12; $k++) {
                        $a = $k * [Math]::PI / 6; $far = 3 + 2.5 * ($f - 4)
                        $dots.Add(@(($hitX + $far * 1.3 * [Math]::Cos($a)), ($hitY + $far * [Math]::Sin($a)), $fire))
                    }
                }
            }
            # Отдача
            $kick = if ($f -lt 2) { 0 } else { 28 * [Math]::Pow(0.72, $f - 2) }
            $kicked = $hand[0], $hand[1], ($hand[2] - $kick / 12), ($hand[3] - $kick / 14), (-$kick), 1
            if ($shot[0] -eq 'left') { Show-Scene $kicked $aimR $dots } else { Show-Scene $aimL $kicked $dots }
            Start-Sleep -Milliseconds 20
        }
        foreach ($s in $stars) { foreach ($y in $s[1], ($s[1] + 1)) { $base[$y * $width + $s[0]] = $gold } }
        Start-Sleep -Milliseconds 120
    }

    # Один пистолет убирает, со второго сдувает дым
    Move-Arms $aimL $aimR $pullL $blowR 6
    Move-Arms $pullL $blowR $gripL $blowR 4
    Move-Arms $gripL $blowR $restL $blowR 3
    for ($f = 0; $f -lt 22; $f++) {
        $dots = @(for ($k = 0; $k -lt 7; $k++) {
            $far = $f - 1.5 * $k
            if ($far -ge 0 -and $far -lt 14) { , @(($bodyX + 20 + $far), (10 - $far * 0.25 + (1 + $far / 8) * [Math]::Sin($k * 2.1 + $far / 3)), $smoke) }
        })
        Show-Scene $restL $blowR $dots
        Start-Sleep -Milliseconds 30
    }
    Start-Sleep -Milliseconds 900
    [Console]::SetCursorPosition(0, $height / 2)
}

$cheshire = @'
....................q..........q....................
.NN............q...qqq........qqq...q............NN.
..NNNN.........qq...qq.e....e.qq...qq.........NNNN..
..NaaNNN......I.qqeeqqqeeIIeeqqqeeqq.I......NNNaaN..
..NNaaaNNN...N.IIqqeeqqeeIIeeqqeeqqII.N...NNNaaaNN..
...NaaaaaNNII.NIIqqeeqqeeIIeeqqeeqqIIN.IINNaaaaaN...
...NaaaaaaNIIIqqqIqqeeqeeIIeeqeeqqIqqqIIINaaaaaaN...
...NNaaaaNNIqqqeeeIqqeqqeIIeqqeqqIeeeqqqINNaaaaNN...
...NNaIIIIIqqeennneeIIIIIIIIIIIIeennneeqqIIIIIaNN...
....NaNIIeqUennEvEnneUUUUUUUUUUennEvEnneUqeIINaN....
....NNNNIeeUenFEvEEneUUUUUUUUUUenFEvEEneUeeINNNN....
...INNemeIUenEFvvvEEneUUUUUUUUenEFvvvEEneUIemeNNI...
.IIIIIekeIUenEEvvvEEneUUUUUUUUenEEvvvEEneUIekeIIIII.
..qiiIemmeUenEovvvoEneUUUUUUUUenEovvvoEneUemmeIiiq..
...NNNekkeIUenoovooneUUUUUUUUUUenoovooneUIekkeNNN...
....NNNekmeUennEvEnneUUUUUUUUUUennEvEnneUemkeNNN....
...NNNNekkkeUeennneeUUUUUUUUUUUUeennneeUekkkeNNNN...
..qiiIIIekmmeeUeeeUUUUUppppppUUUUUeeeUeemmkeIIIiiq..
.IIIIIIIIekkkkeeUUUUUUUUppppUUUUUUUUeekkkkeIIIIIIII.
...INNNNNeekmkkkeeeUUUUUUNNUUUUUUeeekkkmkeeNNNNNI...
.......NNNeekkkmkmkeeeeeeeeeeeeeekmkmkkkeeNNN.......
......NIIIIIekmkkmkkmkkmkkkkmkkmkkmkkmkeIIIIIN......
......IIiiNNNeekkmkkmkkmkkkkmkkmkkmkkeeNNNiiII......
...........NNIIeemkkmkkmkkkkmkkmkkmeeIINN...........
...........qiIINNeeemkkmkkkkmkkmeeeNNIIiq...........
...........qI..NIINNeeeeeeeeeeeeNNIIN..Iq...........
...............II..Ii.NI.II.IN.iI..II...............
...................I...I.II.I...I...................
'@

# Сначала улыбка, потом глаза, потом весь кот. Место — в клетках окна
function Show-Cheshire($left, $top) {
    $picture = $cheshire -split "`r?`n"
    $width = $picture[0].Length; $height = $picture.Count
    $cells = $width * $height
    $base = New-Object 'int[]' $cells
    $px = New-Object 'int[]' $cells
    $shown = New-Object 'int[]' $cells
    Add-Picture $cheshire 0 0

    # Из чего что состоит
    $smile = New-Object Collections.Generic.List[int]; $eyes = New-Object Collections.Generic.List[int]; $fur = New-Object Collections.Generic.List[int]
    for ($i = 0; $i -lt $cells; $i++) {
        $code = $codes[$base[$i]]
        if ('km'.IndexOf($code) -ge 0) { $smile.Add($i) }
        elseif ('EnovF'.IndexOf($code) -ge 0) { $eyes.Add($i) }
        elseif ($base[$i]) { $fur.Add($i) }
    }
    $middle = ($width - 1) / 2
    $rows = $eyes | ForEach-Object { [Math]::Floor($_ / $width) } | Measure-Object -Minimum -Maximum
    $eyeY = ($rows.Minimum + $rows.Maximum) / 2; $eyeHalf = ($rows.Maximum - $rows.Minimum) / 2

    # Улыбка растягивается от середины к ушам
    for ($f = 1; $f -le 10; $f++) {
        foreach ($i in $smile) { if ([Math]::Abs($i % $width - $middle) -le $middle * $f / 10) { $px[$i] = $base[$i] } }
        Show-Pixels $left $top; Start-Sleep -Milliseconds 30
    }
    Start-Sleep -Milliseconds 350

    # Открываются глаза
    for ($f = 0; $f -le 4; $f++) {
        foreach ($i in $eyes) { if ([Math]::Abs([Math]::Floor($i / $width) - $eyeY) -le $eyeHalf * $f / 4 + 0.5) { $px[$i] = $base[$i] } }
        Show-Pixels $left $top; Start-Sleep -Milliseconds 40
    }
    Start-Sleep -Milliseconds 350

    # Проступает кот
    $fur = @($fur | Sort-Object { Get-Random })
    for ($f = 0; $f -lt 16; $f++) {
        for ($k = [int]($fur.Count * $f / 16); $k -lt [int]($fur.Count * ($f + 1) / 16); $k++) { $px[$fur[$k]] = $base[$fur[$k]] }
        Show-Pixels $left $top; Start-Sleep -Milliseconds 30
    }
    Start-Sleep -Milliseconds 400

    # Подмигивает правым глазом
    $lid = Get-Color 'e'; $skin = Get-Color 'I'
    foreach ($f in 2, 0, 0, 2, 4) {
        foreach ($i in $eyes) {
            if ($i % $width -gt $middle) {
                $far = [Math]::Abs([Math]::Floor($i / $width) - $eyeY)
                $px[$i] = if ($f -and $far -le $eyeHalf * $f / 4 + 0.5) { $base[$i] } elseif ($far -le 0.5) { $lid } else { $skin }
            }
        }
        Show-Pixels $left $top; Start-Sleep -Milliseconds 70
    }
}

function Show-Stars($lines) {
    $left = 4
    $top = 2
    $width = ($lines | Measure-Object -Property Length -Maximum).Maximum + 2 * $left
    $height = $lines.Count + 2 * $top
    $frames = 32
    $flight = 20
    $rnd = New-Object Random

    $stars = for ($r = 0; $r -lt $lines.Count; $r++) {
        for ($c = 0; $c -lt $lines[$r].Length; $c++) {
            if ($lines[$r][$c] -eq '*') {
                [pscustomobject]@{
                    X = $c + $left; Y = $r + $top
                    FromX = $rnd.Next($width); FromY = $rnd.Next($height)
                    Delay = $rnd.Next($frames - $flight)
                }
            }
        }
    }

    if ([Console]::WindowWidth -le $width -or [Console]::WindowHeight -le $height + 2) { throw 'Окно слишком маленькое' }
    [Console]::CursorVisible = $false
    [Console]::ForegroundColor = 'Yellow'

    # Полёт: кадр собирается целиком и выводится за раз, чтобы не мерцало
    for ($f = 0; $f -le $frames; $f++) {
        $canvas = (' ' * ($width * $height)).ToCharArray()
        foreach ($s in $stars) {
            $t = [Math]::Min(1, [Math]::Max(0, ($f - $s.Delay) / $flight))
            $ease = 1 - [Math]::Pow(1 - $t, 3)
            $x = [int]($s.FromX + ($s.X - $s.FromX) * $ease)
            $y = [int]($s.FromY + ($s.Y - $s.FromY) * $ease)
            $canvas[$y * $width + $x] = if ($t -ge 1) { '*' } elseif ($t -gt 0.3) { '+' } else { '.' }
        }
        $text = New-Object string (, $canvas)
        $rows = for ($y = 0; $y -lt $height; $y++) { $text.Substring($y * $width, $width) }
        [Console]::SetCursorPosition(0, 0)
        [Console]::Write($rows -join "`r`n")
        Start-Sleep -Milliseconds 25
    }

    # Блик: белая полоса проходит по надписи наискосок
    $diagonals = $stars | Group-Object { $_.X + $_.Y } -AsHashTable
    for ($d = 0; $d -lt $width + $height + 5; $d++) {
        foreach ($step in @(@($d, 'White'), @(($d - 5), 'Yellow'))) {
            [Console]::ForegroundColor = $step[1]
            foreach ($s in $diagonals[$step[0]]) {
                [Console]::SetCursorPosition($s.X, $s.Y)
                [Console]::Write('*')
            }
        }
        Start-Sleep -Milliseconds 10
    }

    # Под надписью — Чешир, если хватает места
    $cat = $cheshire -split "`r?`n"; $catRows = $cat.Count / 2; $catTop = $top + $lines.Count + 1
    if ($Host.UI.SupportsVirtualTerminal -and [Console]::WindowHeight -ge $catTop + $catRows + 2) {
        Show-Cheshire ([int](($width - $cat[0].Length) / 2)) $catTop
        $height = $catTop + $catRows
    }
    [Console]::SetCursorPosition(0, $height)
}

$lines = $pictures[$Name] -split "`r?`n"
try {
    [Console]::Clear()
    switch ($Name) {
        'python' { Show-Python $lines }
        'stop' { Show-Cowboy $lines }
        default { Show-Stars $lines }
    }
}
catch {
    # Окно маленькое или вывод идёт не в консоль: просто надпись
    $pictures[$Name]
}
finally {
    [Console]::ResetColor()
    try { [Console]::CursorVisible = $true } catch {}
}
