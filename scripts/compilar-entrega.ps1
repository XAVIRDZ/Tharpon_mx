$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$salida = Join-Path (Get-Location) 'build/entrega'
New-Item -ItemType Directory -Path $salida -Force | Out-Null

function Leer-Secreto([string] $mensaje) {
    $seguro = Read-Host $mensaje -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($seguro)
    try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr); $seguro.Dispose() }
}

foreach ($flavor in 'cliente', 'admin') {
    $prefijo = 'THARPON_' + $flavor.ToUpperInvariant() + '_'
    $ruta = Read-Host "Ruta del keystore definitivo de $flavor"
    $archivo = Get-Item -LiteralPath $ruta
    $raiz = (Get-Location).Path.TrimEnd('\') + '\'
    if ($archivo.PSIsContainer -or $archivo.FullName.StartsWith($raiz, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Selecciona un keystore fuera del repositorio.'
    }
    $alias = Read-Host "Alias de $flavor"
    try {
        [Environment]::SetEnvironmentVariable($prefijo + 'KEYSTORE', $archivo.FullName, 'Process')
        [Environment]::SetEnvironmentVariable($prefijo + 'KEY_ALIAS', $alias, 'Process')
        [Environment]::SetEnvironmentVariable($prefijo + 'STORE_PASSWORD', (Leer-Secreto 'Contraseña del almacén'), 'Process')
        [Environment]::SetEnvironmentVariable($prefijo + 'KEY_PASSWORD', (Leer-Secreto 'Contraseña de la clave'), 'Process')
        $titulo = (Get-Culture).TextInfo.ToTitleCase($flavor)
        foreach ($formato in 'apk', 'appbundle') {
            & flutter build $formato --release --flavor $flavor -t "lib/main_$flavor.dart" --dart-define-from-file=.env.android.json
            if ($LASTEXITCODE -ne 0) { throw "Falló $formato de $flavor." }
            if ($formato -eq 'apk') {
                $origen = "build/app/outputs/flutter-apk/app-$flavor-release.apk"
                $extension = 'apk'
            } else {
                $origen = "build/app/outputs/bundle/${flavor}Release/app-$flavor-release.aab"
                $extension = 'aab'
            }
            Copy-Item -LiteralPath $origen -Destination (Join-Path $salida "Tharpon_MX_$titulo.$extension")
        }
    } finally {
        foreach ($campo in 'KEYSTORE', 'KEY_ALIAS', 'STORE_PASSWORD', 'KEY_PASSWORD') {
            [Environment]::SetEnvironmentVariable($prefijo + $campo, $null, 'Process')
        }
    }
}
