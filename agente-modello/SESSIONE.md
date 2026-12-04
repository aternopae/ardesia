---
scope: operator
---

<!-- Per la persona, non per l'agente. La skill avvio-agente la copia in ~/SESSIONE-AGENTE.md. -->

# La sessione del tuo agente: guarda, riavvia, ferma, avvia

L'agente gira in tmux, sessione `agents`, finestra `regia`: **a sinistra l'agente** (Claude Code in `~/ops`), **a
destra una bash** in `~`. La finestra porta l'icona e il nome dell'agente (`~/.claude/agente/icona` e `nome`).

## Avvia o riprendi
```bash
~/agents.sh              # crea la sessione se manca, rilancia l'agente se è fermo, poi ti collega
~/agents.sh --dry-run    # mostra cosa farebbe, senza toccare niente
```
Lanciarlo due volte non fa danni: se sessione e agente ci sono già, si collega e basta.

## Guarda
```bash
tmux ls                  # c'è una riga "agents:"?
tmux attach -t agents    # entra nella sessione
```
Dentro tmux (il prefisso è `Ctrl+b`, poi il tasto):

| Tasti | Cosa fa |
|---|---|
| `Ctrl+b` `d` | esci lasciando tutto acceso (*detach*) |
| `Ctrl+b` frecce | passa da un pannello all'altro |
| `Ctrl+b` `w` | elenco delle finestre (anche quelle delle deleghe) |
| `Ctrl+b` `z` | ingrandisci o riduci il pannello corrente |
| `Ctrl+b` `[` | scorri indietro (esci con `q`) |

## Riavvia l'agente
Nel pannello di sinistra esci da Claude Code (`/exit`, oppure `Ctrl+c` due volte): resta la bash. Poi `claude`, o
dall'esterno `~/agents.sh`, che se lo trova fermo lo rilancia nello stesso pannello. Per riprendere l'ultima
conversazione: `claude --continue`.

## Ferma tutto
```bash
tmux kill-session -t agents
```
Chiude agente, bash e finestre delle deleghe. Il lavoro scritto (file, memoria, storia) resta; si perde solo quello
che era a metà nella conversazione.

## Se qualcosa non va
- **`~/agents.sh` dice che manca tmux o `claude`**: installali (`docs/01-setup-wsl.md` del kit).
- **Colori o caratteri strani da un client Windows**: il client deve dichiararsi `xterm-256color` e usare UTF-8; sulla
  macchina serve un locale di default (`locale charmap` deve dire `UTF-8`).
- **L'agente non sa chi è** (nome sbagliato o generico): manca l'import in `~/.claude/CLAUDE.md`; vedi la skill
  `avvio-agente`, passo 7.
