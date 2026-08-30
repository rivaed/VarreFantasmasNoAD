# Testes estruturais do VarreFantasmasNoAD.ps1 (Pester 5).
# Nao pode consultar um Active Directory de verdade (exige um dominio real) — valida
# sintaxe, encoding, parametros, e o comportamento real de "modulo ActiveDirectory
# ausente" (que roda de fato neste ambiente, ja que o modulo genuinamente nao existe
# aqui). Comportamento de consulta real: CI windows-latest + ambiente AD de teste.

BeforeAll {
    $script:CaminhoScript = Join-Path (Split-Path -Parent $PSScriptRoot) 'VarreFantasmasNoAD.ps1'
    $tokens = $null; $erros = $null
    $script:Ast = [System.Management.Automation.Language.Parser]::ParseFile(
        $script:CaminhoScript, [ref]$tokens, [ref]$erros)
    $script:ErrosParse = $erros
    $script:Conteudo = Get-Content -Path $script:CaminhoScript -Raw
}

Describe 'Sintaxe e encoding' {
    It 'faz parse sem erros de sintaxe' {
        $script:ErrosParse | Should -BeNullOrEmpty
    }

    It 'esta salvo como UTF-8 com BOM' {
        $bytes = [System.IO.File]::ReadAllBytes($script:CaminhoScript)[0..2]
        $bytes | Should -Be @(0xEF, 0xBB, 0xBF)
    }

    It 'declara #Requires -Version 5.1' {
        (Get-Content -Path $script:CaminhoScript -TotalCount 5) -join "`n" |
            Should -Match '#Requires -Version 5\.1'
    }
}

Describe 'Documentacao correta sobre lastLogonDate' {
    It 'NAO afirma que lastLogonDate varia por controlador de dominio (isso e do lastLogon bruto, nao do lastLogonDate replicado)' {
        $script:Conteudo | Should -Not -Match 'lastLogonDate pode variar conforme o controlador'
    }

    It 'documenta o atraso de replicacao de ~14 dias do lastLogonDate' {
        $script:Conteudo | Should -Match '14 dias'
    }
}

Describe 'Parametros e saidas' {
    It 'aceita -Dias, -Exportar, -CaminhoCsv, -ExportarHtml, -CaminhoHtml e -NaoInterativo' {
        $nomes = $script:Ast.ParamBlock.Parameters.Name.VariablePath.UserPath
        $nomes | Should -Contain 'Dias'
        $nomes | Should -Contain 'Exportar'
        $nomes | Should -Contain 'CaminhoCsv'
        $nomes | Should -Contain 'ExportarHtml'
        $nomes | Should -Contain 'CaminhoHtml'
        $nomes | Should -Contain 'NaoInterativo'
    }

    It 'modo nao interativo sem -Dias sai com erro claro, sem travar em Read-Host' {
        $script:Conteudo | Should -Match 'Modo nao interativo exige -Dias'
    }
}

Describe 'Exportacao HTML' {
    It 'toda chamada a ConvertTo-Html usa -Head/-Title/-PostContent literais (nunca dado do AD, evita HTML injection via ConvertTo-Html)' {
        # -Head/-Title/-PreContent/-PostContent NAO sao escapados pelo ConvertTo-Html
        # (confirmado no codigo-fonte oficial do PowerShell) — ao contrario dos valores
        # de celula (auto-escapados via HtmlEncode). Guarda mecanica: esses parametros
        # so podem receber string literal fixa. -Body fica de fora de proposito: recebe
        # o retorno (ja escapado) de 'ConvertTo-Html -Fragment', nunca dado cru.
        $chamadas = $script:Ast.FindAll({
                param($no)
                $no -is [System.Management.Automation.Language.CommandAst] -and
                $no.GetCommandName() -eq 'ConvertTo-Html'
            }, $true)
        $chamadas.Count | Should -BeGreaterThan 0
        $parametrosSensiveis = @('Head', 'Title', 'PreContent', 'PostContent')
        foreach ($chamada in $chamadas) {
            for ($i = 0; $i -lt $chamada.CommandElements.Count; $i++) {
                $elemento = $chamada.CommandElements[$i]
                if ($elemento -is [System.Management.Automation.Language.CommandParameterAst] -and
                    $parametrosSensiveis -contains $elemento.ParameterName) {
                    $valor = $elemento.Argument
                    if (-not $valor -and ($i + 1) -lt $chamada.CommandElements.Count) {
                        $valor = $chamada.CommandElements[$i + 1]
                    }
                    $valor | Should -BeOfType [System.Management.Automation.Language.StringConstantExpressionAst] `
                        -Because "-$($elemento.ParameterName) em '$($chamada.Extent.Text)' precisa ser string literal, nao variavel"
                }
            }
        }
    }

    It 'o item "Exportar para HTML" existe no menu interativo' {
        $script:Conteudo | Should -Match 'Exportar para HTML'
    }
}

Describe 'Comportamento real: modulo ActiveDirectory ausente' {
    It 'termina com aviso claro e nao trava quando o modulo nao esta instalado (executado de verdade neste ambiente)' {
        # Este bloco RODA o script de verdade — o modulo ActiveDirectory genuinamente
        # nao existe no ambiente de testes (Linux/CI sem RSAT), entao o guard-clause
        # do script e exercitado por completo, nao so lido como texto.
        $saida = & pwsh -NoProfile -NonInteractive -File $script:CaminhoScript -NaoInterativo -Dias 90 2>&1
        $codigoSaida = $LASTEXITCODE
        $codigoSaida | Should -Be 1
        ($saida -join "`n") | Should -Match 'ActiveDirectory'
    }
}
