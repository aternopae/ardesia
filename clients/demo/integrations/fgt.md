---
name: fgt
client: demo
family: tecnica
status: proposta          # proposta | lettura | attiva | sospesa | dismessa
system: FortiGate <modello>, FortiOS <versione> (da /api/v2/monitor/system/status al collaudo)
base_url: https://10.99.0.1
access: rapi
auth: utente REST API (config system api-user), token Bearer, profilo in sola lettura
credentials: dedicate     # utenza tecnica: chi la custodisce e chi la rigenera, qui sotto
vault: api-demo-fgt
network: forti-c2l
authorized_by: <chi, quando>
updated: AAAA-MM-GG
---

# FortiGate per DEMO (REST API)

## Scopo
Diagnosi in sola lettura: routing (`router/lookup`), policy lookup, sessioni, stato di interfacce e tunnel IPsec,
lettura della configurazione (policy, indirizzi, statiche). Procedura: skill `net-fortigate`.

## Credenziali
Utente REST API `claude-ro` con accprofile in sola lettura e trusthost limitato all'IP con cui la WSL arriva al
FortiGate (vedi `docs/04-fortigate-rest.md` del kit). Token nel vault di chi lo usa, voce `api-demo-fgt`. Chi lo
rigenera: <nome/ruolo>. Il token sul FortiGate non scade da solo: la revoca è a carico di chi gestisce il firewall.

## Perimetro di lettura
`/api/v2/monitor/**` e `/api/v2/cmdb/**`, VDOM `root` (parametro `vdom=` se ce ne sono altri). Escluse dalla policy:
backup della configurazione, admin e api-user, certificati, debug, firmware. Log non abilitati.

## Operazioni di scrittura ammesse
Nessuna (`status: proposta`). Le modifiche le fa chi gestisce il firewall; noi consegniamo diagnosi e proposta.

## Query, chiamate e regole ricorrenti
- Stato: `rapi read demo-fgt GET /api/v2/monitor/system/status`
- Quale interfaccia/rotta per un IP: `rapi read demo-fgt GET /api/v2/monitor/router/lookup --query destination=<ip>`
- Policy lookup: `rapi read demo-fgt GET /api/v2/monitor/firewall/policy-lookup --query srcintf=<if> --query sourceip=<ip> --query dest=<ip> --query protocol=tcp --query destport=<p> --query sourceport=40000`
- Policy (campi ridotti): `rapi read demo-fgt GET /api/v2/cmdb/firewall/policy --query format='policyid|name|srcintf|dstintf|srcaddr|dstaddr|service|action' --out ./tmp/fgt-policy.json`

## Domande aperte
- Impronta del certificato verificata da un secondo percorso (pendenza 2 del README).
- Il trusthost deve contenere l'IP visto dal FortiGate: con openfortivpn nella WSL è l'IP di `ppp0`; con FortiClient
  su Windows è l'IP della VPN assegnato a Windows (WSL2 esce in NAT dietro Windows).

## Storia
- (nessuna voce)
