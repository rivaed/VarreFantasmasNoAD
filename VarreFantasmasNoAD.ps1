#Requires -Version 5.1
<#
.SYNOPSIS
    Identifica usuarios ATIVOS no Active Directory que nao fazem logon ha mais de X dias.

.DESCRIPTION
    Consulta o atributo lastLogonDate (derivado de lastLogonTimestamp) de contas
    habilitadas. Esse atributo E REPLICADO entre todos os Controladores de Dominio —
    ao contrario do atributo bruto lastLogon, que nao e replicado e por isso varia
    conforme o DC consultado. lastLogonDate tem, no entanto, um atraso de atualizacao
    de ate ~14 dias por padrao (msDS-LogonTimeSyncInterval), para reduzir trafego de
    replicacao — ou seja, o valor mostrado pode estar ate ~14 dias desatualizado em
    relacao ao logon real mais recente. Leia "Sobre a precisao" no README.

    Este script e SOMENTE LEITURA: nao altera nenhuma conta no Active Directory.

.PARAMETER Dias
    Numero de dias de inatividade a considerar. Sem este parametro, pergunta.

.PARAMETER Exportar
    Exporta o relatorio para CSV em vez de so mostrar na tela.

.PARAMETER CaminhoCsv
    Caminho do arquivo CSV de saida. Padrao: C:\AD_Relatorios\UsuariosInativos_ativos_<dias>dias.csv

.PARAMETER ExportarHtml
    Exporta o relatorio para HTML (formatado, para abrir no navegador ou anexar a um
    laudo) alem de qualquer outra saida pedida.

.PARAMETER CaminhoHtml
    Caminho do arquivo HTML de saida. Padrao: C:\AD_Relatorios\UsuariosInativos_ativos_<dias>dias.html

.PARAMETER NaoInterativo
    Nao pergunta nada — exige -Dias. Implica -Exportar se -CaminhoCsv/-Exportar nao
    forem informados (modo nao interativo sempre precisa de uma saida utilizavel).

.EXAMPLE
    .\VarreFantasmasNoAD.ps1
    Modo interativo: pergunta os dias e o que fazer com o resultado.

.EXAMPLE
    .\VarreFantasmasNoAD.ps1 -NaoInterativo -Dias 90 -Exportar
    Gera o CSV direto, sem perguntas — para agendar como tarefa periodica.

.EXAMPLE
    .\VarreFantasmasNoAD.ps1 -NaoInterativo -Dias 90 -ExportarHtml
    Gera so o relatorio em HTML, sem CSV — para anexar num laudo de atendimento.
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Script de console interativo: mensagens de progresso fazem parte da UX.')]
[CmdletBinding()]
param(
    [ValidateRange(1, 3650)]
    [int]$Dias,

    [switch]$Exportar,

    [ValidateNotNullOrEmpty()]
    [string]$CaminhoCsv,

    [switch]$ExportarHtml,

    [ValidateNotNullOrEmpty()]
    [string]$CaminhoHtml,

    [switch]$NaoInterativo
)

# Console em UTF-8 para acentos em pt-BR.
try { chcp 65001 > $null } catch { Write-Verbose 'chcp indisponivel (normal fora do console do Windows).' }

if (-not (Get-Module -ListAvailable -Name ActiveDirectory)) {
    Write-Warning 'O modulo ActiveDirectory nao foi encontrado. Instale o RSAT (Windows 10/11) ou a feature "AD DS and AD LDS Tools" (Windows Server).'
    exit 1
}
Import-Module ActiveDirectory

if (-not $Dias) {
    if ($NaoInterativo) {
        Write-Warning 'Modo nao interativo exige -Dias.'
        exit 2
    }
    $entrada = Read-Host 'Informe o numero de dias de inatividade (ex: 90)'
    if (-not [int]::TryParse($entrada, [ref]$null) -or [int]$entrada -le 0) {
        Write-Warning 'Valor invalido. Informe um numero inteiro maior que zero.'
        exit 2
    }
    $Dias = [int]$entrada
}

$dataLimite = (Get-Date).AddDays(-$Dias)

Write-Host ''
Write-Host "Procurando usuarios ATIVOS que nao logam ha mais de $Dias dias..."
Write-Host "(lastLogonDate pode estar ate ~14 dias desatualizado — veja o README)"
Write-Host ''

try {
    $usuariosInativos = Get-ADUser -Filter { Enabled -eq $true -and lastLogonDate -lt $dataLimite } -Properties lastLogonDate, PasswordLastSet |
        Select-Object Name, SamAccountName, Enabled, LastLogonDate, PasswordLastSet |
        Sort-Object LastLogonDate
}
catch {
    Write-Warning "Erro ao consultar o Active Directory: $_"
    exit 3
}

if (-not $usuariosInativos -or @($usuariosInativos).Count -eq 0) {
    Write-Host "Nenhum usuario ativo inativo encontrado com mais de $Dias dias."
    exit 0
}

$total = @($usuariosInativos).Count
Write-Host "Total encontrado: $total usuario(s)."
Write-Host ''

