---
date: AAAA-MM-GG
closed: no                    # no | AAAA-MM-GG
objects: [<fqdn o nome oggetto>, ...]
author: <utente>
client_ref: <chiave del ticket o ->
type: richiesta               # richiesta | incidente | turno | audit
---

# <oggetto>: <cosa è successo / cosa è stato chiesto>

Richiesta: chi, quando, con quali parole (sintesi, non il testo della mail/ticket).

## Baseline
Foto dello stato di partenza, compreso ciò che altri hanno fatto prima di noi (dnf history, last, log dei job).
Comandi in sola lettura, con l'orario.

## Assessment
Cosa significa la baseline, ipotesi (marcate come tali) e verifiche che le confermano o le scartano.

## Modifiche
Per ogni modifica: comando esatto, orario, chi ha confermato, backup fatto.

## Verifica
Come si è verificato l'esito e cosa si è visto.

## Aperto
Cosa resta, a carico di chi (riportato anche nelle pendenze del README del cliente).

<!-- Voci di altri: non riscrivere, aggiungi "## Aggiornamento AAAA-MM-GG (autore)".
     Se una conclusione si rivela sbagliata: sezione "## Rettifiche" con cosa era sbagliato e come si è verificato. -->
