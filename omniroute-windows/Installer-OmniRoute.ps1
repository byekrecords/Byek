# Installer-OmniRoute.ps1 : installe et lance OmniRoute (open source, MIT)
# Source : https://github.com/cheaper-inference/OmniRoute
$ErrorActionPreference = 'Stop'

function Refresh-Path {
    $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
}
function Node-Ok {
    try {
        $v = [version]((node -v) -replace '^v','')
        return (($v.Major -eq 22 -and $v -ge [version]'22.22.2') -or ($v.Major -ge 24 -and $v.Major -lt 27))
    } catch { return $false }
}

Write-Host '=== Installation d''OmniRoute ===' -ForegroundColor Cyan

# 1. Node.js (OmniRoute demande Node 22.22.2+ ou 24+)
if (-not (Node-Ok)) {
    Write-Host 'Installation de Node.js LTS via winget...' -ForegroundColor Yellow
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw 'winget introuvable. Installe Node.js 24 LTS depuis https://nodejs.org puis relance ce script.'
    }
    winget install --id OpenJS.NodeJS.LTS -e --accept-package-agreements --accept-source-agreements
    Refresh-Path
    if (-not (Node-Ok)) { throw 'Node.js installe mais pas encore visible. Ferme cette fenetre, rouvre-la et relance le script.' }
}
Write-Host ("Node.js OK : " + (node -v))

# 2. OmniRoute
Write-Host 'Installation d''OmniRoute (2 a 5 minutes)...' -ForegroundColor Yellow
npm install -g omniroute
Refresh-Path
if (-not (Get-Command omniroute -ErrorAction SilentlyContinue)) {
    $env:Path += ';' + (npm config get prefix)
}

# 3. Lancement (accessible seulement depuis ce PC)
$env:OMNIROUTE_SERVER_HOST = '127.0.0.1'
[Environment]::SetEnvironmentVariable('OMNIROUTE_SERVER_HOST','127.0.0.1','User')
Write-Host 'Demarrage d''OmniRoute...' -ForegroundColor Yellow
Start-Process -WindowStyle Minimized -FilePath 'cmd.exe' -ArgumentList '/c omniroute'

# 4. Verification
$ok = $false
for ($i = 0; $i -lt 40; $i++) {
    Start-Sleep -Seconds 3
    try {
        $r = Invoke-WebRequest -Uri 'http://localhost:20128/' -UseBasicParsing -MaximumRedirection 0 -ErrorAction Stop
        $ok = $true; break
    } catch {
        if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -lt 500) { $ok = $true; break }
    }
}
if ($ok) {
    Write-Host 'OmniRoute fonctionne : http://localhost:20128' -ForegroundColor Green
    Start-Process 'http://localhost:20128'
} else {
    Write-Host 'Pas de reponse. Lance "omniroute" dans un terminal pour voir l''erreur.' -ForegroundColor Red
}
Write-Host 'Pour le relancer plus tard : ouvre un terminal et tape  omniroute'
