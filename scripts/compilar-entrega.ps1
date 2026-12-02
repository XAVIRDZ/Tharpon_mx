param([switch] $PrepararFirmas)

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$salida = Join-Path (Get-Location) 'build/entrega'
New-Item -ItemType Directory -Path $salida -Force | Out-Null
$keytool = (Get-Command keytool.exe -ErrorAction Stop).Source
$jarsigner = Join-Path (Split-Path -Parent $keytool) 'jarsigner.exe'
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android/sdk' }
$herramientas = Get-ChildItem (Join-Path $sdk 'build-tools') -Directory |
    Where-Object { Test-Path (Join-Path $_.FullName 'apksigner.bat') } |
    Sort-Object Name -Descending | Select-Object -First 1
if (!$herramientas) { throw 'Faltan las herramientas de verificación de Android.' }
if (!(Test-Path -LiteralPath '.env.android.json' -PathType Leaf)) { throw 'Falta la configuración local de Flutter.' }
if ($PrepararFirmas) {
    $carpeta = Join-Path $env:LOCALAPPDATA 'TharponMX/Firmas'
    New-Item -ItemType Directory -Path $carpeta -Force | Out-Null
    $principal = [Security.Principal.WindowsIdentity]::GetCurrent().User
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($sid in @($principal, [Security.Principal.SecurityIdentifier]::new('S-1-5-18'))) {
        $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
            $sid, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow'))
    }
    Set-Acl -LiteralPath $carpeta -AclObject $acl
}
$verificaciones = @()

function Leer-Secreto([string] $mensaje) {
    $seguro = Read-Host $mensaje -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($seguro)
    try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr); $seguro.Dispose() }
}

foreach ($flavor in 'cliente', 'admin') {
    $prefijo = 'THARPON_' + $flavor.ToUpperInvariant() + '_'
    $alias = "tharpon-$flavor"
    if ($PrepararFirmas) {
        $ruta = Join-Path $carpeta "$alias.jks"
        if (!(Test-Path -LiteralPath $ruta)) {
            # keytool solicita y confirma las contraseñas sin mostrarlas.
            & $keytool -genkeypair -keystore $ruta -storetype JKS -alias $alias -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=Tharpon MX $flavor, C=MX"
            if ($LASTEXITCODE -ne 0) { throw "No se pudo crear la firma de $flavor." }
        }
    } else {
        $ruta = Read-Host "Ruta del keystore definitivo de $flavor"
        $alias = Read-Host "Alias de $flavor"
    }
    $archivo = Get-Item -LiteralPath $ruta
    $raiz = (Get-Location).Path.TrimEnd('\') + '\'
    if ($archivo.PSIsContainer -or $archivo.FullName.StartsWith($raiz, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Selecciona un keystore fuera del repositorio.'
    }
    try {
        [Environment]::SetEnvironmentVariable($prefijo + 'KEYSTORE', $archivo.FullName, 'Process')
        [Environment]::SetEnvironmentVariable($prefijo + 'KEY_ALIAS', $alias, 'Process')
        [Environment]::SetEnvironmentVariable($prefijo + 'STORE_PASSWORD', (Leer-Secreto 'Contraseña del almacén'), 'Process')
        [Environment]::SetEnvironmentVariable($prefijo + 'KEY_PASSWORD', (Leer-Secreto 'Contraseña de la clave'), 'Process')
        $certificado = & $keytool -list -v -J-Duser.language=en -keystore $archivo.FullName -alias $alias -storepass:env ($prefijo + 'STORE_PASSWORD')
        if ($LASTEXITCODE -ne 0 -or !($certificado -match 'Entry type: PrivateKeyEntry')) {
            throw "El almacén de $flavor no contiene la clave esperada."
        }
        $huella = ([regex]::Match(($certificado -join "`n"), 'SHA256:\s*([A-Fa-f0-9:]+)')).Groups[1].Value.Replace(':', '').ToLowerInvariant()
        if ($huella.Length -ne 64 -or ($certificado -match 'CN=Android Debug')) { throw 'Certificado de distribución inválido.' }
        $titulo = (Get-Culture).TextInfo.ToTitleCase($flavor)
        foreach ($formato in 'apk', 'appbundle') {
            & flutter build $formato --release --flavor $flavor -t "lib/main_$flavor.dart" --dart-define-from-file=.env.android.json
            if ($LASTEXITCODE -ne 0) { throw "Falló $formato de $flavor." }
            if ($formato -eq 'apk') {
                $origen = "build/app/outputs/flutter-apk/app-$flavor-release.apk"
                $extension = 'apk'
                $firma = & (Join-Path $herramientas.FullName 'apksigner.bat') verify --print-certs $origen
                if ($LASTEXITCODE -ne 0 -or !($firma -match "SHA-256 digest: $huella")) { throw 'Firma APK inesperada.' }
                $paquete = if ($flavor -eq 'cliente') { 'com.example.tharpom_mx' } else { 'com.example.tharpom_mx.admin' }
                $info = & (Join-Path $herramientas.FullName 'aapt2.exe') dump badging $origen
                if ($LASTEXITCODE -ne 0 -or !($info -match "^package: name='$([regex]::Escape($paquete))' versionCode='1' versionName='1\.0\.0'")) { throw 'Paquete o versión APK inesperados.' }
            } else {
                $origen = "build/app/outputs/bundle/${flavor}Release/app-$flavor-release.aab"
                $extension = 'aab'
                & $jarsigner -verify $origen
                if ($LASTEXITCODE -ne 0) { throw 'Firma AAB inválida.' }
                $firma = & $keytool -printcert -J-Duser.language=en -jarfile $origen
                $huellaAab = ([regex]::Match(($firma -join "`n"), 'SHA256:\s*([A-Fa-f0-9:]+)')).Groups[1].Value.Replace(':', '').ToLowerInvariant()
                if ($LASTEXITCODE -ne 0 -or $huellaAab -ne $huella) { throw 'Certificado AAB inesperado.' }
            }
            Copy-Item -LiteralPath $origen -Destination (Join-Path $salida "Tharpon_MX_$titulo.$extension")
            $verificaciones += "Tharpon_MX_$titulo.$extension $huella"
        }
    } finally {
        foreach ($campo in 'KEYSTORE', 'KEY_ALIAS', 'STORE_PASSWORD', 'KEY_PASSWORD') {
            [Environment]::SetEnvironmentVariable($prefijo + $campo, $null, 'Process')
        }
    }
}
$verificaciones | Set-Content -LiteralPath (Join-Path $salida 'certificados-sha256.txt') -Encoding Ascii
$hashes = foreach ($nombre in 'Cliente.apk','Admin.apk','Cliente.aab','Admin.aab') {
    $archivo = "Tharpon_MX_$nombre"
    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $salida $archivo)).Hash.ToLowerInvariant()
    "$hash  $archivo"
}
$hashes | Set-Content -LiteralPath (Join-Path $salida 'SHA256SUMS.txt') -Encoding Ascii