function Export-Relatorio {
    param($Dados, $CaminhoDestino)
    $pasta = Split-Path -Path $CaminhoDestino -Parent
    if ($pasta -and -not (Test-Path -Path $pasta)) {
        New-Item -Path $pasta -ItemType Directory -Force | Out-Null
    }
    try {
        $Dados | Export-Csv -Path $CaminhoDestino -NoTypeInformation -Encoding UTF8
        Write-Host ''
        Write-Host "Arquivo exportado com sucesso:"
        Write-Host $CaminhoDestino
        return $true
    }
    catch {
        Write-Warning "Erro ao exportar o arquivo: $_"
        return $false
    }
}

function Export-RelatorioHtml {
    param($Dados, $CaminhoDestino, $Resumo)
    $pasta = Split-Path -Path $CaminhoDestino -Parent
    if ($pasta -and -not (Test-Path -Path $pasta)) {
        New-Item -Path $pasta -ItemType Directory -Force | Out-Null
    }
    try {
        # -Head/-Title/-PostContent recebem SOMENTE texto literal fixo — nunca dado
        # consultado/digitado no AD. $Resumo e $Dados entram via -Body/pipeline, mas
        # ja chegam pre-escapados: ConvertTo-Html aplica HtmlEncode em todo valor de
        # celula automaticamente (confirmado no codigo-fonte do PowerShell).
        $fragmentoResumo = $Resumo | ConvertTo-Html -Fragment -As List
        $html = $Dados | ConvertTo-Html `
            -Head '<meta charset="utf-8"><style>body{font-family:"Segoe UI",Arial,sans-serif;margin:2em;color:#222;} table{border-collapse:collapse;margin-bottom:1.5em;} th,td{border:1px solid #ccc;padding:6px 12px;text-align:left;} th{background:#2c3e50;color:#fff;} tr:nth-child(even){background:#f5f5f5;}</style>' `
            -Title 'Relatorio - VarreFantasmasNoAD' `
            -Body ('<h1>VarreFantasmasNoAD — usuarios ativos sem logon recente</h1>' + $fragmentoResumo) `
            -PostContent '<p><em>Relatorio somente leitura — nenhuma conta foi alterada no Active Directory.</em></p>'
        $html | Set-Content -Path $CaminhoDestino -Encoding UTF8
        Write-Host ''
        Write-Host "Arquivo HTML exportado com sucesso:"
        Write-Host $CaminhoDestino
        return $true
    }
    catch {
        Write-Warning "Erro ao exportar o arquivo HTML: $_"
        return $false
    }
}

$resumoHtml = @(
    [pscustomobject]@{ Campo = 'Dias de inatividade considerados'; Valor = $Dias }
    [pscustomobject]@{ Campo = 'Gerado em'; Valor = (Get-Date).ToString('dd/MM/yyyy HH:mm') }
    [pscustomobject]@{ Campo = 'Total de usuarios encontrados'; Valor = $total }
)
$pediuCsv = $Exportar -or $CaminhoCsv
$pediuHtml = $ExportarHtml -or $CaminhoHtml

if ($NaoInterativo -or $pediuCsv -or $pediuHtml) {
    if ($pediuCsv -or ($NaoInterativo -and -not $pediuHtml)) {
        $destino = if ($CaminhoCsv) { $CaminhoCsv } else { Join-Path 'C:\AD_Relatorios' "UsuariosInativos_ativos_${Dias}dias.csv" }
        [void](Export-Relatorio -Dados $usuariosInativos -CaminhoDestino $destino)
    }
    if ($pediuHtml) {
        $destinoHtml = if ($CaminhoHtml) { $CaminhoHtml } else { Join-Path 'C:\AD_Relatorios' "UsuariosInativos_ativos_${Dias}dias.html" }
        [void](Export-RelatorioHtml -Dados $usuariosInativos -CaminhoDestino $destinoHtml -Resumo $resumoHtml)
    }
}
else {
    Write-Host "O que voce deseja fazer?"
    Write-Host "[1] Exibir no PowerShell"
    Write-Host "[2] Exportar para CSV (em C:\AD_Relatorios)"
    Write-Host "[3] Exportar para HTML (em C:\AD_Relatorios)"
    $escolha = Read-Host "Digite 1, 2 ou 3"

    switch ($escolha) {
        '1' {
            Write-Host ''
            $usuariosInativos | Format-Table Name, SamAccountName, LastLogonDate, PasswordLastSet -AutoSize
            Read-Host 'Pressione Enter para sair' | Out-Null
        }
        '2' {
            $destino = Join-Path 'C:\AD_Relatorios' "UsuariosInativos_ativos_${Dias}dias.csv"
            [void](Export-Relatorio -Dados $usuariosInativos -CaminhoDestino $destino)
            Read-Host 'Pressione Enter para sair' | Out-Null
        }
        '3' {
            $destinoHtml = Join-Path 'C:\AD_Relatorios' "UsuariosInativos_ativos_${Dias}dias.html"
            [void](Export-RelatorioHtml -Dados $usuariosInativos -CaminhoDestino $destinoHtml -Resumo $resumoHtml)
            Read-Host 'Pressione Enter para sair' | Out-Null
        }
        default {
            Write-Warning 'Opcao invalida. Nenhuma acao realizada.'
        }
    }
}

Write-Host ''
Write-Host 'Execucao concluida.'
