# Roadmap del kit

Accanto al `CHANGELOG.md`: il changelog dice cosa è stato consegnato, questo file cosa è in gestazione. Una voce
passa al changelog solo dopo una prova vera su un'istanza (`docs/versionamento.md` §5). L'ordine è indicativo; le voci
non sono impegni e possono cadere. Stato al 2026-12-05.

## Prossimi passi

| Voce | Stato |
|---|---|
| Postazione dell'agente: un solo strumento tra `agente-modello/agents.sh` e `tools/agents-tmux` | da progettare |
| Memoria: tipi `hypothesis` ed `entity`, indice generato, front matter minimo (`id`, `provenance`, `validation_status`) | da progettare |
| `rxm vault add`: voce nuova guidata (nome, tipo, utente; segreto letto senza eco), senza passare dall'editor | proposta |
| Comando di stato separato e solo in lettura (`rxstatus`), da concedere all'agente al posto di `rxm status` | proposta |
| `rapi close`: niente traceback `BrokenPipeError` sulla console quando il client chiude prima della risposta | difetto noto |
| Urna dei suggerimenti come elenco di regole facoltative per le istanze sandbox | parcheggiata |

## Accesso remoto governato

Direzione di lungo periodo per `rx`, `rxm`, `rapi` e `vci`. Il principio: nessuna sequenza di richieste dell'agente
può allargare da sola quello che l'operatore ha concesso; l'agente può solo restringere (revocare).

| Voce | Note |
|---|---|
| Identità separate per operatore e agente (UID diversi), custodia di vault e socket fuori dalla portata dell'agente | prerequisito di tutto ciò che segue: oggi il confine vero è la passphrase del vault (`tools/rxvault.md`) |
| Sblocco del vault a tempo (TTL) | solo dopo la separazione delle identità; finché lo stesso utente esegue l'agente, ogni apertura chiede la passphrase |
| Stati distinti: vault sbloccato, concessione dell'operatore (risorsa, operazioni, durata), sessione attiva | lo sblocco non vale come concessione |
| Revoca: blocco persistente (`lockdown`) che chiude sessioni e invalida concessioni, azionabile anche dall'agente; ripristino solo dall'operatore | |
| Log comune strutturato (JSON, identificativo di correlazione), conservazione e rotazione; logger sotto un'altra identità | oggi: log TSV per strumento, a 600, logrotate mensile |
| Inventario per risorse e interfacce (ssh, REST, PowerCLI), percorsi alternativi con priorità, senza ripieghi non concessi | oggi: `masters.tsv`, `inventory.tsv`, `catalog.tsv` |
| Inoltri aggiunti e tolti su una master già aperta (`-O forward`), SOCKS solo dove serve | oggi: l'inoltro di `vci` |
| `rapi` come intermediario HTTP generico; i monitor (es. ticketing) come consumatori separati | |
| Configurazione unica con schema versionato (YAML validato), migrazione dai TSV con prova a vuoto e rollback | |
| Matrice di test con agenti meno capaci in sandbox: ogni errore osservato diventa un test | avviata con `rxm status --json` (`tools/tests/test_rxm_status.sh`) |

## Conoscenza

| Voce | Note |
|---|---|
| Metadati di provenienza, applicabilità e stato di validazione sui file markdown, leggibili da persone (anche con un editor come Obsidian) e da agenti senza conversioni | si parte dal front matter minimo dei prossimi passi |
| Verbali per attributo e consultazione di una biblioteca tecnica | `docs/08-verbali-e-biblioteca.md`, non implementati |
