[CmdletBinding()]
param(
    [switch]$ValidarLocal
)

$ErrorActionPreference = 'Stop'
$VerbosePreference = 'SilentlyContinue'
$DebugPreference = 'SilentlyContinue'
$claveTemporal = 'SUPABASE_ACCESS_TOKEN'
$directorioGuia = $PSScriptRoot
$raiz = Join-Path $PSScriptRoot '../..'
$base = 'https://higowqchuedxlxlpydso.supabase.co'
$campos = @('nombre', 'nombre_cientifico', 'descripcion', 'habitat', 'recomendaciones')

function Obtener-Huella([byte[]]$Bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($Bytes))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Leer-Json([string]$Ruta) {
    return (Get-Content -LiteralPath $Ruta -Raw -Encoding UTF8 | ConvertFrom-Json)
}

function Invocar-Api {
    param(
        [string]$Metodo, [string]$Ruta, [int[]]$Esperados = @(200),
        [object]$Cuerpo, [switch]$Archivo, [switch]$SinSesion
    )
    $peticion = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($Metodo), "$base$Ruta")
    $respuesta = $null
    try {
        [void]$peticion.Headers.TryAddWithoutValidation('apikey', $config.SUPABASE_PUBLISHABLE_KEY)
        if (-not $SinSesion) {
            $peticion.Headers.Authorization = [Net.Http.Headers.AuthenticationHeaderValue]::new(
                'Bearer', [Environment]::GetEnvironmentVariable($claveTemporal, 'Process'))
        }
        if ($Metodo -eq 'PATCH') {
            [void]$peticion.Headers.TryAddWithoutValidation('Prefer', 'return=representation')
        }
        if ($Archivo -and $Metodo -eq 'POST') {
            [void]$peticion.Headers.TryAddWithoutValidation('x-upsert', 'false')
            $peticion.Content = [Net.Http.ByteArrayContent]::new([byte[]]$Cuerpo)
            $peticion.Content.Headers.ContentType = [Net.Http.Headers.MediaTypeHeaderValue]::new('image/jpeg')
        } elseif ($null -ne $Cuerpo) {
            $peticion.Content = [Net.Http.StringContent]::new(
                ($Cuerpo | ConvertTo-Json -Compress -Depth 8), [Text.Encoding]::UTF8, 'application/json')
        }
        $respuesta = $http.SendAsync($peticion).GetAwaiter().GetResult()
        $estado = [int]$respuesta.StatusCode
        if ($estado -notin $Esperados) { throw "HTTP $estado" }
        if ($Archivo) {
            $datos = if ($estado -eq 200 -and $Metodo -eq 'GET') {
                $respuesta.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
            }
        } else {
            $texto = $respuesta.Content.ReadAsStringAsync().GetAwaiter().GetResult()
            $datos = if ($texto) { $texto | ConvertFrom-Json }
        }
        return @{ Estado = $estado; Datos = $datos }
    } finally {
        if ($null -ne $respuesta) { $respuesta.Dispose() }
        $peticion.Dispose()
    }
}

function Obtener-Filas([string]$Tabla, [string]$Columnas, [string]$ColumnaId, [object[]]$Ids) {
    $valores = $Ids | ForEach-Object { ([guid]$_).ToString() }
    $respuesta = Invocar-Api GET "/rest/v1/${Tabla}?select=$Columnas&$ColumnaId=in.($($valores -join ','))"
    return $respuesta.Datos
}

function Verificar-Relaciones([string]$Tabla, [string]$Origen, [string]$Destino, [object[]]$Esperadas) {
    $ids = $Esperadas | ForEach-Object { $_[0] } | Sort-Object -Unique
    $filas = @(Obtener-Filas $Tabla "$Origen,$Destino" $Origen $ids)
    $encontradas = [Collections.Generic.HashSet[string]]::new()
    foreach ($fila in $filas) { [void]$encontradas.Add("$($fila.$Origen)/$($fila.$Destino)") }
    foreach ($vinculo in $Esperadas) {
        if (-not $encontradas.Contains("$($vinculo[0])/$($vinculo[1])")) {
            throw "Falta un vinculo del inventario en $Tabla."
        }
    }
}

function Coincide-Texto($Fila, $Esperado) {
    foreach ($campo in $campos) {
        if ([string]$Fila.$campo -cne [string]$Esperado.$campo) { return $false }
    }
    return $true
}

