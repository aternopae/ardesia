# Changelog del kit

Versioni e regole: `docs/versionamento.md`. Cosa è in gestazione: `ROADMAP.md`. Prima versione numerata: 0.1.0; prima, consegne senza numero (in fondo).

## 0.2.0 (2026-12-05)
### Migrazioni, prima di tutto
- **Vault v2** (`tools/rxvault.md`, sezione "Aggiornamento dalla 0.1.x"). Formato nuovo, tipizzato:
  `voce<TAB>tipo<TAB>utente<TAB>segreto` con intestazione `# rx-vault 2`; tipi `ssh-password`, `api-token`, `vcenter`,
  `ssh-key-passphrase`. Gli strumenti leggono ancora il v1: dopo l'aggiornamento tutto funziona come prima, e la
  migrazione (`rxm vault check`, poi `rxm vault migrate`) si fa quando si vuole, con la stessa passphrase, il v1
  archiviato e il rollback scritto. Si scrive solo v2. Provata su un'istanza il 2026-12-05: 24 voci su 24, 6 domande
  sul tipo, una voce con nome diverso dalla master trovata dal `check`.
- `rx`: nuovo codice di uscita **11**, socket della master non raggiungibile da questo processo (sandbox
  dell'agente). Prima lo stesso caso usciva con 4 (master chiusa) e portava a chiedere `rxm open` invano.
### Strumenti
- `tools/rxvault.sh` (nuovo): funzioni comuni del vault, incluse da `rxm` e `vci`; `rapi` ha la sua lettura dei due
  formati. Il chiaro solo in variabili e pipe; scrittura in `vault.gpg.new`, rilettura e confronto, poi al posto del
  vault, il precedente in `vault.gpg.prev`.
- `rxm vault`: `edit` con **una** passphrase per sessione, editor riaperto sulle righe sbagliate (mai i segreti a
  video), niente riscrittura se non cambia niente; `check` (formato, voci senza segreti, confronto con `masters.tsv`,
  `apis.tsv` e chiavi); `migrate`; `keys list|protect|unprotect`: passphrase casuale e mai mostrata sulle chiavi di
  `~/.rx/keys/`, registrata nel vault e usata da `rxm open` da sé. Facoltativo e guidato.
- `vci login` prende la credenziale dal vault (voce `vcenter-<nome corto>`, o `VCI_VAULT_ENTRY`) e la passa al runner
  su una pipe; senza voce, Get-Credential come prima. Una riga per comando in `~/.rx/vci.log` (codice su una riga, file
  con sha256).
- `rxm status` riscritto: raggruppato per cliente e tipo dal catalogo facoltativo `~/.rx/catalog.tsv` (colonna
  `accesso`: `rxm` o `manuale[:motivo]`), filtri `-c`/`-t`, `-v`, colonna RX ("si può usare rx?"); **`--json`** per gli
  agenti con `schema_version`, `capabilities` (exec, get, put), `reason_code`, `next_action`, `agent_can_activate`
  sempre `false` (contratto in `tools/README.md`). Nessuna connessione nuova.
- Stato "chiusa" solo quando ssh dice che il socket è assente o morto; ogni altro errore con il socket presente è
  `unknown` / `SOCKET_NOT_REACHABLE` / `rerun_with_escalation`. Nato da una prova con un modello meno capace in una
  sandbox (2026-12-03, ripetuta il 2026-12-05): lì ssh si ferma su "Bad owner or permissions" dei file di `/etc/ssh`
  e la master aperta risultava chiusa. Prima e dopo la correzione, stesso prompt: prima chiedeva `rxm open`, dopo
  l'escalation. Stesso criterio per il proxy (`stale` solo se morto).
- `rx put`: `chown root:root` solo se il comando gira come root.
### Test
- `tools/tests/test_rxm_status.sh` (ssh e ssh-add finti, 23 casi), `tools/tests/test_vault.sh` (vault finto con HOME e
  GNUPGHOME temporanee, 40 casi, lo lancia l'operatore), `tools/tests/prova-interattiva-vault.sh` (shell di prova per i
  comandi interattivi), `test_rapi.py` con i due formati del vault.
### Documenti
- `README.md` riscritto. `tools/rxvault.md` (nuovo). `tools/README.md`: contratto di `rxm status --json`, vault v2,
  catalogo. `CLAUDE.md`: codice 11 e lettura dello stato. `PRIMI-PASSI.md`, `docs/04-fortigate-rest.md`: righe del
  vault nel formato v2. `ROADMAP.md` (nuovo): cosa è in gestazione, accanto a questo file.
  `rxm proxy up` lo attiva l'operatore (prima `tools/README.md` diceva che poteva lanciarlo anche l'agente, in
  contrasto con lo status).

