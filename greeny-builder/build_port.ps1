# Greeny - Super Mario 64 port builder (sm64ex for Nintendo Switch, with Greeny achievements)
# Started by "Build port.bat". Needs Docker Desktop and YOUR OWN copy of the game (US version).
# Nothing from the game is downloaded or uploaded: the ROM only stays on your PC.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest is very slow with the progress bar
Add-Type -AssemblyName System.Windows.Forms

$es = (Get-Culture).TwoLetterISOLanguageName -eq 'es'
function T($spanish, $english) { if ($es) { $spanish } else { $english } }

$Here     = Split-Path -Parent $MyInvocation.MyCommand.Path
$Work     = Join-Path $env:LOCALAPPDATA 'GreenyPortBuilder'
$Src      = Join-Path $Work 'greeny-sm64-greeny'
$Zip      = Join-Path $Work 'source.zip'
$SourceUrl = 'https://github.com/JhondyDario/greeny-sm64/archive/refs/heads/greeny.zip'
$Image    = 'devkitpro/devkita64:latest'
$GoodSha1 = '9bef1128717f958171a4afac3ed78ee2bb4e86ce'   # Super Mario 64 (USA)
$OutName  = 'sm64'   # folder and .nro name: no spaces, some HOME menu forwarders cut the path at the first space

function Say($text, $color = 'Gray') { Write-Host $text -ForegroundColor $color }
function Fail($text) {
    Say ''
    Say $text 'Red'
    [System.Windows.Forms.MessageBox]::Show($text, 'Greeny', 'OK', 'Error') | Out-Null
    exit 1
}

