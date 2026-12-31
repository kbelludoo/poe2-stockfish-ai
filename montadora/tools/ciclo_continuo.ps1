param(
    [string]$BaseDir = 'trabalho/continuo',
    [int]$MaxRodadas = 5,
    [int]$Paciencia = 2,
    [int]$Epocas = 180,
    [int]$Quantidade = 1048576,
    [double]$MaxHistDpsErr = 15.0,
    [double]$MinAuc = 0.70,
    [double]$MetaArc = 2465682.0,
    [double]$MetaIceShot = 1267864.0,
    [double]$MetaEviscerate = 868405.0,
    [switch]$Estrategia,
    [switch]$Sinergias,
    [switch]$Mecanicas,
    [ValidateRange(1,32)][int]$ParesMecanicas = 6,
    [ValidateRange(4,128)][int]$TestesSinergias = 12,
    [string]$OrigemSinergias = 'trabalho/sinergias',
    [string]$ModeloInicial = ''
)

$ErrorActionPreference = 'Stop'
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$utf8 = [System.Text.UTF8Encoding]::new($false)

New-Item -ItemType Directory -Force -Path $BaseDir | Out-Null
$histPath = Join-Path $BaseDir 'historico.tsv'
$bestPath = Join-Path $BaseDir 'melhor.json'
$modo = Join-Path $BaseDir 'origem-sinergias.txt'
$modoMecanicas = Join-Path $BaseDir 'mecanicas.txt'
if ($Mecanicas) {
    $Sinergias = $true
} elseif (Test-Path $modoMecanicas) { throw 'Esta pasta exige -Mecanicas' }
if ($Sinergias) {
    $Estrategia = $true
    if (!(Test-Path 'trabalho/validar_sinergias.exe')) { throw 'Compile validar_sinergias.nim' }
    $origin = (Resolve-Path $OrigemSinergias).Path
    if (Test-Path $modo) {
        if ([IO.File]::ReadAllText($modo) -ne $origin) { throw 'Origem de sinergias diferente' }
    } else {
        if (Test-Path $histPath) { throw 'Use uma pasta nova para -Sinergias' }
        [IO.File]::WriteAllText($modo,$origin,$utf8)
    }
    if ($Mecanicas -and !(Test-Path $modoMecanicas)) { [IO.File]::WriteAllText($modoMecanicas,'1',$utf8) }
} elseif (Test-Path $modo) { throw 'Esta pasta exige -Sinergias' }

if (-not (Test-Path -LiteralPath $histPath)) {
    [System.IO.File]::WriteAllText(
        $histPath,
        "rodada`tstatus`tfontes`thist_dps_err`thist_ehp_err`tmin_auc`tsp_arc`tsp_ice`tsp_evi`taprov_total`taprov_top`tdps_arc`tdps_ice`tdps_evi`tehp_arc`tehp_ice`tehp_evi`tmotivo`n",
        $utf8
    )
}

$best = @{
    Arc        = @{ dps = 0.0; ehp = 0.0; xml = ''; rodada = 0 }
    IceShot    = @{ dps = 0.0; ehp = 0.0; xml = ''; rodada = 0 }
    Eviscerate = @{ dps = 0.0; ehp = 0.0; xml = ''; rodada = 0 }
}
if (Test-Path -LiteralPath $bestPath) {
    $loaded = Get-Content -LiteralPath $bestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($sk in @('Arc', 'IceShot', 'Eviscerate')) {
        $best[$sk].dps = [double]$loaded.$sk.dps
        $best[$sk].ehp = [double]$loaded.$sk.ehp
        $best[$sk].xml = [string]$loaded.$sk.xml
        $best[$sk].rodada = [int]$loaded.$sk.rodada
    }
}

