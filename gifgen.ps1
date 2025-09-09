[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$InputFile,

    [string]$OutputGif = "output.gif",

    [ValidateRange(1,120)]
    [int]$Fps = 15,

    [ValidateRange(16,4096)]
    [int]$Width = 480
)

function Show-Help {
    Write-Host "Usage: .\gifgen.ps1 -InputFile <video file> [-OutputGif <gif file>] [-Fps <int>] [-Width <px>]"
    Write-Host "Example: .\gifgen.ps1 -InputFile clip.mp4 -OutputGif clip.gif -Fps 20 -Width 360"
}

# If the user ran without any parameters, show help and exit
if ($PSBoundParameters.Count -eq 0) {
    Show-Help
    exit 1
}

# Check for ffmpeg
if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) {
    Write-Error "ffmpeg is not in PATH. Install it and try again."
    exit 1
}

# Check input file
if (-not (Test-Path -LiteralPath $InputFile)) {
    Write-Error "Input file not found: $InputFile"
    Show-Help
    exit 1
}

# Use a unique temp palette file
$PaletteFile = [IO.Path]::Combine([IO.Path]::GetTempPath(), "palette_$([guid]::NewGuid().ToString()).png")

# Build filter strings with -f formatting to avoid `$Var:` parsing issues
$paletteFilter = ('fps={0},scale={1}:-1:flags=lanczos,palettegen' -f $Fps, $Width)
$gifFilter     = ('fps={0},scale={1}:-1:flags=lanczos[x];[x][1:v]paletteuse' -f $Fps, $Width)

try {
    Write-Host "Generating palette..."
    & ffmpeg -y -i "$InputFile" -vf $paletteFilter "$PaletteFile"
    if ($LASTEXITCODE -ne 0) { throw "ffmpeg palettegen failed (exit $LASTEXITCODE)." }

    Write-Host "Creating GIF..."
    & ffmpeg -y -i "$InputFile" -i "$PaletteFile" -filter_complex $gifFilter "$OutputGif"
    if ($LASTEXITCODE -ne 0) { throw "ffmpeg paletteuse failed (exit $LASTEXITCODE)." }

    Write-Host "✅ GIF created: $OutputGif"
}
finally {
    if (Test-Path -LiteralPath $PaletteFile) {
        Remove-Item -LiteralPath $PaletteFile -Force -ErrorAction SilentlyContinue
        Write-Host "🧹 Cleaned up temporary palette file."
    }
}
