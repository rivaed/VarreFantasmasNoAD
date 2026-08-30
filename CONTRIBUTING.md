# Contribuindo

- **Commits:** Conventional Commits em pt-BR (`feat`, `fix`, `docs`, `test`, `chore`…), sem menção a IA.
- **Encoding:** o `.ps1` é UTF-8 **com BOM**.
- **Somente leitura — regra inegociável:** este script nunca deve escrever/alterar
  nada no Active Directory. Qualquer PR que adicione uma ação de escrita (desabilitar
  conta, mover OU, etc.) deve virar um projeto/script separado, não uma flag aqui.
- **lastLogonDate vs lastLogon:** se for mexer na consulta, lembre que `lastLogonDate`
  é replicado (mas com atraso de ~14 dias) e `lastLogon` não é replicado (varia por
  DC). Não confunda os dois nos comentários/README.
- Teste contra um ambiente AD de laboratório antes do PR — a suíte automatizada não
  pode consultar um domínio de verdade.