## 0.1.1 (2026-12-05)
### Sicurezza
- **`rxm vault init` e `rxm vault edit` lasciavano il vault in chiaro in `/dev/shm`** fino al riavvio della macchina
  (o della WSL), in un file `rxvault.XXXXXX` leggibile solo dal proprietario (600). Il nome del file temporaneo stava
  in una variabile `local`: all'uscita della funzione la variabile non esiste più, la `trap EXIT` che doveva
  cancellarlo si fermava su `set -u` (`tmp: unbound variable`) e il file restava. Presente dal 2026-10-20, prima
  della 0.1.0, quindi anche nella 0.1.0.
  - **Correzione** (`tools/rxm`): nome del file in una variabile globale; il file viene cancellato con `shred -u`
    subito dopo la cifratura e anche quando l'editor o gpg falliscono o rxm viene interrotto (INT, TERM, HUP).
    Se gpg fallisce, `rxm vault` esce con il codice di gpg invece di proseguire in silenzio.
  - **Cosa fare** se si è usato `rxm vault init` o `edit` con una versione precedente: `ls -l /dev/shm/rxvault.*`;
    ogni file trovato è una copia in chiaro del vault di quel momento: `shred -u /dev/shm/rxvault.*`. Un riavvio
    della macchina (in WSL `wsl --shutdown` da Windows) svuota comunque `/dev/shm`. Se la macchina è condivisa con
    altri utenti con privilegi di root, o se `/dev/shm` è finito in un backup, valutare il cambio dei segreti
    contenuti in quel vault.
  - Collaudo: per `init`, `edit`, `edit` con gpg che fallisce ed `edit` interrotto da TERM, nessun residuo in
    `/dev/shm`; la 0.1.0 lascia un residuo in tutti e quattro i casi (gpg ed editor finti, HOME temporanea).

## 0.1.0 (2026-12-04)
- **Regole orizzontali** nel metodo: tre perimetri dell'operatore (clienti, azienda, personale) e classe × perimetro
  della macchina (sezione F); "Censimenti e CMDB" (sezione D: la realtà vince, lo strato dell'agente come prove
  datate, più CMDB autorevoli ciascuno per il suo scopo, ogni sessione è una verifica); ruolo dell'istanza (officina
  e sandbox, o istanza del gruppo) al passo 0 della skill e in `postazione.md`. In uso su un'istanza dal 2026-11-28
  (perimetri) e dal 2026-12-04 (censimenti).
- **Postazione tmux dell'agente**: `agente-modello/agents.sh` (in `~/agents.sh`): sessione `agents`, agente a sinistra
  in `~/ops`, bash a destra in `~`; idempotente (si collega, rilancia l'agente fermo, ricrea pannello o finestra,
  adotta il pannello quando il nome cambia); finestra e pannello riconosciuti da opzioni tmux. Collaudato su una
  sessione di prova (creazione, ricollegamento, rilancio, pannello sparito, nome scelto dopo); il collegamento finale
  da terminale vero è da provare. Guida per la persona: `agente-modello/SESSIONE.md` (in `~/SESSIONE-AGENTE.md`).
- **Icona dell'agente**: con il nome l'agente sceglie un'emoji (`~/.claude/agente/nome` e `icona`); `agents.sh` la
  rilegge a ogni lancio per finestra, status-left e titolo del terminale. Idea dalle istanze di Marco Guardigli e Klaudija Stefan.
- **PRIVATE cifrato e caricato all'avvio**: skill `avvio-agente` passo 2.4 (chiavi age dell'agente e dell'operatore,
  `rapporto/profilo-private.md.age`, fonti cifrate) e `agente-modello/load-private.sh`, hook `SessionStart` che
  decifra sullo stdout, mai su disco. In uso su un'istanza dal 2026-12-02. Cassetto chiuso a chiave: protegge dalla
  lettura casuale e dalle copie che escono dalla macchina; root può aprirlo (la chiave sta nella stessa home) solo
  con un atto deliberato. La skill lo dice all'operatore.
- **Urna dei suggerimenti**: `agente-modello/urna/` (regole e registro) e `agente-modello/urna.sh`, hook
  `SessionStart` che segnala le voci non registrate senza leggerle; skill passo 7.4, metodo sezione F. Canale per
  mandare file, lezioni e skill a un'istanza sandbox: l'agente cataloga, l'operatore decide. Da collaudare.
