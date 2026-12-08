# Skord  configuracion automatica del entorno en Windows.
# Lo ejecuta Claude Code al seguir docs/BOOTSTRAP.md. Es idempotente: se puede repetir.
# No necesita administrador, salvo quiza GitHub CLI (Windows mostrara un aviso UAC).
# Resultado: .claude/skord.local.json (estado) y .claude/skord.python (Python que usan los hooks).
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$ErrorActionPreference = "Continue"   # los programas externos escriben en stderr sin que sea un error
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$GodotVersion = "4.7.2"
$GodotZip     = "Godot_v$GodotVersion-stable_win64.exe.zip"
$GodotBase    = "https://github.com/godotengine/godot-builds/releases/download/$GodotVersion-stable"
$GodotDir     = Join-Path $env:LOCALAPPDATA "Skord\Godot\$GodotVersion"
$GodotConsole = Join-Path $GodotDir "Godot_v$GodotVersion-stable_win64_console.exe"

$Repo  = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$State = [ordered]@{ setup_version = 1; date = (Get-Date).ToString("s") }
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false

function Say($status, $item, $detail) { Write-Output ("{0,-6} {1}: {2}" -f $status, $item, $detail) }
function Has($cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
function Refresh-Path {
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
}
function Winget-Install([string]$id, [string[]]$extra) {
    if (-not (Has "winget")) { return $false }
    $wingetArgs = @("install", "--id", $id, "-e", "--silent", "--accept-source-agreements", "--accept-package-agreements") + $extra
    & winget @wingetArgs | Out-Null
    Refresh-Path
    return $true
}

# ---------------------------------------------------------------- Python 3.9+
function Find-Python {
    $probe = "import sys; print(sys.executable) if sys.version_info >= (3, 9) else sys.exit(1)"
    $candidates = @(
        @{ exe = "py";      pre = @("-3") },
        @{ exe = "python";  pre = @() },
        @{ exe = "python3"; pre = @() },
        @{ exe = (Join-Path $env:LOCALAPPDATA "Programs\Python\Python312\python.exe"); pre = @() }
    )
    foreach ($c in $candidates) {
        if (-not ((Has $c.exe) -or (Test-Path $c.exe))) { continue }
        $pre = $c.pre
        # sin "| Select-Object -First 1": corta la tuberia, mata el proceso y deja $LASTEXITCODE en -1
        $out = @(& $c.exe @pre -c $probe 2>$null)[0]
        if ($LASTEXITCODE -eq 0 -and $out -and (Test-Path "$out".Trim())) { return "$out".Trim() }
    }
    return $null
}

$py = Find-Python
if (-not $py) {
    if (Winget-Install "Python.Python.3.12" @("--scope", "user")) { $py = Find-Python }
}
if ($py) {
    $State.python = $py
    [IO.File]::WriteAllText((Join-Path $Repo ".claude\skord.python"), ($py -replace '\\', '/'), $Utf8NoBom)
    Say "OK" "python" ((& $py --version) 2>&1)
} else {
    $State.python = $null
    Say "ERROR" "python" "no se pudo encontrar ni instalar Python 3.9+ (falta winget?)"
}

# ---------------------------------------------------------------- gdtoolkit
$State.gdtoolkit = $null
if ($py) {
    & $py -m pip install --user --quiet --disable-pip-version-check "gdtoolkit==4.*" 2>&1 | Out-Null
    $v = & $py -c "import importlib.metadata as m; print(m.version('gdtoolkit'))" 2>$null
    if ($LASTEXITCODE -eq 0 -and $v) { $State.gdtoolkit = "$v".Trim(); Say "OK" "gdtoolkit" $State.gdtoolkit }
    else { Say "ERROR" "gdtoolkit" "pip no pudo instalarlo" }
}

# ---------------------------------------------------------------- Godot (version fijada, verificada con SHA512)
$State.godot = $null
try {
    if (-not (Test-Path $GodotConsole)) {
        New-Item -ItemType Directory -Force -Path $GodotDir -ErrorAction Stop | Out-Null
        $zipPath = Join-Path $env:TEMP $GodotZip
        Invoke-WebRequest -UseBasicParsing -Uri "$GodotBase/$GodotZip" -OutFile $zipPath -ErrorAction Stop
        $sums = (Invoke-WebRequest -UseBasicParsing -Uri "$GodotBase/SHA512-SUMS.txt" -ErrorAction Stop).Content
        if ($sums -is [byte[]]) { $sums = [Text.Encoding]::ASCII.GetString($sums) }
        $line = ($sums -split "`n" | Where-Object { $_ -match [regex]::Escape($GodotZip) } | Select-Object -First 1)
        if (-not $line) { throw "no hay checksum para $GodotZip" }
        $expected = ($line.Trim() -split "\s+")[0].ToLower()
        $actual = (Get-FileHash -Algorithm SHA512 -Path $zipPath -ErrorAction Stop).Hash.ToLower()
        if ($expected -ne $actual) { Remove-Item $zipPath -Force; throw "checksum SHA512 no coincide; descarga descartada" }
        Expand-Archive -Force -Path $zipPath -DestinationPath $GodotDir -ErrorAction Stop
        Remove-Item $zipPath -Force
    }
    if (-not (Test-Path $GodotConsole)) { throw "no se encontro $GodotConsole tras descomprimir" }
    [Environment]::SetEnvironmentVariable("GODOT", $GodotConsole, "User")
    $env:GODOT = $GodotConsole
    $gv = & $GodotConsole --version 2>$null | Select-Object -First 1
    $State.godot = $GodotConsole
    $State.godot_editor = $GodotConsole -replace "_console", ""
    $State.godot_version = "$gv".Trim()
    Say "OK" "godot" $State.godot_version
} catch { Say "ERROR" "godot" $_.Exception.Message }

# ---------------------------------------------------------------- GitHub CLI
if (-not (Has "gh")) { Winget-Install "GitHub.cli" @() | Out-Null }
if (Has "gh") {
    $State.gh = ((gh --version | Select-Object -First 1) -replace "gh version ", "").Trim()
    gh auth status 2>&1 | Out-Null
    $State.gh_auth = ($LASTEXITCODE -eq 0)
    Say "OK" "gh" ("{0} (sesion iniciada: {1})" -f $State.gh, $State.gh_auth)
} else { $State.gh = $null; $State.gh_auth = $false; Say "FALTA" "gh" "no se pudo instalar GitHub CLI" }

# ---------------------------------------------------------------- Plugins de Claude Code
$State.plugins = "manual"
if (Has "claude") {
    $ok = $true
    foreach ($cmdArgs in @(
            @("plugin", "marketplace", "add", "jame581/skillsmith"),
            @("plugin", "marketplace", "add", "anthropics/claude-plugins-official"),
            @("plugin", "install", "godot-prompter@skillsmith"),
            @("plugin", "install", "code-review@claude-plugins-official"))) {
        & claude @cmdArgs 2>&1 | Out-Null
        # "marketplace add" falla si ya existe: solo cuentan los "install"
        if ($cmdArgs[1] -eq "install" -and $LASTEXITCODE -ne 0) { $ok = $false }
    }
    if ($ok) { $State.plugins = "instalados" }
}
Say ($(if ($State.plugins -eq "instalados") { "OK" } else { "FALTA" })) "plugins" $State.plugins

# ---------------------------------------------------------------- Estado
$State.complete = [bool]($State.python -and $State.gdtoolkit -and $State.godot)
[IO.File]::WriteAllText((Join-Path $Repo ".claude\skord.local.json"), ($State | ConvertTo-Json), $Utf8NoBom)
Say ($(if ($State.complete) { "OK" } else { "FALTA" })) "entorno" ("completo: {0}" -f $State.complete)
