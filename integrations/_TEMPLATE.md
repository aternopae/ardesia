---
name: <nome breve, es. jira>
client: <cliente>
family: governance        # governance | tecnica | posta
status: proposta          # proposta | lettura | attiva | sospesa | dismessa
system: <prodotto e versione, es. Jira Data Center 9.x / Sophos XGS SFOS 21 / Exchange Online>
base_url: <URL o "da definire">
access: <mcp:<connettore> | rapi | manuale>
auth: <PAT personale | API token | utente API dedicato | OAuth del connettore>
credentials: personali        # personali (nominative, ognuno le sue) | dedicate (utenza tecnica, chi la custodisce)
vault: api-<cliente>-<nome>   # nome della voce nel vault di ognuno, mai il segreto
network: <percorsi di ACCESS.md da cui è raggiungibile, es. fortinet-c2l>
authorized_by: <chi, quando>  # ok del cliente/azienda all'accesso
updated: AAAA-MM-GG
---

# <Sistema> per <cliente>

## Scopo
Perché ci serve (governance: tracciamento, report; tecnica: oggetti gestiti; posta: tipi di messaggi).

## Credenziali
Se `personali`: ogni operatore che lavora sul cliente inserisce le proprie nel proprio vault, con la voce indicata.
Le azioni (commenti, worklog, modifiche) risultano a nome di chi le ha fatte.

## Perimetro di lettura
Cosa si legge (progetti, filtri, oggetti, cartelle), compresi dati di colleghi se concordato.

## Operazioni di scrittura ammesse
Elenco chiuso (es. "commento sui ticket assegnati all'operatore", "worklog"). Tutto il resto è vietato.
Vuoto finché `status` non è `attiva`.

## Query, chiamate e regole ricorrenti
JQL salvate, endpoint, regole di classificazione della posta: la definizione, non l'output.

## Domande aperte
Cosa manca per passare allo stato successivo.

## Storia
Link alle voci di `../history/` che riguardano l'integrazione (attivazione, collaudo, incidenti).
