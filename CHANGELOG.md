# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/).

## [2.1.0] — não lançado

### Adicionado
- Exportação em HTML (`-ExportarHtml` / `-CaminhoHtml`, ou opção `[3]` no menu
  interativo): relatório formatado com cabeçalho (dias considerados, data de geração,
  total encontrado) e tabela dos usuários, pronto para abrir no navegador ou anexar a
  um laudo. Valores de célula são escapados automaticamente pelo `ConvertTo-Html`.
- Teste mecânico novo: garante que `-Head`/`-Title`/`-PreContent`/`-PostContent` do
  `ConvertTo-Html` só recebem string literal — esses 4 parâmetros não são escapados
  pelo cmdlet (ao contrário dos valores de célula), então nunca podem carregar dado
  vindo do AD.

## [2.0.0] — 2026-08-30

### Adicionado
- Parâmetros `-Dias`, `-Exportar`, `-CaminhoCsv`, `-NaoInterativo` para automação e
  agendamento (a v1 sempre dependia de `Read-Host` interativo).
- `PasswordLastSet` incluído no relatório, além de `LastLogonDate`.
- Resultado ordenado por data.
- Códigos de saída definidos (`0`/`1`/`2`/`3`).
- Testes estruturais (Pester, incluindo execução real do caminho "módulo
  ActiveDirectory ausente") e CI no GitHub Actions.

### Corrigido
- **Documentação do `lastLogonDate` estava invertida**: a v1 dizia que esse atributo
  "pode variar conforme o controlador de domínio consultado" — isso é verdade para
  o atributo bruto `lastLogon` (não replicado), mas **não** para `lastLogonDate`
  (replicado entre todos os DCs). A imprecisão real do `lastLogonDate` é um atraso
  de atualização de até ~14 dias (`msDS-LogonTimeSyncInterval`), documentado agora
  corretamente no README e nos comentários do script.

## [1.0.0] — 2025

- Versão original: script interativo linear, sempre via `Read-Host`, com a
  explicação sobre precisão do `lastLogonDate` tecnicamente incorreta.