Say ''
Say '  Greeny - Super Mario 64 (sm64ex)' 'Green'
Say (T '  Crea el port para Switch con logros de Greeny, usando tu propia copia del juego.' `
       '  Builds the Switch port with Greeny achievements from your own copy of the game.')
Say ''

# ---------- 1. Docker ----------
Say (T '[1/5] Buscando Docker...' '[1/5] Looking for Docker...') 'Cyan'
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Start-Process 'https://www.docker.com/products/docker-desktop/'
    Fail (T "Falta Docker Desktop.`n`nSe abrió su página: instálalo, ábrelo una vez y vuelve a abrir 'Build port.bat'." `
            "Docker Desktop is missing.`n`nIts page was opened: install it, open it once and run 'Build port.bat' again.")
}
function Docker-Ready {
    # Windows PowerShell turns a native program's error output into exceptions under 'Stop'
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { & docker info *> $null; return ($LASTEXITCODE -eq 0) } catch { return $false } finally { $ErrorActionPreference = $old }
}
if (-not (Docker-Ready)) {
    $desktop = Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe'
    if (Test-Path $desktop) {
        Say (T '      Abriendo Docker Desktop (puede tardar un minuto)...' '      Starting Docker Desktop (this can take a minute)...')
        Start-Process $desktop
    }
    $waited = 0
    while (-not (Docker-Ready) -and $waited -lt 180) { Start-Sleep -Seconds 5; $waited += 5 }
    if (-not (Docker-Ready)) {
        Fail (T "Docker Desktop no está corriendo.`n`nÁbrelo, espera a que diga 'Engine running' y vuelve a intentarlo." `
                "Docker Desktop is not running.`n`nOpen it, wait until it says 'Engine running' and try again.")
    }
}
Say (T '      Docker listo.' '      Docker is ready.') 'Green'

# ---------- 2. ROM ----------
Say (T '[2/5] Elige tu ROM de Super Mario 64 (versión USA)...' '[2/5] Pick your Super Mario 64 ROM (USA version)...') 'Cyan'
$dialog = New-Object System.Windows.Forms.OpenFileDialog
$dialog.Title = T 'Tu ROM de Super Mario 64 (USA)' 'Your Super Mario 64 ROM (USA)'
$dialog.Filter = 'N64 ROM (*.z64;*.n64;*.v64)|*.z64;*.n64;*.v64|' + (T 'Todos los archivos' 'All files') + ' (*.*)|*.*'
if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { Fail (T 'No elegiste ninguna ROM.' 'No ROM was chosen.') }
$rom = [System.IO.File]::ReadAllBytes($dialog.FileName)
if ($rom.Length -lt 4 -or $rom.Length % 4 -ne 0) { Fail (T 'Ese archivo no parece una ROM de Nintendo 64.' "That file doesn't look like a Nintendo 64 ROM.") }

# The same ROM comes in three byte orders. Greeny needs .z64 (big endian): 80 37 12 40.
$head = '{0:X2}{1:X2}{2:X2}{3:X2}' -f $rom[0], $rom[1], $rom[2], $rom[3]
switch ($head) {
    '80371240' { }                                   # .z64, nothing to do
    '37804012' {                                     # .v64: every 2 bytes swapped
        Say (T '      Convirtiendo de .v64 a .z64...' '      Converting from .v64 to .z64...')
        for ($i = 0; $i -lt $rom.Length; $i += 2) { $t = $rom[$i]; $rom[$i] = $rom[$i + 1]; $rom[$i + 1] = $t }
    }
    '40123780' {                                     # .n64: every 4 bytes reversed
        Say (T '      Convirtiendo de .n64 a .z64...' '      Converting from .n64 to .z64...')
        for ($i = 0; $i -lt $rom.Length; $i += 4) {
            $a = $rom[$i]; $b = $rom[$i + 1]
            $rom[$i] = $rom[$i + 3]; $rom[$i + 1] = $rom[$i + 2]; $rom[$i + 2] = $b; $rom[$i + 3] = $a
        }
    }
    default { Fail (T 'Ese archivo no parece una ROM de Nintendo 64.' "That file doesn't look like a Nintendo 64 ROM.") }
}
$sha = [System.Security.Cryptography.SHA1]::Create()
$hash = -join ($sha.ComputeHash($rom) | ForEach-Object { $_.ToString('x2') })
if ($hash -ne $GoodSha1) {
    Fail (T "Esa ROM no es Super Mario 64 versión USA sin modificar.`n`nSHA-1 esperado: $GoodSha1`nTu archivo:      $hash" `
            "That ROM is not an unmodified Super Mario 64 (USA).`n`nExpected SHA-1: $GoodSha1`nYour file:       $hash")
}
Say (T '      ROM correcta.' '      ROM is correct.') 'Green'

# ---------- 3. Source code ----------
Say (T '[3/5] Bajando el código del port...' '[3/5] Downloading the port source code...') 'Cyan'
New-Item -ItemType Directory -Force -Path $Work | Out-Null
if (Test-Path $Src) { Remove-Item -Recurse -Force $Src }   # always the latest version
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
try { Invoke-WebRequest -Uri $SourceUrl -OutFile $Zip -UseBasicParsing }
catch { Fail (T "No se pudo bajar el código. Revisa tu conexión a internet.`n`n$($_.Exception.Message)" "Could not download the source code. Check your internet connection.`n`n$($_.Exception.Message)") }
Expand-Archive -Path $Zip -DestinationPath $Work -Force
Remove-Item $Zip
if (-not (Test-Path (Join-Path $Src 'Makefile'))) { Fail (T 'El código bajado está incompleto.' 'The downloaded source code is incomplete.') }
[System.IO.File]::WriteAllBytes((Join-Path $Src 'baserom.us.z64'), $rom)
$rom = $null

# the game's cover from the Greeny catalog, as the homebrew menu icon (optional)
try {
    $api = 'https://mlwzlirkjgpyyldbtoci.supabase.co'
    $key = 'sb_publishable_r4Y8LjTEzu7A2Z9ecr2hEw_Jr-OT8RC'   # public by design (the website uses it too)
    $row = Invoke-RestMethod -Uri "$api/rest/v1/games?select=cover_path&title_id=eq.0500000000000001" -Headers @{ apikey = $key } -UseBasicParsing
    if ($row -and $row[0].cover_path) {
        $tmp = Join-Path $Work 'cover.tmp'
        Invoke-WebRequest -Uri "$api/storage/v1/object/public/covers/$($row[0].cover_path)" -OutFile $tmp -UseBasicParsing
        Add-Type -AssemblyName System.Drawing
        $img = [System.Drawing.Image]::FromFile($tmp)
        $bmp = New-Object System.Drawing.Bitmap 256, 256
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.DrawImage($img, 0, 0, 256, 256)
        $bmp.Save((Join-Path $Src 'nx_icon.jpg'), [System.Drawing.Imaging.ImageFormat]::Jpeg)
        $g.Dispose(); $bmp.Dispose(); $img.Dispose()
        Remove-Item $tmp -ErrorAction SilentlyContinue
    }
} catch { }   # without the cover the port keeps the default icon

# ---------- 4. Build ----------
Say (T '[4/5] Compilando: la primera vez baja ~1 GB de herramientas y tarda entre 10 y 20 minutos...' `
       '[4/5] Building: the first time it downloads ~1 GB of tools and takes 10 to 20 minutes...') 'Cyan'
$jobs = [Math]::Max(1, [Environment]::ProcessorCount)
$ErrorActionPreference = 'Continue'   # the build writes warnings to the error output: they are not failures
& docker run --rm -v "${Src}:/src" -w /src $Image make TARGET_SWITCH=1 "-j$jobs"
$built = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
$nro = Join-Path $Src 'build\us_nx\sm64.us.f3dex2e.nro'
if ($built -ne 0 -or -not (Test-Path $nro)) {
    Fail (T "La compilación falló. Copia lo que sale arriba en la ventana y pásalo en el Discord de Greeny." `
            "The build failed. Copy what the window shows above and share it on the Greeny Discord.")
}

# ---------- 5. Done ----------
Say (T '[5/5] Listo.' '[5/5] Done.') 'Cyan'
$dir = Join-Path $Here $OutName
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$out = Join-Path $dir "$OutName.nro"
Copy-Item -Force $nro $out
Remove-Item -Force (Join-Path $Src 'baserom.us.z64')   # your ROM is not kept anywhere else
Say ''
Say (T "  Tu port: $out" "  Your port: $out") 'Green'
Say (T '  Copia la carpeta sm64 entera a sdmc:/switch/ (queda sdmc:/switch/sm64/sm64.nro) y ábrelo manteniendo R al abrir un juego (no desde el Álbum).' `
       '  Copy the whole sm64 folder to sdmc:/switch/ (it ends up as sdmc:/switch/sm64/sm64.nro) and open it holding R while starting a game (not from the Album).')
Say (T '  No le cambies el nombre: sin espacios, los forwarders del menú HOME lo abren bien.' `
       "  Don't rename it: without spaces, HOME menu forwarders open it fine.")
Say (T '  Necesitas Greeny 1.0.2 o más nuevo en la consola.' '  You need Greeny 1.0.2 or newer on the console.')
Start-Process explorer.exe "/select,`"$out`""
