#Requires -Version 5.1
<#
.SYNOPSIS
Builds the CENG471 PowerPoint deck from the adjacent slides.md using desktop PowerPoint.
.PARAMETER OutFile
Destination .pptx path. Relative paths are resolved from the caller's current directory.
Defaults to CENG471_ID17_slides.pptx alongside the script.
#>
[CmdletBinding()]
param(
    [string] $OutFile = ''
)

Set-StrictMode -Version Latest
if (-not $OutFile) { $OutFile = Join-Path $PSScriptRoot 'CENG471_ID17_slides.pptx' }
$ErrorActionPreference = 'Stop'

function Convert-InlineMarkdown {
    param([string] $Text, [switch] $KeepLinkTargets)

    $linkReplacement = '$1'
    if ($KeepLinkTargets) {
        $linkReplacement = '$1 ($2)'
    }
    $Text -replace '\[([^\]]+)\]\(([^)]+)\)', $linkReplacement -replace '\*\*([^*]+)\*\*', '$1' -replace '`([^`]+)`', '$1'
}

function Read-SlideMarkdown {
    param([string] $Path, [string] $FigureDirectory)

    $allowedFigures = @(
        'comparison.png', 'roi.png', 'gui_compare.png', 'gui_single.png',
        'example_success.png', 'example_failure.png', 'example_false_alarm.png'
    )
    $current = $null
    $readingNotes = $false

    # Numbered level-two headings start slides. Notes continue until the next heading.
    foreach ($line in Get-Content -LiteralPath $Path -Encoding UTF8) {
        if ($line -match '^##\s+\d+\.\s+(.+?)\s*$') {
            if ($null -ne $current) {
                $current
            }
            $current = [pscustomobject]@{
                Title = Convert-InlineMarkdown ($Matches[1] -replace '\s+\(\d+:\d{2}\)$', '')
                Bullets = [System.Collections.Generic.List[string]]::new()
                Notes = [System.Collections.Generic.List[string]]::new()
                FigurePath = $null
            }
            $readingNotes = $false
        } elseif ($null -eq $current) {
            continue
        } elseif ($line -match '^Figure:\s*(.+?)\s*$') {
            $fileName = $Matches[1]
            if ($fileName -notin $allowedFigures -or $null -ne $current.FigurePath) {
                throw "Invalid or duplicate figure '$fileName' on slide '$($current.Title)'."
            }
            $current.FigurePath = Join-Path $FigureDirectory $fileName
            if (-not (Test-Path -LiteralPath $current.FigurePath -PathType Leaf)) {
                throw "Figure not found: $($current.FigurePath)"
            }
        } elseif ($line -match '^\*\*Speaker notes\.\*\*\s*(.*)$') {
            $current.Notes.Add((Convert-InlineMarkdown $Matches[1] -KeepLinkTargets))
            $readingNotes = $true
        } elseif ($readingNotes) {
            $current.Notes.Add((Convert-InlineMarkdown $line -KeepLinkTargets))
        } elseif ($line -match '^\s*-\s+(.+?)\s*$') {
            $current.Bullets.Add((Convert-InlineMarkdown $Matches[1]))
        } elseif ($line.Trim().Length -gt 0) {
            throw "Unexpected content on slide '$($current.Title)': $line"
        }
    }
    if ($null -ne $current) {
        $current
    }
}

function Set-TextStyle {
    param($Frame, [int] $FontSize, [int] $Color)

    $Frame.AutoSize = 0 # msoAutoSizeNone
    $Frame.WordWrap = -1
    $Frame.MarginTop = 0
    $Frame.MarginBottom = 0
    $Frame.MarginLeft = 0
    $Frame.MarginRight = 0
    $Frame.TextRange.Font.Name = 'Arial'
    $Frame.TextRange.Font.Size = $FontSize
    $Frame.TextRange.Font.Fill.ForeColor.RGB = $Color
}

