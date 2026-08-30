# 👻 VarreFantasmasNoAD

[![CI](https://github.com/rivaed/VarreFantasmasNoAD/actions/workflows/ci.yml/badge.svg)](https://github.com/rivaed/VarreFantasmasNoAD/actions/workflows/ci.yml)

Script PowerShell **somente leitura** que identifica contas **ativas** no Active
Directory que não fazem logon há mais de X dias. Ideal para auditoria e manutenção
do domínio.

Este script **não altera nada no AD** — apenas consulta e gera relatório.

---

## ⚠️ Aviso

Execute apenas com permissões de leitura no domínio, por profissionais autorizados.

---

## 🚀 Como usar

```powershell
.\VarreFantasmasNoAD.ps1
```

Modo interativo: pergunta os dias de inatividade e o que fazer com o resultado
(exibir na tela ou exportar CSV).

### Modo não interativo (automação / tarefa agendada)

```powershell
.\VarreFantasmasNoAD.ps1 -NaoInterativo -Dias 90 -Exportar
```

### Parâmetros

| Parâmetro | Descrição |
|---|---|
| `-Dias <N>` | Dias de inatividade a considerar. Sem este parâmetro, pergunta. |
| `-Exportar` | Exporta para CSV em vez de só perguntar o que fazer. |
| `-CaminhoCsv <arquivo>` | Caminho do CSV. Padrão: `C:\AD_Relatorios\UsuariosInativos_ativos_<dias>dias.csv` |
| `-NaoInterativo` | Não pergunta nada — exige `-Dias`. |

**Códigos de saída:** `0` sucesso (mesmo sem resultados) · `1` módulo ActiveDirectory
ausente · `2` argumento inválido · `3` erro na consulta ao AD.

---

## 📐 Sobre a precisão do `lastLogonDate`

O atributo usado (`lastLogonDate`, derivado de `lastLogonTimestamp`) **é replicado**
entre todos os Controladores de Domínio — ao contrário do atributo bruto `lastLogon`
(esse sim varia por DC). Mas `lastLogonDate` tem um **atraso de atualização de até
~14 dias por padrão** (`msDS-LogonTimeSyncInterval`), para reduzir tráfego de
replicação. Ou seja: o valor pode estar até ~14 dias desatualizado em relação ao
logon real mais recente — considere essa margem ao definir o limite de dias.

*(A v1 deste script tinha essa explicação invertida — dizia que o valor "variava
conforme o DC consultado", o que é verdade para `lastLogon` mas não para
`lastLogonDate`. Corrigido na v2.)*

---

## 📝 O que mudou da v1

- Parâmetros para automação/agendamento (`-Dias`, `-Exportar`, `-CaminhoCsv`,
  `-NaoInterativo`) em vez de sempre depender de `Read-Host`.
- Corrigida a explicação sobre a precisão do `lastLogonDate` (veja acima).
- Relatório agora inclui `PasswordLastSet` também, para mais contexto.
- Resultado ordenado por data (mais inativos primeiro).
- Códigos de saída definidos, para uso em scripts/tarefas agendadas.

---

## 📌 Limitações da validação

Não há como consultar um Active Directory de verdade fora de um domínio real — a
validação automatizada cobre sintaxe, parâmetros e o caminho de "módulo ausente"
(que roda de verdade no CI). **Teste num ambiente AD de laboratório antes de usar em
produção**, e valide os resultados contra o que você já sabe do seu domínio.

---

## 📝 Requisitos

- Windows Server (ou Windows 10/11 com RSAT) com o módulo `ActiveDirectory`
- Permissões de leitura no Active Directory

## 📄 Licença

[MIT](LICENSE).

---

**Feito por [rivaed](https://github.com/rivaed) – onde há fantasma, há comando.**
