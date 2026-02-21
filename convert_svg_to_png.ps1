# --- User Settings ---
# Ask the user for sizes (px)
$sizesInput = Read-Host "Enter PNG sizes (px), separated by commas (e.g., 16,24,32,64,128)"
$sizes = $sizesInput -split "," | ForEach-Object { [int]$_ }

# Ask the user for padding in pixels
$padding = [int](Read-Host "Enter padding in pixels (applied on all sides)")

# Ask the user if they want pseudo transparency
$pseudoTransparency = Read-Host "Use Pseudo Transparency? (y/n)"
if ($pseudoTransparency -eq "y") {
    $bgColor = Read-Host "Enter background color (hex, e.g., #2a2d30)" 
    if ([string]::IsNullOrWhiteSpace($bgColor)) { $bgColor = "#2a2d30" }
} else {
    $bgColor = "none"   # keep transparent
}

# --- Script Paths ---
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$svgFolder = Join-Path $scriptDir "svg"
$pngFolder = Join-Path $scriptDir "png"

# Inkscape full path
$inkscape = "C:\Program Files\Inkscape\bin\inkscape.exe"

# --- Create output folders ---
foreach ($size in $sizes) {
    $dir = Join-Path $pngFolder $size
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
}

# --- Convert SVGs ---
Get-ChildItem $svgFolder -Filter *.svg | ForEach-Object {

    $inputFile = $_.FullName
    $cleanName = ($_.BaseName -split "-")[0]

    foreach ($size in $sizes) {

        # Output file for Inkscape (without padding)
        $tempFile = Join-Path $pngFolder ("temp_" + $cleanName + ".png")
        $outputFile = Join-Path (Join-Path $pngFolder $size) ($cleanName + ".png")

        Write-Host "Rendering $($_.BaseName) → $size px with Inkscape"

        # --- Inkscape export ---
        Start-Process -FilePath "$inkscape" `
            -ArgumentList "`"$inputFile`" --export-type=png --export-filename=`"$tempFile`" --export-width=$size --export-background-opacity=1 --export-background=$bgColor" `
            -Wait

        # --- Add padding with ImageMagick ---
        $finalSize = $size + 2 * $padding
        Write-Host "Adding $padding px padding → final size: $finalSize px"

        magick "$tempFile" -background "$bgColor" -gravity center -extent "${finalSize}x${finalSize}" "$outputFile"

        # Remove temporary file
        Remove-Item $tempFile -Force
    }

    Write-Host "✅ Converted $($_.BaseName) → $cleanName (with padding)"
}

Write-Host "All SVGs processed successfully."