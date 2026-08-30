# VarreFantasmasNoAD

Auditoria somente-leitura do Active Directory: usuários ativos sem logon recente.
Arquivo único, zero dependências, Windows PowerShell 5.1.

## Regras do projeto

- **Somente leitura, sempre.** Nunca adicionar uma ação que desabilite/mova/altere
  contas — esse é o contrato do projeto (o próprio nome do repo e o README prometem
  isso). Uma ferramenta de correção seria um projeto separado.
- **`lastLogonDate` é replicado entre DCs** (ao contrário do `lastLogon` bruto), mas
  tem atraso de atualização de até ~14 dias. Não reintroduzir a afirmação incorreta
  de que ele "varia por controlador de domínio" — essa era a explicação errada da v1,
  corrigida depois de pesquisa contra a documentação oficial da Microsoft.
- A sintaxe `-Filter { ... -lt $variavel }` (variável DateTime sem aspas extras
  dentro do bloco) é a forma correta e documentada — não trocar por interpolação de
  string dentro do filtro (isso quebra o parser do AD module).
- UTF-8 com BOM obrigatório no `.ps1`.
- **`ConvertTo-Html`: `-Head`/`-Title`/`-PreContent`/`-PostContent` só recebem string
  literal fixa do script — nunca `$Dias`, nome de domínio, nem qualquer dado
  consultado/digitado.** Esses 4 parâmetros não são escapados pelo cmdlet (ao
  contrário dos valores de célula, que passam por `HtmlEncode` automaticamente).
  Dado dinâmico (resumo com Dias/data/total) entra via `-Body`, mas só depois de
  passar por `ConvertTo-Html -Fragment` (já escapado) — nunca uma string montada à
  mão. Guarda mecânica no Pester (AST) trava qualquer variável nesses 4 parâmetros.

## Verificação

- Sintaxe: `pwsh -c "[...]::ParseFile(...)"` (Docker ou nativo).
- Pester: `Invoke-Pester -Path ./tests` — o teste do caminho "módulo ActiveDirectory
  ausente" roda de verdade (o módulo genuinamente não existe fora do Windows/RSAT).
  A consulta real ao AD só pode ser validada num domínio de laboratório de verdade.
- CI (GitHub Actions, windows-latest): lint + Pester.

## Commits

Conventional Commits em pt-BR, sem menção a IA.