function Importar-Guia {
    $consejos = @(Obtener-Filas 'consejos' 'id,categoria_id,publicado' 'id' $inventario.consejos.id)
    $categoriaPorConsejo = @{}
    foreach ($fila in $inventario.consejos) { $categoriaPorConsejo[$fila.id] = $fila.categoria_id }
    $categorias = @(Obtener-Filas 'categorias_consejos' 'id,publicado' 'id' $inventario.categorias.id)
    $zonas = @(Obtener-Filas 'puntos_pesca' 'id,publicado' 'id' $inventario.zonas.id)
    if ($consejos.Count -ne 30 -or @($consejos | Where-Object {
            -not $_.publicado -or $_.categoria_id -ne $categoriaPorConsejo[$_.id]
        }).Count -or $categorias.Count -ne 6 -or @($categorias | Where-Object { -not $_.publicado }).Count) {
        throw 'Los consejos o categorias publicados no coinciden con el inventario.'
    }
    if ($zonas.Count -ne 4 -or @($zonas | Where-Object publicado).Count) {
        throw 'Las cuatro zonas deben permanecer en borrador.'
    }
    Verificar-Relaciones 'puntos_especies' 'punto_id' 'especie_id' $inventario.asociaciones
    Verificar-Relaciones 'especies_consejos' 'especie_id' 'consejo_id' $inventario.relaciones.consejos
    Verificar-Relaciones 'especies_categorias_equipo' 'especie_id' 'categoria_id' $inventario.relaciones.equipo

    $seleccion = 'id,publicado,imagen_path,' + ($campos -join ',')
    $filas = @(Obtener-Filas 'especies' $seleccion 'id' $plan.id)
    if ($filas.Count -ne $plan.Count) { throw 'Faltan especies del inventario.' }
    foreach ($entrada in $plan) {
        $fila = $filas | Where-Object id -EQ $entrada.id
        if ($fila.publicado -and $fila.imagen_path -ceq $entrada.ruta) { continue }
        if ($fila.publicado -or $null -ne $fila.imagen_path -or
            (-not (Coincide-Texto $fila $entrada.borrador) -and -not (Coincide-Texto $fila $entrada.publicado))) {
            throw "Revisa en Admin la ficha editada: $($entrada.borrador.nombre)."
        }
    }

    foreach ($entrada in $plan) {
        $ruta = $entrada.ruta
        $descarga = "/storage/v1/object/authenticated/catalogo/$ruta"
        $objeto = Invocar-Api GET $descarga -Archivo -Esperados @(200, 400, 404)
        if ($objeto.Estado -ne 200) {
            $bytes = [IO.File]::ReadAllBytes((Join-Path $directorioGuia "fotos/$($entrada.archivo)"))
            if ((Obtener-Huella $bytes) -cne $entrada.sha256) { throw 'Un JPEG local cambió durante la carga.' }
            # Una colision nunca reemplaza un objeto. La descarga posterior decide si coincide.
            [void](Invocar-Api POST "/storage/v1/object/catalogo/$ruta" -Archivo -Cuerpo $bytes -Esperados @(200, 201, 400, 409))
            $objeto = Invocar-Api GET $descarga -Archivo
        }
        if ((Obtener-Huella ([byte[]]$objeto.Datos)) -cne $entrada.sha256) {
            throw "El objeto existente difiere del JPEG aprobado: $($entrada.archivo)."
        }
        Write-Host "JPEG verificado: $($entrada.archivo)"
    }

    foreach ($entrada in $plan) {
        $fila = $filas | Where-Object id -EQ $entrada.id
        if ($fila.publicado) { continue }
        $filtros = foreach ($campo in $campos) {
            "$campo=eq.$([Uri]::EscapeDataString([string]$fila.$campo))"
        }
        $ruta = "/rest/v1/especies?id=eq.$($entrada.id)&publicado=eq.false&imagen_path=is.null&$($filtros -join '&')"
        $guardada = Invocar-Api PATCH $ruta -Cuerpo @{
            habitat = $entrada.publicado.habitat
            recomendaciones = $entrada.publicado.recomendaciones
            imagen_path = $entrada.ruta
            publicado = $true
        }
        if (@($guardada.Datos).Count -ne 1 -or $null -eq $guardada.Datos) {
            throw "La ficha cambió antes de publicar: $($entrada.borrador.nombre)."
        }
    }
    $finales = @(Obtener-Filas 'especies' 'id,publicado,imagen_path' 'id' $plan.id)
    foreach ($entrada in $plan) {
        $fila = $finales | Where-Object id -EQ $entrada.id
        if (-not $fila.publicado -or $fila.imagen_path -cne $entrada.ruta) {
            throw "No se confirmó la publicación de $($entrada.borrador.nombre)."
        }
    }
    Write-Host 'Verificado: 12 especies y JPEG, 30 consejos, 6 categorias, 4 zonas en borrador y 89 vinculos.'
}

