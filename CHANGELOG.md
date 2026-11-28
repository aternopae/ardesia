# Changelog del kit

## 2026-11-28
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
