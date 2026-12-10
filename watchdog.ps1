<# 
Watchdog local para el piloto de marca personal. Solo lectura: no llama modelos.
Uso: .\watchdog.ps1 -SelfTest
     .\watchdog.ps1 -LiveTest
     .\watchdog.ps1 -StatePath .\estado.json -Once
     .\watchdog.ps1 -StatePath .\estado.json
#>
[CmdletBinding(DefaultParameterSetName='Watch')]
param(
    [Parameter(Mandatory,ParameterSetName='Tests')][switch]$SelfTest,
    [Parameter(Mandatory,ParameterSetName='Live')][switch]$LiveTest,
    [Parameter(Mandatory,ParameterSetName='Watch')][string]$StatePath,
    [Parameter(ParameterSetName='Watch')][switch]$Once,
    [Parameter(ParameterSetName='Watch')][ValidateRange(1,300)][int]$IntervalSeconds=10
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'

function Get-Decision($s,[DateTimeOffset]$now) {
    if ($null -eq $s -or $s -isnot [System.Collections.IDictionary]) { return 'estado_invalido' }
    foreach($k in @('tarea','intento','estado','progresoUtc','plazoSegundos','ejecucion','siguientePaso')) {
        if (-not $s.Contains($k)) { return 'estado_invalido' }
    }
    if ([string]::IsNullOrWhiteSpace($s.tarea) -or [string]::IsNullOrWhiteSpace($s.intento)) { return 'estado_invalido' }
    if ($s.estado -in @('esperando_aprobacion','limite','terminada','cancelada')) { return $s.estado }
    if ($s.estado -notin @('activa','activo','en_curso')) { return 'estado_invalido' }
    $ts=[DateTimeOffset]::MinValue
    $limit=0
    if (-not [DateTimeOffset]::TryParse([string]$s.progresoUtc,[ref]$ts) -or
        -not [int]::TryParse([string]$s.plazoSegundos,[ref]$limit) -or $limit -lt 10 -or $ts -gt $now.AddSeconds(5)) {
        return 'estado_invalido'
    }
    if (($now-$ts).TotalSeconds -lt $limit) { return 'con_avance_reciente' }
    if ($s.ejecucion -in @('activa','activo','en_curso')) { return 'sin_avance_proceso_activo' }
    if ($s.ejecucion -ne 'detenida') { return 'sin_avance_estado_no_confirmado' }
    if ([string]::IsNullOrWhiteSpace($s.siguientePaso)) { return 'sin_punto_de_relevo' }
    return 'candidata_a_relevo'
}

if ($SelfTest -or $LiveTest) {
    $now=[DateTimeOffset]::UtcNow
    $s=[ordered]@{tarea='Demo task';intento='prueba-1';estado='activa';progresoUtc=$now.ToString('o');plazoSegundos=10;ejecucion='detenida';siguientePaso='Review the draft'}
    if ($LiveTest) {
        $before=Get-Decision $s $now
        Start-Sleep -Seconds 10
        $after=Get-Decision $s ([DateTimeOffset]::UtcNow)
        if ($before -ne 'con_avance_reciente' -or $after -ne 'candidata_a_relevo') { throw "Prueba real fallida: $before, $after" }
        "OK reloj real: $before -> $after (10 segundos; sin invocar IA)"
    } else {
        $cases=@(
          @{status='activa';run='detenida';age=0;next='seguir';want='con_avance_reciente'},
          @{status='activa';run='detenida';age=11;next='seguir';want='candidata_a_relevo'},
          @{status='activa';run='activa';age=11;next='seguir';want='sin_avance_proceso_activo'},
          @{status='activa';run='desconocida';age=11;next='seguir';want='sin_avance_estado_no_confirmado'},
          @{status='activa';run='detenida';age=11;next='';want='sin_punto_de_relevo'},
          @{status='esperando_aprobacion';run='detenida';age=11;next='seguir';want='esperando_aprobacion'},
          @{status='limite';run='detenida';age=11;next='seguir';want='limite'},
          @{status='terminada';run='detenida';age=11;next='seguir';want='terminada'}
        )
        foreach($c in $cases) {
            $s.estado=$c.status; $s.ejecucion=$c.run; $s.siguientePaso=$c.next; $s.progresoUtc=$now.AddSeconds(-$c.age).ToString('o')
            $got=Get-Decision $s $now
            if ($got -ne $c.want) { throw "Se esperaba $($c.want); recibido $got" }
        }
        "OK $($cases.Count)/$($cases.Count): avance, pausa, bloqueo, fin y relevo"
    }
    return
}

$last=''
do {
    $s=$null
    $decision='sin_estado'
    if (Test-Path -LiteralPath $StatePath -PathType Leaf) {
        try {
            $s=Get-Content -LiteralPath $StatePath -Raw -ErrorAction Stop | ConvertFrom-Json -AsHashtable -DateKind String
            $decision=Get-Decision $s ([DateTimeOffset]::UtcNow)
        } catch { $decision='estado_invalido' }
    }
    $key=if ($s -is [System.Collections.IDictionary] -and $s.Contains('intento')) { "$($s.intento)|$decision" } else { $decision }
    if ($Once -or $key -ne $last) {
        [ordered]@{utc=[DateTimeOffset]::UtcNow.ToString('o');decision=$decision;ejecutaAgente=$false} | ConvertTo-Json -Compress
        $last=$key
    }
    if (-not $Once) { Start-Sleep -Seconds $IntervalSeconds }
} while (-not $Once)

