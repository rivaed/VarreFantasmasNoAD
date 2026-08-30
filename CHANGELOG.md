# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/).

## [2.0.0] — não lançado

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
