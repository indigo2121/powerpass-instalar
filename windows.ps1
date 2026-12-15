# =============================================================================
#  PowerPASS by PRESIONLAB · instalador para Windows 10 y 11
#
#  En PowerShell COMO ADMINISTRADOR, una sola línea:
#    irm https://raw.githubusercontent.com/indigo2121/powerpass-instalar/main/windows.ps1 | iex
#
#  Copia pública: indigo2121/powerpass-instalar/windows.ps1 (mantener iguales).
#  Este archivo es público y no contiene nada secreto: pide el código de acceso que PRESIONLAB entrega a cada
#  empresa, lo comprueba y con él baja y abre el instalador de PowerPASS, que sigue guiando paso a paso.
#  Uso solo con autorización de PRESIONLAB. © 2026 PRESIONLAB. Todos los derechos reservados.
# =============================================================================
& {
  $ErrorActionPreference = "Stop"
  $ProgressPreference = "SilentlyContinue"
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $repo = if ($env:POWERPASS_REPO) { $env:POWERPASS_REPO } else { "indigo2121/powerpass" }
  $formato = '^(github_pat_|ghp_)[A-Za-z0-9_]{20,255}$'

  $UiApp = "PowerPASS"; $UiQue = "Control de gimnasios"; $UiDonde = "Windows"; $UiPasos = @()
  $UiAuto = [bool]$env:POWERPASS_AUTO; $UiMarca = "POWERPASS"
  # ---------- Pantalla · línea PresionLAB (el mismo bloque en todos los instaladores de Windows) ----------
  # Antes de este bloque: $UiApp, $UiQue (qué es), $UiDonde (Windows), $UiPasos (pasos con barra), $UiAuto (sin preguntas),
  # $UiVersion y $UiMarca (lo que antecede al mensaje de Falla). Sin consola con colores, o con $UiSinColor, sale en texto simple.
  $UiEsc = [char]27
  $UiEstado = @{ VT = $false; Teclas = $false; W = 78; Paso = 0; T0 = $null; Fallo = "No se pudo seguir"; Pasos = @($UiPasos) }
  try { $UiEstado.VT = [bool]$Host.UI.SupportsVirtualTerminal -and -not [Console]::IsOutputRedirected -and -not $env:NO_COLOR -and -not $UiSinColor } catch {}
  try { $UiEstado.Teclas = $UiEstado.VT -and -not [Console]::IsInputRedirected } catch {}
  try { $UiEstado.W = [int]$Host.UI.RawUI.WindowSize.Width } catch {}
  if ($UiEstado.W -gt 80 -or $UiEstado.W -lt 1) { $UiEstado.W = 80 }; if ($UiEstado.W -lt 50) { $UiEstado.W = 50 }; $UiEstado.W -= 2
  $UiAz = ""; $UiVe = ""; $UiRo = ""; $UiAm = ""; $UiGr = ""; $UiLi = ""; $UiNeg = ""; $UiFin = ""; $UiSub = ""
  if ($UiEstado.VT) {
    $UiNeg = "$UiEsc[1m"; $UiFin = "$UiEsc[0m"; $UiSub = "$UiEsc[4m"; $UiGr = "$UiEsc[90m"
    $UiAz = "$UiEsc[38;2;77;141;247m"; $UiVe = "$UiEsc[38;2;91;201;138m"; $UiRo = "$UiEsc[38;2;242;124;116m"
    $UiAm = "$UiEsc[38;2;232;176;74m"; $UiLi = "$UiEsc[38;2;58;61;68m"
  }

  function Ui-Len([string]$t) { return ($t -replace "$([char]27)\[[0-9;]*m", '').Length }
  function Ui-Rep([string]$c, [int]$n) { if ($n -le 0) { return "" }; return $c * $n }
  function Ui-Par([string]$a, [string]$b, [int]$ancho = 23) { $n = $ancho - (Ui-Len $a); if ($n -lt 1) { $n = 1 }; return $a + (' ' * $n) + $b }
  function Ui-Tiempo { $s = [int]((Get-Date) - $UiEstado.T0).TotalSeconds; if ($s -lt 60) { return "$s s" }; return "$([int][Math]::Floor($s / 60)) min $($s % 60) s" }
  function Ui-Envolver([string]$t, [int]$ancho) {
    $salida = @()
    foreach ($parrafo in ($t -split "`n")) {
      $l = ""
      foreach ($p in ($parrafo -split ' ')) {
        if ($l -and ($l.Length + 1 + $p.Length) -gt $ancho) { $salida += $l; $l = $p } elseif ($l) { $l += " $p" } else { $l = $p }
      }
      $salida += $l
    }
    return $salida
  }

  function Logo {
    if ($env:PRESIONLAB_SIN_LOGO) { return }
    $der = "$UiDonde$(if ($UiVersion) { " · $UiVersion" })"
    $hueco = [Math]::Max(1, $UiEstado.W - 4 - (Ui-Len $UiApp) - (Ui-Len $der))
    Write-Host ""
    Write-Host ("  ${UiAz}▌${UiFin} ${UiNeg}$UiApp${UiFin}" + (' ' * $hueco) + "${UiGr}$der${UiFin}")
    Write-Host "  ${UiAz}▌${UiFin} ${UiGr}by${UiFin} ${UiNeg}Presion${UiFin}${UiNeg}${UiAz}LAB${UiFin} ${UiGr}· $UiQue${UiFin}"
    Write-Host ("  ${UiLi}" + (Ui-Rep '─' ($UiEstado.W - 2)) + "${UiFin}")
  }
  # Los pasos en una línea: ✓ hechos, ◐ el de ahora (✗ si falló), ○ los que faltan.
  function Ui-Cadena([string]$modo) {
    $s = ""; $n = $UiEstado.Pasos.Count; $k = $UiEstado.Paso
    for ($i = 0; $i -lt $n; $i++) {
      $p = $UiEstado.Pasos[$i]
      if ($i + 1 -lt $k) { $s += "${UiVe}✓${UiFin} $p   " }
      elseif ($i + 1 -eq $k -and $modo -eq "falla") { $s += "${UiRo}${UiNeg}✗ $p${UiFin}   " }
      elseif ($i + 1 -eq $k -and $k -lt $n) { $s += "${UiAz}${UiNeg}◐${UiFin} ${UiNeg}$p${UiFin}   " }
      elseif ($i + 1 -eq $k) { $s += "${UiVe}✓${UiFin} $p   " }
      else { $s += "${UiLi}○${UiFin} ${UiGr}$p${UiFin}   " }
    }
    if ($k -eq $n -and $modo -ne "falla") { $der = Ui-Tiempo } else { $der = "$k de $n" }
    $hueco = [Math]::Max(1, $UiEstado.W - 2 - (Ui-Len $s) - (Ui-Len $der))
    Write-Host ("  $s" + (' ' * $hueco) + "${UiGr}$der${UiFin}")
  }
  function Titulo([string]$t) {
    $k = 0
    for ($i = 0; $i -lt $UiEstado.Pasos.Count; $i++) { if ($UiEstado.Pasos[$i] -eq $t) { $k = $i + 1 } }
    if ($k -eq 0) { Write-Host ""; Write-Host "  ${UiAz}▌${UiFin} ${UiNeg}$t${UiFin}"; return }
    if (-not $UiEstado.T0) { $UiEstado.T0 = Get-Date }
    $UiEstado.Paso = $k; $w = $UiEstado.W - 2; $lleno = [int][Math]::Floor($w * $k / $UiEstado.Pasos.Count)
    Write-Host ""; Ui-Cadena ""
    Write-Host ("  ${UiAz}" + (Ui-Rep '━' $lleno) + "${UiLi}" + (Ui-Rep '─' ($w - $lleno)) + "${UiFin}")
  }
  function Info([string]$t)  { Write-Host "  ${UiGr}·${UiFin} $t" }
  function Bien([string]$t)  { Write-Host "  ${UiVe}✓${UiFin} $t" }
  function Aviso([string]$t) { Write-Host "  ${UiAm}${UiNeg}!${UiFin} ${UiAm}$t${UiFin}" }
  # Caja con borde de color: Ui-Caja color "título" @(líneas…) ("" deja una línea vacía).
  function Ui-Caja([string]$color, [string]$titulo, [string[]]$lineas) {
    $w = $UiEstado.W - 2
    if ($titulo) { Write-Host ("  ${color}╭─ ${UiNeg}$titulo${UiFin}${color} " + (Ui-Rep '─' ($w - 5 - (Ui-Len $titulo))) + "╮${UiFin}") }
    else { Write-Host ("  ${color}╭" + (Ui-Rep '─' ($w - 2)) + "╮${UiFin}") }
    foreach ($l in $lineas) { $hueco = [Math]::Max(0, $w - 5 - (Ui-Len $l)); Write-Host ("  ${color}│${UiFin}   $l" + (' ' * $hueco) + "${color}│${UiFin}") }
    Write-Host ("  ${color}╰" + (Ui-Rep '─' ($w - 2)) + "╯${UiFin}")
  }
  function Ui-Error([string]$mensaje, [string]$detalle) {
    $l = @(""); $primera = $true
    foreach ($x in (Ui-Envolver $mensaje ($UiEstado.W - 14))) {
      if ($primera) { $l += "${UiRo}${UiNeg}✗${UiFin}  ${UiNeg}$x${UiFin}"; $primera = $false } else { $l += "   $x" }
    }
    $l += ""; $l += (Ui-Par "${UiGr}Si sigue${UiFin}" "escribe a PresionLAB con lo que salió arriba" 12); $l += ""
    Write-Host ""
    if ($UiEstado.Paso) { Ui-Cadena "falla"; Write-Host "" }
    Ui-Caja $UiRo $UiEstado.Fallo $l
    if ($detalle) { Write-Host "  ${UiGr}$detalle${UiFin}" }
    Write-Host ""
  }
  function Falla([string]$t) { Ui-Error $t ""; throw "$($UiMarca): $t" }
  # Muestra «◐ Texto…» mientras corre el bloque (sin salida en pantalla). Devuelve lo que devuelve el bloque.
  function Girar([string]$texto, [scriptblock]$bloque) {
    if (-not $UiEstado.Teclas) { Info "$texto…"; return (& $bloque) }
    Write-Host -NoNewline "  ${UiAz}◐${UiFin} $texto${UiGr}…${UiFin}"
    try { return (& $bloque) } finally { Write-Host -NoNewline "`r$UiEsc[2K" }
  }
  function Ui-Texto([string]$t) {
    $primera = $true
    foreach ($l in ($t -split "`n")) { if ($primera) { Write-Host "  ${UiNeg}$l${UiFin}"; $primera = $false } else { Write-Host "  ${UiGr}$l${UiFin}" } }
  }
  function Confirmar([string]$texto, [bool]$porDefecto = $true) {
    if ($UiAuto) { return $porDefecto }
    Write-Host ""; Ui-Texto $texto
    $op = if ($porDefecto) { "${UiNeg}S${UiFin}${UiGr}/n${UiFin}" } else { "${UiGr}s/${UiFin}${UiNeg}N${UiFin}" }
    Write-Host -NoNewline "  ${UiAz}❯${UiFin} $op "
    $r = Read-Host
    if ([string]::IsNullOrWhiteSpace($r)) { return $porDefecto }
    return ($r.Trim() -match '^[sS]')
  }
  function Preguntar([string]$texto, [string]$porDefecto) {
    if ($UiAuto) { return $porDefecto }
    Write-Host ""; Ui-Texto $texto
    Write-Host -NoNewline "  ${UiAz}❯${UiFin} ${UiGr}[$porDefecto]${UiFin} "
    $r = Read-Host
    if ([string]::IsNullOrWhiteSpace($r)) { return $porDefecto }
    return $r.Trim()
  }
  # Secreto "Etiqueta" "Ayuda" → lo escrito; en pantalla se ve como puntos.
  function Secreto([string]$etiqueta, [string]$ayuda) {
    Write-Host ""; Write-Host "  ${UiNeg}$etiqueta${UiFin}"
    if ($ayuda) { Write-Host "  ${UiGr}$ayuda${UiFin}" }
    if (-not $UiEstado.Teclas) {
      $s = Read-Host "  ❯" -AsSecureString
      return [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s))
    }
    Write-Host -NoNewline "  ${UiAz}${UiNeg}❯${UiFin} "
    $r = New-Object System.Text.StringBuilder
    while ($true) {
      $k = [Console]::ReadKey($true)
      if ($k.Key -eq [ConsoleKey]::Enter) { break }
      if ($k.Key -eq [ConsoleKey]::Backspace) {
        if ($r.Length -gt 0) { if ($r.Length -le 40) { Write-Host -NoNewline "`b `b" }; [void]$r.Remove($r.Length - 1, 1) }
        continue
      }
      if ([char]::IsControl($k.KeyChar)) { continue }
      [void]$r.Append($k.KeyChar)
      if ($r.Length -le 40) { Write-Host -NoNewline "${UiGr}●${UiFin}" }
    }
    Write-Host ""
    return $r.ToString()
  }
  function Ui-Mover([int]$sel, [int]$paso, $hab) {
    $n = $hab.Count
    for ($j = 0; $j -lt $n; $j++) { $sel = ($sel + $paso + $n) % $n; if ($hab[$sel]) { return $sel } }
    return $sel
  }
  # Elegir "Texto" @(@("clave","Nombre (detalle)",$habilitada), …) → clave, o "" si se cancela (Esc).
  function Elegir([string]$texto, $opciones) {
    $n = $opciones.Count; $nom = @(); $des = @(); $hab = @(); $m = 0
    foreach ($o in $opciones) {
      $d = [string]$o[1]
      if ($d -match '^(.*\S) \((.+)\)$') { $nom += $Matches[1]; $des += $Matches[2] } else { $nom += $d; $des += "" }
      $hab += [bool]($o.Count -lt 3 -or $o[2])
    }
    foreach ($x in $nom) { if ($x.Length -gt $m) { $m = $x.Length } }
    Write-Host ""; Ui-Texto $texto; Write-Host ""
    if (-not $UiEstado.Teclas) {
      for ($i = 0; $i -lt $n; $i++) {
        $fila = Ui-Par $nom[$i] $des[$i] ($m + 3); if (-not $hab[$i]) { $fila = Ui-Par $nom[$i] "no disponible en esta PC" ($m + 3) }
        Write-Host "    $($i + 1)  $fila"
      }
      while ($true) {
        $r = Read-Host "  Elige [1]"; if ([string]::IsNullOrWhiteSpace($r)) { $r = "1" }
        $k = 0
        if ([int]::TryParse($r.Trim(), [ref]$k) -and $k -ge 1 -and $k -le $n) {
          if ($hab[$k - 1]) { return [string]$opciones[$k - 1][0] }
          Aviso "Esa opción no está disponible en esta PC."
        }
      }
    }
    $sel = 0; while ($sel -lt $n - 1 -and -not $hab[$sel]) { $sel++ }
    $listo = $false
    Write-Host -NoNewline "$UiEsc[?25l"
    try {
      while ($true) {
        for ($i = 0; $i -lt $n; $i++) {
          if (-not $hab[$i]) { $fila = "    " + (Ui-Par "${UiLi}$($nom[$i])${UiFin}" "${UiLi}no disponible en esta PC${UiFin}" ($m + 3)) }
          elseif ($i -eq $sel) { $fila = "  ${UiAz}${UiNeg}❯${UiFin} " + (Ui-Par "${UiAz}${UiNeg}$($nom[$i])${UiFin}" $des[$i] ($m + 3)) }
          else { $fila = "    " + (Ui-Par $nom[$i] "${UiGr}$($des[$i])${UiFin}" ($m + 3)) }
          Write-Host "`r$UiEsc[2K$fila"
        }
        Write-Host "`r$UiEsc[2K"
        Write-Host -NoNewline ("`r$UiEsc[2K  ${UiNeg}↑↓${UiFin} ${UiGr}moverte${UiFin}   ${UiNeg}Enter${UiFin} ${UiGr}elegir${UiFin}   " +
          "${UiNeg}1–$n${UiFin} ${UiGr}atajo${UiFin}   ${UiNeg}Esc${UiFin} ${UiGr}salir${UiFin}")
        if ($listo) { Write-Host ""; return [string]$opciones[$sel][0] }
        $k = [Console]::ReadKey($true)
        $ch = [string]$k.KeyChar
        if ($k.Key -eq [ConsoleKey]::UpArrow -or $ch -eq 'k') { $sel = Ui-Mover $sel (-1) $hab }
        elseif ($k.Key -eq [ConsoleKey]::DownArrow -or $ch -eq 'j') { $sel = Ui-Mover $sel 1 $hab }
        elseif ($k.Key -eq [ConsoleKey]::Enter) { $listo = $true }
        elseif ($k.Key -eq [ConsoleKey]::Escape -or $ch -eq 'q') { Write-Host ""; return "" }
        elseif ($ch -match '^[1-9]$' -and [int]$ch -le $n -and $hab[[int]$ch - 1]) { $sel = [int]$ch - 1; $listo = $true }
        Write-Host -NoNewline "`r$UiEsc[$($n + 1)A"
      }
    } finally { Write-Host -NoNewline "$UiEsc[?25h" }
  }
  # ---------- fin de Pantalla ----------
  Clear-Host
  Logo
  Write-Host ""; Write-Host "  Vamos a instalar PowerPASS en esta PC."
  Write-Host "  ${UiGr}Arranca solo al encender la PC y se abre desde el navegador.${UiFin}"

  $yo = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
  if (-not $yo.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Ui-Error "Abre PowerShell como administrador: clic derecho en el botón Inicio → «Terminal (Administrador)» o «Windows PowerShell (Administrador)», y vuelve a pegar el comando." ""
    return
  }

  function Comprobar($c) {
    try { Invoke-WebRequest -UseBasicParsing -Uri "https://api.github.com/repos/$repo" -Headers @{ Authorization = "Bearer $c"; "User-Agent" = "PowerPASS-instalador" } -TimeoutSec 20 | Out-Null; return "ok" }
    catch {
      $s = 0; if ($_.Exception.Response) { $s = [int]$_.Exception.Response.StatusCode }
      if ($s -eq 401) { "invalido" } elseif ($s -eq 403 -or $s -eq 404) { "sin-acceso" } else { "sin-red" }
    }
  }

  $codigo = $null
  for ($i = 0; $i -lt 3; $i++) {
    $c = (Secreto "Código de acceso" "Te lo dio PRESIONLAB. Por seguridad, lo que escribes se ve como puntos.") -replace '\s', ''
    if (-not $c) { Aviso "No escribiste ningún código."; continue }
    if ($c -notmatch $formato) { Aviso "Ese no parece un código de acceso de PowerPASS. Cópialo completo, desde github_pat_ hasta el final."; continue }
    switch (Girar "Comprobando el código" { Comprobar $c }) {
      "ok"         { $codigo = $c }
      "invalido"   { Aviso "Ese código no es válido o ya venció. Revisa que esté completo o pide uno nuevo a PRESIONLAB." }
      "sin-acceso" { Aviso "Ese código no tiene acceso a PowerPASS. Pide uno nuevo a PRESIONLAB." }
      default      { Ui-Error "No pude hablar con GitHub. Revisa la conexión a internet y vuelve a intentarlo." ""; return }
    }
    if ($codigo) { break }
  }
  if (-not $codigo) { Ui-Error "No se pudo comprobar el código de acceso. Pide ayuda a PRESIONLAB." ""; return }
  Bien "Código de acceso válido"

  $tmp = Join-Path $env:TEMP "powerpass-instalar.ps1"
  try {
    Girar "Bajando el instalador" { Invoke-WebRequest -UseBasicParsing -Uri "https://api.github.com/repos/$repo/contents/instalador/windows.ps1?ref=main" `
      -Headers @{ Authorization = "Bearer $codigo"; Accept = "application/vnd.github.raw"; "User-Agent" = "PowerPASS-instalador" } -OutFile $tmp -TimeoutSec 60 }
  } catch { Ui-Error "No pude bajar el instalador. Vuelve a intentarlo en un momento." ""; return }
  if (-not (Select-String -Path $tmp -Pattern "PowerPASS by PRESIONLAB" -Quiet)) { Ui-Error "El instalador que bajé no es válido." ""; return }

  $env:POWERPASS_TOKEN = $codigo; $env:POWERPASS_REPO = $repo; $env:PRESIONLAB_SIN_LOGO = "1"
  try { & (Join-Path $env:WINDIR "System32\WindowsPowerShell\v1.0\powershell.exe") -NoProfile -ExecutionPolicy Bypass -File $tmp }
  finally { Remove-Item Env:POWERPASS_TOKEN, Env:PRESIONLAB_SIN_LOGO -ErrorAction SilentlyContinue; Remove-Item $tmp -Force -ErrorAction SilentlyContinue }
}