if ($Estrategia) {
    # Recover the strict champion from completed rounds on resume.
    $restored = $false
    foreach ($past in (Import-Csv -LiteralPath $histPath -Delimiter "`t" | Where-Object { $_.status -eq 'OK' })) {
        $previous = Join-Path $BaseDir ("r{0:D2}/gpu" -f [int]$past.rodada)
        if ($Sinergias) { $previous = Join-Path $BaseDir ("r{0:D2}/sinergias" -f [int]$past.rodada) }
        foreach ($sk in 'Arc','IceShot','Eviscerate') {
            $record = Join-Path $previous "$sk/estrategica.json"
            if (!(Test-Path -LiteralPath $record)) { throw "Use uma pasta propria para -Estrategia. Falta $record" }
            $saved = Get-Content -LiteralPath $record -Raw -Encoding UTF8 | ConvertFrom-Json
            $xml = Join-Path $previous "$sk/estrategica.xml"
            if ((Get-FileHash -LiteralPath $xml -Algorithm SHA1).Hash -ne $saved.hash) { throw "XML alterado: $xml" }
            $best[$sk] = @{ dps = [double]$saved.pob.combinedDps; ehp = [double]$saved.pob.totalEhp; xml = $xml.Replace('\','/'); rodada = [int]$past.rodada }
            $restored = $true
        }
    }
    if ($restored) { ($best | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $bestPath -Encoding UTF8 }
}

function Get-Fontes([string]$base) {
    $list = New-Object System.Collections.Generic.List[string]
    if ($Sinergias) {
        foreach ($fase in 'triagem','combos','refino','final','ablacao') {
            $dir = Join-Path $OrigemSinergias $fase
            foreach ($sk in 'Arc','IceShot','Eviscerate') {
                if (!(Test-Path "$dir/$sk/memoria.json")) { throw "Memoria ausente em $dir/$sk" }
            }
            $list.Add($dir.Replace('\','/'))
        }
        foreach ($past in (Import-Csv -LiteralPath $histPath -Delimiter "`t" | Where-Object { $_.status -eq 'OK' })) {
            $dir = Join-Path $base ("r{0:D2}" -f [int]$past.rodada)
            $list.Add("$dir/sinergias".Replace('\','/'))
            $list.Add("$dir/gpu".Replace('\','/'))
        }
    }
    $fixed = @('conjunta02', 'ramos02', 'ramos01', 'defesa03', 'pareto05')
    foreach ($f in $fixed) {
        $p = Join-Path 'trabalho' $f
        if (Test-Path -LiteralPath $p) { $list.Add($p.Replace('\', '/')) }
    }
    $rootFull = (Resolve-Path 'trabalho').Path
    Get-ChildItem -LiteralPath 'trabalho' -Directory | Where-Object {
        $_.Name -notmatch '^(continuo|comparacao)'
    } | Sort-Object Name | ForEach-Object {
        Get-ChildItem -LiteralPath $_.FullName -Recurse -Depth 2 -Filter 'memoria.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
            $skillDir = $_.Directory
            if ($skillDir.Name -in @('Arc', 'IceShot', 'Eviscerate')) {
                $srcDir = $skillDir.Parent.FullName
                if ($srcDir.StartsWith($rootFull)) {
                    $rel = 'trabalho/' + $srcDir.Substring($rootFull.Length + 1).Replace('\', '/')
                    $list.Add($rel)
                }
            }
        }
    }
    if (!$Sinergias -and (Test-Path -LiteralPath $base)) {
        Get-ChildItem -LiteralPath $base -Directory | Where-Object {
            $_.Name -match '^r\d+$'
        } | Sort-Object Name | ForEach-Object {
            $gp = Join-Path $_.FullName 'gpu'
            if (Test-Path -LiteralPath (Join-Path $gp 'Arc/memoria.json')) {
                $rel = ($gp.Replace((Get-Location).Path + '\', '')).Replace('\', '/')
                $list.Add($rel)
            }
        }
    }
    return @($list | Select-Object -Unique)
}

function Eval-Holdout([string]$holdPath) {
    $py = @'
import csv, json, math, sys
def ranks(v):
    s = sorted(enumerate(v), key=lambda x: x[1])
    r = [0.0]*len(v)
    i = 0
    while i < len(s):
        j = i
        while j+1 < len(s) and s[j+1][1] == s[i][1]: j += 1
        avg = (i+j)/2.0 + 1.0
        for k in range(i, j+1): r[s[k][0]] = avg
        i = j+1
    return r
def spearman(a, b):
    if len(a) < 2: return 0.0
    ra, rb = ranks(a), ranks(b)
    ma, mb = sum(ra)/len(ra), sum(rb)/len(rb)
    num = sum((x-ma)*(y-mb) for x,y in zip(ra,rb))
    den = math.sqrt(sum((x-ma)**2 for x in ra)*sum((y-mb)**2 for y in rb))
    return num/den if den else 0.0
def auc(y, p):
    pos = [pi for yi,pi in zip(y,p) if yi==1]
    neg = [pi for yi,pi in zip(y,p) if yi==0]
    if not pos or not neg: return None
    return sum((1.0 if a>b else (0.5 if a==b else 0.0)) for a in pos for b in neg)/(len(pos)*len(neg))
rows = list(csv.DictReader(open(sys.argv[1], encoding='utf-8'), delimiter='\t'))
out = {}
aucs = []
for sk in ['Arc', 'IceShot', 'Eviscerate']:
    sub = [r for r in rows if r['skill'] == sk]
    ys = [float(r['logScore']) for r in sub]
    pc = [2*float(r['curD'])+float(r['curE']) for r in sub]
    out['sp_' + sk] = spearman(ys, pc)
    a_all = auc([int(r['passAll']) for r in sub], [float(r['pAll']) for r in sub])
    a_dps = auc([int(r['passDps']) for r in sub], [float(r['pDps']) for r in sub])
    out['auc_' + sk] = a_all
    for av in (a_all, a_dps):
        if av is not None:
            aucs.append(av)
out['min_auc'] = min(aucs) if aucs else 0.0
print(json.dumps(out))
'@
    $jsonStr = $py | python - $holdPath
    if ($LASTEXITCODE -ne 0) { throw "Falha ao avaliar holdout: $holdPath" }
    return ($jsonStr | ConvertFrom-Json)
}

$semGanho = 0
for ($r = 1; $r -le $MaxRodadas; $r++) {
    $rDir = Join-Path $BaseDir ("r{0:D2}" -f $r)
    $mDir = Join-Path $rDir 'modelo'
    $gDir = Join-Path $rDir 'gpu'
    if ((Test-Path -LiteralPath $mDir) -or (Test-Path -LiteralPath $gDir)) {
        Write-Host "Rodada $r ja existe em $rDir; pulando."
        continue
    }
    New-Item -ItemType Directory -Force -Path $rDir | Out-Null

    $fontes = Get-Fontes $BaseDir
    $fontesCsv = $fontes -join ','
    Write-Host "=== Rodada $r/$MaxRodadas | Fontes: $($fontes.Count) ($fontesCsv) ==="

    if ($ModeloInicial -and $r -eq 1) {
        $meta = Get-Content "$ModeloInicial/modelo.json" -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($meta.epochs -ne $Epocas -or ($meta.sources -join ',') -ne $fontesCsv) { throw 'Modelo com outras fontes ou epocas' }
        if ((Get-FileHash "$ModeloInicial/pesos-receita.bin" -Algorithm SHA1).Hash -ne $meta.pesosSha1 -or
            (Get-FileHash "$ModeloInicial/receitas.vocab.json" -Algorithm SHA1).Hash -ne $meta.vocabSha1) { throw 'Modelo alterado' }
        Copy-Item -LiteralPath $ModeloInicial -Destination $mDir -Recurse
    } else {
        & ./trabalho/treino_continuo.exe $mDir $Epocas $fontesCsv
        if ($LASTEXITCODE -ne 0) { throw "treino_continuo falhou na rodada $r" }
    }

    $auditOut = & ./trabalho/treino_continuo.exe $mDir 0
    if ($LASTEXITCODE -ne 0) { throw "auditoria historica falhou na rodada $r" }
    $histCurDps = 999.0; $histCurEhp = 999.0
    foreach ($line in $auditOut) {
        if ($line -match '^HIST_CUR_DPS=(.+)$') { $histCurDps = [double]::Parse($Matches[1], $inv) }
        if ($line -match '^HIST_CUR_EHP=(.+)$') { $histCurEhp = [double]::Parse($Matches[1], $inv) }
    }

    $hm = Eval-Holdout (Join-Path $mDir 'holdout.tsv')
    $curMinAuc = [double]$hm.min_auc
    Write-Host ("  Gate: histDPS={0:F2}% (max {1:F2}%) | histEHP={2:F2}% | minAUC={3:F3} (min {4:F3}) | Sp=[{5:F3}, {6:F3}, {7:F3}]" -f `
        $histCurDps, $MaxHistDpsErr, $histCurEhp, $curMinAuc, $MinAuc, $hm.sp_Arc, $hm.sp_IceShot, $hm.sp_Eviscerate)

    if ($histCurDps -gt $MaxHistDpsErr -or $curMinAuc -lt $MinAuc) {
        $motivo = "histDPS=$($histCurDps.ToString('F2',$inv)) minAUC=$($curMinAuc.ToString('F3',$inv))"
        $row = "{0}`tGATE_FAIL`t{1}`t{2}`t{3}`t{4}`t{5}`t{6}`t{7}`t0/0`t0/0`t0`t0`t0`t0`t0`t0`t{8}`n" -f `
            $r, $fontes.Count, $histCurDps.ToString('F2',$inv), $histCurEhp.ToString('F2',$inv), $curMinAuc.ToString('F3',$inv), `
            ([double]$hm.sp_Arc).ToString('F3',$inv), ([double]$hm.sp_IceShot).ToString('F3',$inv), ([double]$hm.sp_Eviscerate).ToString('F3',$inv), $motivo
        [System.IO.File]::AppendAllText($histPath, $row, $utf8)
        $semGanho++
        if ($semGanho -ge $Paciencia) {
            Write-Host "Parando: paciencia ($Paciencia) esgotada apos GATE_FAIL."
            break
        }
        continue
    }

    $seed = 6630 + $r
    & ./trabalho/conjunta_gpu_continuo.exe $mDir $gDir $Quantidade $seed
    if ($LASTEXITCODE -ne 0) { throw "conjunta_gpu_continuo falhou na rodada $r" }

    if ($Estrategia) {
        & python "$PSScriptRoot/estrategia_continua.py" gerar $mDir $gDir $seed
        if ($LASTEXITCODE) { throw "Busca estrategica falhou na rodada $r" }
    }
    $jobs = foreach ($slug in 'Arc', 'IceShot', 'Eviscerate') {
        Start-Process -FilePath ./trabalho/validar_gpu.exe -ArgumentList @($gDir, $slug) -WindowStyle Hidden -PassThru -RedirectStandardOutput "$gDir/$slug.log" -RedirectStandardError "$gDir/$slug.err"
    }
    foreach ($job in $jobs) { $job.WaitForExit() }
    foreach ($slug in 'Arc', 'IceShot', 'Eviscerate') {
        if ((Get-Item "$gDir/$slug.err").Length -gt 0 -or -not (Test-Path "$gDir/$slug/memoria.json")) {
            throw "validar_gpu falhou em $slug na rodada $r. Veja $gDir/$slug.err"
        }
    }

    if ($Estrategia) {
        & python "$PSScriptRoot/estrategia_continua.py" conferir $mDir $gDir $seed
        if ($LASTEXITCODE) { throw "Auditoria estrategica falhou na rodada $r" }
    }
    $winnerDir = $gDir
    if ($Sinergias) {
        $pares = if ($Mecanicas) { $ParesMecanicas } else { 0 }
        & python "$PSScriptRoot/sinergias_continuas.py" $rDir $OrigemSinergias $TestesSinergias $pares
        if ($LASTEXITCODE) { throw "Sinergias falharam na rodada $r" }
        $winnerDir = Join-Path $rDir 'sinergias'
    }
    $aprovTot = 0; $candTot = 0; $aprovTop = 0; $candTop = 0
    $dps = @{}; $ehp = @{}
    $melhorou = $false
    foreach ($slug in 'Arc', 'IceShot', 'Eviscerate') {
        $mem = Get-Content -LiteralPath "$gDir/$slug/memoria.json" -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($t in $mem.trials) {
            if ($t.stage -in 'controle','reproducao') { continue }
            $candTot++
            if ([double]$t.score -gt 0) { $aprovTot++ }
            if ($t.stage -eq 'top') {
                $candTop++
                if ([double]$t.score -gt 0) { $aprovTop++ }
            }
        }
        $winner = $mem.campea
        $xmlName = 'campea.xml'
        if ($Estrategia) {
            $winner = Get-Content -LiteralPath "$winnerDir/$slug/estrategica.json" -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($Sinergias) {
                $extra = Get-Content "$winnerDir/$slug/memoria.json" -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($t in $extra.trials) {
                    if ($t.stage -notin 'adaptativa','mecanica') { continue }
                    $candTot++
                    if ($t.score -gt 0) { $aprovTot++ }
                }
            }
            $xmlName = 'estrategica.xml'
        }
        $cdps = [double]$winner.pob.combinedDps
        $cehp = [double]$winner.pob.totalEhp
        $dps[$slug] = $cdps
        $ehp[$slug] = $cehp
        if ($cdps -gt $best[$slug].dps + 0.5 -or ([math]::Abs($cdps - $best[$slug].dps) -le 0.5 -and $cehp -gt $best[$slug].ehp + 0.5)) {
            $best[$slug].dps = $cdps
            $best[$slug].ehp = $cehp
            $best[$slug].xml = ("$winnerDir/$slug/$xmlName").Replace('\', '/')
            $best[$slug].rodada = $r
            $melhorou = $true
        }
    }

    ($best | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $bestPath -Encoding UTF8
    if ($melhorou) { $semGanho = 0; $motivo = 'melhoria' } else { $semGanho++; $motivo = "sem_ganho_$semGanho" }

    $row = "{0}`tOK`t{1}`t{2}`t{3}`t{4}`t{5}`t{6}`t{7}`t{8}/{9}`t{10}/{11}`t{12}`t{13}`t{14}`t{15}`t{16}`t{17}`t{18}`n" -f `
        $r, $fontes.Count, $histCurDps.ToString('F2',$inv), $histCurEhp.ToString('F2',$inv), $curMinAuc.ToString('F3',$inv), `
        ([double]$hm.sp_Arc).ToString('F3',$inv), ([double]$hm.sp_IceShot).ToString('F3',$inv), ([double]$hm.sp_Eviscerate).ToString('F3',$inv), `
        $aprovTot, $candTot, $aprovTop, $candTop, `
        $dps['Arc'].ToString('F1',$inv), $dps['IceShot'].ToString('F1',$inv), $dps['Eviscerate'].ToString('F1',$inv), `
        $ehp['Arc'].ToString('F1',$inv), $ehp['IceShot'].ToString('F1',$inv), $ehp['Eviscerate'].ToString('F1',$inv), $motivo
    [System.IO.File]::AppendAllText($histPath, $row, $utf8)
    Write-Host ("  OK aprov={0}/{1} top={2}/{3} | DPS=[Arc={4:F0}, Ice={5:F0}, Evi={6:F0}] | {7}" -f `
        $aprovTot, $candTot, $aprovTop, $candTop, $dps['Arc'], $dps['IceShot'], $dps['Eviscerate'], $motivo)

    if ($best.Arc.dps -ge $MetaArc -and $best.IceShot.dps -ge $MetaIceShot -and $best.Eviscerate.dps -ge $MetaEviscerate) {
        Write-Host "Parando: todas as metas atingidas!"
        break
    }
    if ($semGanho -ge $Paciencia) {
        Write-Host "Parando: paciencia ($Paciencia) atingida sem melhoria."
        break
    }
}

Write-Host "=== CICLO CONCLUIDO | historico: $histPath | melhor: $bestPath ==="
