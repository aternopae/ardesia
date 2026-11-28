# Cliente DEMO: scheda

> Cliente d'esempio del kit. Copia la cartella per ogni cliente vero (`clients/<sigla>/`) e riempi da qui.

## Chi
- Cliente: <ragione sociale>. Sedi/datacenter: <sede> (`demo.example`).
- Referenti: nome, ruolo, quando scrivergli (persone ricavate da mail e ticket: ruolo, non i messaggi).
- Lingua verso il cliente: italiano.

## Perimetro
- In carico: <patching Linux, firewall in lettura, ...>.
- Fuori perimetro: <host/sistemi da non proporre mai>.

## Dove sta cosa
| Cosa | Dove |
|---|---|
| Accesso | `ACCESS.md` |
| Oggetti (host, apparati, famiglie) | `inventory/` |
| Procedure | skill `demo-*`; vendor `net-fortigate`; generiche `disk-triage` |
| Nostro codice per il cliente | `tools/` |
| API, ticketing, posta | `integrations/` (FortiGate: proposta) |
| Incidenti, richieste, turni | `history/` |

## Pendenze aperte
Un'unica lista. Chiusa = riga barrata con data e link alla voce.

| # | Pendenza | Stato / in attesa di | Voce di storia |
|---|---|---|---|
| 1 | Utente REST API in sola lettura sul FortiGate (accprofile, trusthost = IP della VPN) | cliente | - |
| 2 | Impronta del certificato del FortiGate verificata da un secondo percorso, poi `pin=` in `apis.tsv` | operatore | - |
| ~~0~~ | ~~Esempio di pendenza chiusa~~ (AAAA-MM-GG, [voce](history/AAAA-MM-GG-slug.md)) | chiusa | - |