- **Eccezioni di perimetro**: modello `agente-modello/eccezioni-perimetro.md` (riga prima del materiale, scopo,
  scadenza, chiusura) e regola nel metodo, sezione F; la skill lo crea al passo 0 e fa segnalare i residui fuori
  perimetro.
- `agente-modello/tmux.conf`: tmux di base per la postazione (mouse, appunti via OSC 52 anche da ssh, colori pieni,
  storia lunga), installato dalla skill al passo 7.3. Idee da `mysetup` di Marco Guardigli (github.com/mgua).
- Crediti nel `README.md`: icona, decorazione tmux, PRIVATE caricato all'avvio, eccezioni di perimetro e guida della
  sessione vengono da idee delle istanze di Marco Guardigli e Klaudija Stefan (MIT), riscritte per il kit.
- `docs/08-verbali-e-biblioteca.md`: idea di fondo, verbali per attributo (valore, data, natura, prova), titolare del
  censimento, consultazione di una biblioteca tecnica. Non implementata; esempi in `clients/demo/` dopo il collaudo.
- `docs/versionamento.md` (revisione 0.1, candidata): versionamento adattato dalla guida di Contrappunto; la skill
  `avvio-agente` registra `kit:` e `versione:` del modello nei file generati; `tools/tests/termini-vietati.sh`.
- `tools/vci`: PowerCLI verso un vCenter con la sessione aperta dall'operatore (`vci login`) e riusata da Claude
  (`vci status`, `vci run`); su disco solo l'identificativo di sessione, TLS verificato; vCenter raggiungibile solo da
  un bastion con `VCI_VIA` (inoltro sulla master rxm, `VCI_PORT`; in uso dal 2026-11-30); permessi in
  `.claude/settings.json` (login negato, run con conferma); descrittore d'esempio `clients/demo/integrations/vcenter.md`.

## Consegne senza numero (prima dell'adozione)
- 2026-11-28, archivio `kit-agenti-2026-11-28.tgz` (nome di lavoro precedente al rinomino), sha256
  `532d02d46c1b43c2aae0d0fe8d37c25f9bac540db947b162c4abecaa2203ee8c`, preparato per un collega; consegna da
  confermare.
- 2026-11-28, prima pubblicazione su GitHub, commit `0df56e0`, con il contenuto qui sotto.

### Contenuto della prima pubblicazione (2026-11-28)
- `docs/07-conoscenza-cifrata.md`: idea di fondo dei blocchi markdown cifrati inline per perimetro e per operatore
  (chiavi per destinatario, intestazione leggibile, vault per postazione, sblocco per turno). Non implementata.
- `docs/01-setup-wsl.md`: requisiti (WSL2 e almeno un harness) e pacchetti raccomandati per gruppo (base, accessi,
  tempo, Python, documenti e OCR, PDF da HTML con Playwright, Node, CLI degli agenti, PowerShell facoltativo).
- `tools/ora-check`: confronto dell'orologio con time server NTP (default INRIM), in sola lettura.
- Metodo, sezione G **Tempo**: data e ora da un sistema sincronizzato, mai a mente; salvataggio in UTC, visualizzazione
  nel fuso IANA dell'operatore (dalla postazione); regola su accensione e spegnimento (sezione E).
- **Agente personale**: `BOOTSTRAP.md`, skill `avvio-agente` (intervista, profilo anche dagli assistenti chat,
  nome, genere, carattere, avatar, stile, metodo, collegamento), modelli in `agente-modello/`, esempio
  `esempi/klara/identita.md`; carattere di default **Ardesia** (`esempi/ardesia/`, identità e avatar SVG); metodo personale (classi, punteggio, foto, postazione) in `agente-modello/metodo.md`.
- `rapi`: autenticazione `basic`, `pin` del certificato, opzione `popup` (approvazione Sì/No su Windows).
- `rxm`: salto `via` (apparato raggiungibile solo dal bastion), autenticazione a chiave `key:<file>:<utente>`,
  commento delle chiavi con il proprietario.
- Più agenti: skill `regia`, `tools/agents/delega`, `tools/agents-tmux`; regole in `CONTRIBUTING.md` ("Più agenti").
- `net-comware` aggiornata.
- `docs/06-agente-da-zero.md`: guida per avviare un agente da zero (identità, profilo dell'operatore, classi di
  conoscenza, punteggio di attendibilità, foto per il rollback, perimetro, condivisione).

## 2026-11-24
- Prima versione.