function Set-SpeakerNotes {
    param($Slide, [string] $Notes)

    $placeholders = $Slide.NotesPage.Shapes.Placeholders
    for ($index = 1; $index -le $placeholders.Count; $index++) {
        $placeholder = $placeholders.Item($index)
        if ($placeholder.PlaceholderFormat.Type -eq 2) { # ppPlaceholderBody
            $placeholder.TextFrame.TextRange.Text = $Notes
            return
        }
    }
    throw "Could not locate the notes body on slide $($Slide.SlideIndex)."
}

function Add-DeckSlide {
    param($Presentation, $Content, [int] $Index)

    # All dimensions are in points on a 960 x 540 canvas.
    $slide = $Presentation.Slides.Add($Index, 11) # ppLayoutTitleOnly
    $slide.FollowMasterBackground = 0
    $slide.DisplayMasterShapes = 0
    $slide.Background.Fill.Solid()
    $slide.Background.Fill.ForeColor.RGB = 0xFFFFFF
    $slide.SlideShowTransition.EntryEffect = 0 # ppEffectNone

    $dark = 0x25251C
    $blue = 0xA86523 # Office RGB stores the red byte first.
    $left = 48
    $contentWidth = 864
    $contentTop = 104
    $contentBottom = 504
    $gap = 20

    $title = $slide.Shapes.Title
    $title.Left = $left
    $title.Top = 29
    $title.Width = $contentWidth
    $title.Height = 50
    $title.TextFrame2.TextRange.Text = $Content.Title
    $titleSize = 32
    if ($Index -eq 1) {
        $titleSize = 38
    }
    Set-TextStyle $title.TextFrame2 $titleSize $dark
    $title.TextFrame2.TextRange.Font.Bold = -1
    if ($title.TextFrame2.TextRange.BoundHeight -gt $title.Height) {
        throw "Title is too long on slide ${Index}: $($Content.Title)"
    }

    $accent = $slide.Shapes.AddShape(1, $left, 85, 52, 4) # msoShapeRectangle
    $accent.Fill.Solid()
    $accent.Fill.ForeColor.RGB = $blue
    $accent.Line.Visible = 0

    $picture = $null
    $widePicture = $false
    $textWidth = $contentWidth
    $imageLeft = $left
    $imageTop = $contentTop
    $imageWidth = $contentWidth
    if ($Content.FigurePath) {
        $picture = $slide.Shapes.AddPicture($Content.FigurePath, 0, -1, 0, 0, -1, -1)
        $widePicture = ($picture.Width / $picture.Height) -ge 1.6
        if (-not $widePicture -and $Content.Bullets.Count -gt 0) {
            $textWidth = 340
            $imageLeft = $left + $textWidth + $gap
            $imageWidth = $contentWidth - $textWidth - $gap
        }
    }

    if ($Content.Bullets.Count -gt 0) {
        $maxTextHeight = $contentBottom - $contentTop
        if ($widePicture) {
            $maxTextHeight = 185 # Reserve the lower portion of the slide for the picture.
        }
        $body = $slide.Shapes.AddTextbox(1, $left, $contentTop, $textWidth, $maxTextHeight)
        $body.Name = 'Bullets'
        $frame = $body.TextFrame2
        $frame.TextRange.Text = $Content.Bullets -join "`r"
        Set-TextStyle $frame 22 $dark
        $paragraph = $frame.TextRange.ParagraphFormat
        $paragraph.Bullet.Visible = $(if ($Index -eq 1) { 0 } else { -1 })
        $paragraph.LeftIndent = 24
        $paragraph.FirstLineIndent = -18
        $paragraph.LineRuleAfter = 0 # SpaceAfter is in points.
        $paragraph.SpaceAfter = 5

        for ($size = 22; $size -gt 17 -and $frame.TextRange.BoundHeight -gt ($maxTextHeight - 8); $size--) {
            $frame.TextRange.Font.Size = $size - 1
        }
        $textHeight = [Math]::Ceiling($frame.TextRange.BoundHeight) + 8
        if ($textHeight -gt $maxTextHeight) {
            throw "Bullets are too long on slide ${Index}: $($Content.Title)"
        }
        $body.Height = [single]$textHeight
        if ($widePicture) {
            $imageTop = $contentTop + $textHeight + $gap
        }
    }

    if ($null -ne $picture) {
        $imageHeight = $contentBottom - $imageTop
        $scale = [Math]::Min($imageWidth / $picture.Width, $imageHeight / $picture.Height)
        # Aspect ratio is locked by default for inserted pictures.
        $picture.Width = [single]($picture.Width * $scale)
        $picture.Left = [single]($imageLeft + ($imageWidth - $picture.Width) / 2)
        if ($widePicture) {
            $picture.Top = [single]$imageTop
        } else {
            $picture.Top = [single]($imageTop + ($imageHeight - $picture.Height) / 2)
        }
        $picture.AlternativeText = [IO.Path]::GetFileNameWithoutExtension($Content.FigurePath).Replace('_', ' ')
    }
    Set-SpeakerNotes $slide (($Content.Notes -join "`r").Trim())
}

