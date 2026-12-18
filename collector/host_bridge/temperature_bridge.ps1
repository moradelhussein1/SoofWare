param(
    [Parameter(Mandatory = $true)]
    [string]$VMName,

    [ValidateRange(1, 60)]
    [int]$RefreshInterval = 5,

    [string]$VBoxManagePath =
        "$env:ProgramFiles\Oracle\VirtualBox\VBoxManage.exe",

    [string]$SensorURL =
        "http://127.0.0.1:8085/data.json"
)

$PropertyName = "/SoofWare/HostTemperature"

if (-not (Test-Path $VBoxManagePath -PathType Leaf)) {
    throw "VBoxManage executable not found."
}

function Find-CPUTemperature($node) {

    if ($node.Text -eq "CPU Package" -and
        $node.Value -match '^\s*(-?\d+(?:[.,]\d+)?)\s*\u00B0C\s*$') {

        return ($Matches[1] -replace ',', '.')
    }

    foreach ($child in $node.Children) {
        Find-CPUTemperature $child
    }
}

Write-Host "SoofWare Temperature Bridge Started" `
    -ForegroundColor Cyan

Write-Host "VM: $VMName"
Write-Host "Refresh interval: $RefreshInterval seconds"

while ($true) {

    try {
        $data = Invoke-RestMethod $SensorURL `
            -TimeoutSec 3 -ErrorAction Stop

        $temperature = Find-CPUTemperature $data |
            Select-Object -First 1

        if ([string]::IsNullOrWhiteSpace($temperature)) {
            throw "CPU temperature sensor unavailable."
        }

        $timestamp = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()

        $payload = "$temperature|$timestamp"

        & $VBoxManagePath guestproperty set `
            $VMName $PropertyName $payload

        if ($LASTEXITCODE -ne 0) {
            throw "Failed to update guest property."
        }

        Write-Host "[$(Get-Date -Format 'HH:mm:ss')] CPU Temperature: $temperature C" `
            -ForegroundColor Green

    } catch {

        Write-Warning $_.Exception.Message

    }

    Start-Sleep -Seconds $RefreshInterval
}
