# tools/agents

Deleghe a sotto-agenti aperti solo quando servono (regole in `CONTRIBUTING.md`, "Più agenti"; procedura nella
skill `regia`).

- `delega avvia <backend> <modello> <brief.md> [--timeout 30m] [--id D-MMGG-NN]`: crea un git worktree in
  `tmp/deleghe/<id>/wt` dallo stato attuale (HEAD + modifiche ai file tracciati), antepone al brief le regole del
  sotto-agente e lo lancia senza conferme in una finestra `<id>` della sessione tmux `agents`. Backend: `claude`,
  `codex` (scrivono nel worktree), `gemini`, `opencode` (consultazione, cartella vuota). Ambiente ripulito dalle
  chiavi API: claude e codex restano sull'abbonamento.
- `delega stato [<id>]`, `delega esito <id>`: esito.json (rc, durata, `ESITO:` completato/domanda/bloccato/timeout,
  file cambiati), inizio della risposta, diffstat.
- `delega applica <id>`: applica il diff al working tree della regia (dopo la revisione); `delega pulisci <id>`:
  rimuove il worktree, restano brief, prompt, risposta, diff ed esito.
- Test: `tools/agents/tests/test_delega.sh` (repo temporaneo, backend finti, server tmux separato).
- Catalogo dei modelli e profili abilitati: fuori dal repo (vedi skill `regia`, sezione 3).

`agent-esito` e le approvazioni a codice tra due agenti sempre accesi sono stati ritirati il 23/11/2026.
