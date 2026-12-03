# Abre el juego por un tunel HTTPS de Cloudflare para probarlo en el celular.
# Uso: doble clic en probar-celular.bat, o:  powershell -ExecutionPolicy Bypass -File probar-celular.ps1
# Ctrl+C cierra el tunel y el servidor.
param([int]$Port = 8000)

$root = $PSScriptRoot
$cf = Join-Path $root 'tools\cloudflared.exe'

if (-not (Test-Path $cf)) {
    Write-Host 'Descargando cloudflared...'
    New-Item -ItemType Directory -Force (Split-Path $cf) | Out-Null
    curl.exe -sSL -o $cf https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe
    if ((Get-AuthenticodeSignature $cf).Status -ne 'Valid') {
        Remove-Item $cf -Force
        throw 'La descarga de cloudflared no tiene una firma valida; se borro.'
    }
}

$py = Start-Process python -ArgumentList "`"$root\serve.py`"", "`"$root`"", $Port -PassThru -WindowStyle Hidden
Write-Host "Servidor local: http://localhost:$Port"
Write-Host 'Abriendo tunel (tarda unos segundos)...'

try {
    & $cf tunnel --url "http://localhost:$Port" 2>&1 | ForEach-Object {
        if ("$_" -match 'https://([a-z0-9-]+\.trycloudflare\.com)') {
            $url = $Matches[0]; $hostName = $Matches[1]
            # No abrir el enlace antes de tiempo: si el DNS del proveedor lo consulta
            # antes de que exista, guarda "no existe" en cache durante un rato.
            # Se comprueba con el DNS de Cloudflare (1.1.1.1), sin tocar el del proveedor.
            Write-Host 'Esperando a que el enlace este activo (no lo abras todavia)...'
            $ok = $false
            for ($i = 0; $i -lt 60 -and -not $ok; $i++) {
                Start-Sleep 2
                try {
                    $ip = (Resolve-DnsName $hostName -Server 1.1.1.1 -Type A -ErrorAction Stop | Where-Object IPAddress | Select-Object -First 1).IPAddress
                    if ($ip) {
                        $code = curl.exe -s -o NUL -m 10 -w '%{http_code}' --resolve "${hostName}:443:$ip" "$url/"
                        $ok = ($code -eq '200')
                    }
                } catch {}
            }
            Write-Host ''
            if (-not $ok) { Write-Host '  El tunel no respondio a tiempo; prueba igual o reinicia el script.' -ForegroundColor Yellow }
            Write-Host "  Abre en el celular: $url" -ForegroundColor Green
            Write-Host '  (el enlace es publico mientras esta ventana siga abierta; Ctrl+C para cerrar)'
            Write-Host '  Si el celular dice que no encuentra la pagina: usa datos moviles en vez del Wi-Fi.'
            Write-Host ''
        }
    }
}
finally {
    Stop-Process -Id $py.Id -ErrorAction SilentlyContinue
    Write-Host 'Servidor y tunel cerrados.'
}
