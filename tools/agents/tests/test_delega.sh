#!/usr/bin/env bash
# Test di tools/agents/delega con backend finti, in un repo temporaneo e su un server tmux separato
# (TMUX_TMPDIR): non tocca il repo reale né la sessione "agents" dell'operatore.
set -euo pipefail
DELEGA=$(readlink -f "$(dirname "$0")/../delega")
T=$(mktemp -d); trap 'tmux kill-server 2>/dev/null || true; rm -rf "$T"' EXIT
export TMUX_TMPDIR="$T/tmux"; mkdir -p "$TMUX_TMPDIR"; unset TMUX
export DELEGA_TMUX=test-deleghe
ok=0; ko=0
check() { if eval "$2"; then ok=$((ok+1)); else ko=$((ko+1)); echo "FALLITO: $1"; fi; }
attendi() { local i; for i in $(seq 1 50); do grep -q '"stato":"concluso"' "$1" 2>/dev/null && return 0; sleep 0.2; done; return 1; }

# backend finto: "claude" modifica un file, ne crea uno e chiude con ESITO; "codex" chiede una decisione
mkdir -p "$T/bin"
cat > "$T/bin/claude" <<'EOF'
#!/usr/bin/env bash
cat > /dev/null; echo "riga nuova" >> a.txt; echo "nuovo" > b.txt
[ -n "${FAKE_API_KEY:-}" ] && echo "chiave visibile" >> a.txt
printf 'ESITO: completato\nmodificato a.txt, creato b.txt\n'
EOF
cat > "$T/bin/codex" <<'EOF'
#!/usr/bin/env bash
out=""; while [ $# -gt 0 ]; do [ "$1" = "-o" ] && out="$2"; shift; done
cat > /dev/null; printf 'ESITO: domanda\nA o B?\n' > "$out"
EOF
chmod +x "$T/bin/"*; export PATH="$T/bin:$PATH" FAKE_API_KEY=segreto

cd "$T"; git init -q repo; cd repo; git config user.email t@t; git config user.name t
echo base > a.txt; git add a.txt; git commit -qm base
echo "modifica non committata" >> a.txt          # deve finire nella base del worktree
echo "Aggiungi una riga ad a.txt" > "$T/brief.md"

out=$("$DELEGA" avvia claude haiku "$T/brief.md" --timeout 30s)
id=$(sed -n 's/^\(D-[0-9]*-[0-9]*\) avviato.*/\1/p' <<<"$out")
check "id assegnato" '[[ -n "$id" ]]'
check "esito concluso" 'attendi tmp/deleghe/$id/esito.json'
check "esito completato" 'grep -q "\"esito\":\"completato\"" tmp/deleghe/$id/esito.json'
check "2 file nel diff" 'grep -q "\"file_cambiati\":2" tmp/deleghe/$id/esito.json'
check "worktree con modifica non committata" 'grep -q "modifica non committata" tmp/deleghe/$id/wt/a.txt'
check "chiave API tolta" '! grep -q "chiave visibile" tmp/deleghe/$id/wt/a.txt'
check "repo della regia intatto" '[[ ! -e b.txt ]] && ! grep -q "riga nuova" a.txt'
check "preambolo nel prompt" 'grep -q "ESITO: completato" tmp/deleghe/$id/prompt.md && grep -q "Aggiungi una riga" tmp/deleghe/$id/prompt.md'
check "applica" '"$DELEGA" applica $id >/dev/null && grep -q "riga nuova" a.txt && [[ -e b.txt ]]'
check "pulisci" '"$DELEGA" pulisci $id >/dev/null && [[ ! -e tmp/deleghe/$id/wt ]] && [[ -s tmp/deleghe/$id/diff.patch ]]'

out=$("$DELEGA" avvia codex gpt-6-luna "$T/brief.md" --timeout 30s)
id2=$(sed -n 's/^\(D-[0-9]*-[0-9]*\) avviato.*/\1/p' <<<"$out")
check "secondo id diverso" '[[ "$id2" != "$id" ]]'
check "domanda registrata" 'attendi tmp/deleghe/$id2/esito.json && grep -q "\"esito\":\"domanda\"" tmp/deleghe/$id2/esito.json'
check "nessun diff con domanda" 'grep -q "\"file_cambiati\":0" tmp/deleghe/$id2/esito.json'
check "backend sconosciuto" '! "$DELEGA" avvia vibe x "$T/brief.md" 2>/dev/null'
check "modello non valido" '! "$DELEGA" avvia claude "a b" "$T/brief.md" 2>/dev/null'
"$DELEGA" pulisci "$id2" >/dev/null

echo "ok=$ok ko=$ko"; [[ $ko -eq 0 ]]