$etapa = 'validar el inventario local'
$http = $null
$manejador = $null
$secreto = $null
$sinMascara = [IntPtr]::Zero
$tokenPropio = $false
try {
    $inventario = Leer-Json (Join-Path $PSScriptRoot 'inventario_importacion.json')
    $planBase64 = & node (Join-Path $PSScriptRoot 'preparar.mjs') --plan-local
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo generar el plan.' }
    $plan = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($planBase64)) | ConvertFrom-Json
    if ($plan.Count -ne 12 -or $inventario.especies.Count -ne 12 -or
        $inventario.asociaciones.Count -ne 34 -or $inventario.relaciones.consejos.Count -ne 36 -or
        $inventario.relaciones.equipo.Count -ne 19) { throw 'El inventario no coincide con la carga aprobada.' }
    if ($ValidarLocal) {
        Write-Host 'Plan local verificado: 12 archivos, 12 especies y 89 vinculos.'
        return
    }
    $etapa = 'leer la configuracion publica'
    $config = Leer-Json (Join-Path $raiz '.env.android.json')
    if ($config.SUPABASE_URL.TrimEnd('/') -cne $base -or
        $config.SUPABASE_PUBLISHABLE_KEY -cnotmatch '^sb_publishable_[A-Za-z0-9_-]+$') {
        throw 'Se requiere la URL del proyecto y su clave publicable.'
    }
    if ([Environment]::GetEnvironmentVariable($claveTemporal, 'Process')) {
        throw 'Abre un proceso nuevo sin SUPABASE_ACCESS_TOKEN.'
    }
    Add-Type -AssemblyName System.Net.Http
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $manejador = [Net.Http.HttpClientHandler]::new()
    $manejador.AllowAutoRedirect = $false
    $http = [Net.Http.HttpClient]::new($manejador)
    $http.Timeout = [TimeSpan]::FromSeconds(30)

    $etapa = 'autenticar la cuenta Admin'
    $correo = (Read-Host 'Correo de Admin').Trim()
    $secreto = Read-Host 'Contraseña de Admin' -AsSecureString
    try {
        $sinMascara = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secreto)
        $login = Invocar-Api POST '/auth/v1/token?grant_type=password' -SinSesion -Cuerpo @{
            email = $correo
            password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($sinMascara)
        }
    } finally {
        if ($sinMascara -ne [IntPtr]::Zero) {
            [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($sinMascara)
            $sinMascara = [IntPtr]::Zero
        }
        if ($secreto) { $secreto.Dispose(); $secreto = $null }
    }
    $usuario = ([guid]$login.Datos.user.id).ToString()
    if (-not $login.Datos.access_token) { throw 'La sesion no incluye un access token.' }
    [Environment]::SetEnvironmentVariable($claveTemporal, $login.Datos.access_token, 'Process')
    $tokenPropio = $true
    $login = $null

    $etapa = 'verificar el perfil Admin'
    $perfiles = @(Obtener-Filas 'perfiles' 'id,rol,activo' 'id' @($usuario))
    if ($perfiles.Count -ne 1 -or $perfiles[0].rol -cne 'admin' -or $perfiles[0].activo -ne $true) {
        throw 'El perfil no es Admin activo.'
    }
    $etapa = 'importar y verificar la guia'
    Importar-Guia
    $etapa = 'actualizar el inventario local'
    $inventario.archivos = @($plan.ruta)
    foreach ($fila in $inventario.especies) {
        $entrada = $plan | Where-Object id -EQ $fila.id
        $fila.publicado = $true
        $fila.imagen_path = $entrada.ruta
    }
    [IO.File]::WriteAllText(
        (Join-Path $directorioGuia 'inventario_importacion.json'),
        ($inventario | ConvertTo-Json -Depth 10) + [Environment]::NewLine,
        [Text.UTF8Encoding]::new($false))
} catch {
    # El detalle de transporte puede contener datos de la petición, incluso al fallar Auth.
    $detalle = $_.Exception.Message
    if ($detalle -match '^HTTP \d{3}$' -or $detalle -match '^(Los consejos|Las cuatro zonas|Falta una?|Revisa en Admin|Un JPEG|El objeto|La ficha|No se confirmó|El perfil|Abre un proceso|Se requiere|El inventario|La sesion)') {
        throw "No se pudo ${etapa}. $detalle"
    }
    throw "No se pudo ${etapa}. Revisa la consola y vuelve a ejecutar el asistente."
} finally {
    if ($tokenPropio) { [Environment]::SetEnvironmentVariable($claveTemporal, $null, 'Process') }
    if ($null -ne $http) { $http.Dispose() }
    elseif ($null -ne $manejador) { $manejador.Dispose() }
}