$markdownPath = Join-Path $PSScriptRoot 'slides.md'
$figureDirectory = Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) 'results\figures\report'
$slides = @(Read-SlideMarkdown $markdownPath $figureDirectory)
if ($slides.Count -eq 0) {
    throw "No numbered slides found in $markdownPath."
}
foreach ($entry in $slides) {
    if ($entry.Bullets.Count -gt 5 -or [string]::IsNullOrWhiteSpace(($entry.Notes -join ' '))) {
        throw "Slide '$($entry.Title)' must have speaker notes and at most five bullets."
    }
}

$outputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutFile)
if ([IO.Path]::GetExtension($outputPath) -ne '.pptx') {
    throw 'OutFile must have a .pptx extension.'
}
if (-not (Test-Path -LiteralPath (Split-Path $outputPath -Parent) -PathType Container)) {
    throw "The output directory does not exist: $(Split-Path $outputPath -Parent)"
}

$application = $null
$presentation = $null
$startedPowerPoint = $false
try {
    try {
        $application = [Runtime.InteropServices.Marshal]::GetActiveObject('PowerPoint.Application')
    } catch [Runtime.InteropServices.COMException] {
        # An open instance may exist even if PowerPoint has not registered it in the ROT.
        $sessionId = (Get-Process -Id $PID).SessionId
        $existingPowerPoint = Get-Process -Name POWERPNT -ErrorAction SilentlyContinue |
            Where-Object { $_.SessionId -eq $sessionId }
        $application = New-Object -ComObject PowerPoint.Application
        $startedPowerPoint = -not $existingPowerPoint
    }
    $presentation = $application.Presentations.Add(0) # WithWindow = msoFalse
    $presentation.PageSetup.SlideWidth = 960
    $presentation.PageSetup.SlideHeight = 540

    for ($index = 0; $index -lt $slides.Count; $index++) {
        Add-DeckSlide $presentation $slides[$index] ($index + 1)
    }
    $presentation.SaveAs($outputPath, 24) # ppSaveAsOpenXMLPresentation
} finally {
    try {
        if ($null -ne $presentation) {
            try {
                # Suppress a save prompt for an incomplete deck after a build error.
                $presentation.Saved = -1
                $presentation.Close()
            } finally {
                [void][Runtime.InteropServices.Marshal]::ReleaseComObject($presentation)
            }
        }
    } finally {
        if ($null -ne $application) {
            try {
                if ($startedPowerPoint) {
                    $application.Quit()
                }
            } finally {
                [void][Runtime.InteropServices.Marshal]::ReleaseComObject($application)
            }
        }
    }
}

Write-Output $outputPath
