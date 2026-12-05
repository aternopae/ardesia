#!/usr/bin/env bash
# test_rxm_status.sh: regressione di 'rxm status' (tabella e --json) con ssh e ssh-add finti, in una HOME di prova.
# Nessuna connessione: ssh/ssh-add sono script che rispondono secondo FAKE_<nome>=open|closed|eperm.
# Casi nati dalle prove con un modello meno capace sotto sandbox (2026-12-03): socket presente ma connect negato
# (EPERM) letto come "chiusa" e proxy "stale" con invito a 'rxm proxy up'.
# Uso: tools/tests/test_rxm_status.sh   (exit 0 tutti superati, 1 almeno un fallimento)
set -uo pipefail
RXM="$(cd "$(dirname "$0")/.." && pwd)/rxm"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export HOME="$T/home"; mkdir -p "$HOME/.rx/cm" "$HOME/.rx/agents" "$T/bin"
fails=0; n=0
ok()  { n=$((n+1)); echo "ok   $1"; }
ko()  { n=$((n+1)); fails=$((fails+1)); echo "FAIL $1"; [[ -n "${2:-}" ]] && echo "     $2"; }

# ssh finto: -O check -> stato da FAKE_<nome> (trattini in _); il nome è l'ultimo argomento
cat > "$T/bin/ssh" <<'EOF'
#!/usr/bin/env bash
name="${@: -1}"; v="FAKE_${name//-/_}"; st="${!v:-closed}"
case "$st" in
  open)   exit 0 ;;
  eperm)  echo "Control socket connect($HOME/.rx/cm/$name): Operation not permitted" >&2; exit 255 ;;
  badconf) printf 'Bad owner or permissions on /etc/ssh/ssh_config.d/20-systemd-ssh-proxy.conf\r\n' >&2; exit 255 ;;
  *)      echo "Control socket connect($HOME/.rx/cm/$name): No such file or directory" >&2; exit 255 ;;
esac
EOF
# ssh-add finto: stato da FAKE_AGENT=on|locked|eperm|dead
cat > "$T/bin/ssh-add" <<'EOF'
#!/usr/bin/env bash
case "${FAKE_AGENT:-dead}" in
  on)     echo "256 SHA256:xxx chiave (ED25519)"; exit 0 ;;
  locked) echo "The agent has no identities." ; exit 1 ;;
  eperm)  echo "Error connecting to agent: Operation not permitted" >&2; exit 2 ;;
  *)      echo "Error connecting to agent: Connection refused" >&2; exit 2 ;;
esac
EOF
chmod 755 "$T/bin/ssh" "$T/bin/ssh-add"; export PATH="$T/bin:$PATH"

printf 'bast\t192.0.2.10\tdefault\t8h\tdemo\tkey\n'               >  "$HOME/.rx/masters.tsv"
printf 'dev\t192.0.2.20\tdefault\t8h\tdemo\tpassword\tbast\n'      >> "$HOME/.rx/masters.tsv"
printf 'manu\t192.0.2.30\tdefault\t8h\tdemo\tkey\n'                >> "$HOME/.rx/masters.tsv"
printf 'orfana\t192.0.2.40\tdefault\t8h\tdemo\tpassword\n'         >> "$HOME/.rx/masters.tsv"
printf 'host1.demo.test\t192.0.2.10\t-\tdemo\n' >  "$HOME/.rx/inventory.tsv"
printf 'dev\t-net\t-\tdemo\n'                   >> "$HOME/.rx/inventory.tsv"
printf 'manu.demo.test\t=192.0.2.30\t-\tdemo\n' >> "$HOME/.rx/inventory.tsv"
printf '# nome\ttipo\thostname\triservatezza\tdescrizione\taccesso\n' >  "$HOME/.rx/catalog.tsv"
printf 'manu\tbastion\t-\t-\tsolo da desktop remoto\tmanuale:desktop remoto\n' >> "$HOME/.rx/catalog.tsv"
# socket dell'agent inoltrato per bast (serve un vero socket unix perché proxy_state usa -S)
python3 -c "import socket,sys; s=socket.socket(socket.AF_UNIX); s.bind(sys.argv[1])" "$HOME/.rx/agents/bast.sock"

j() { "$RXM" status --json | jq -r --arg n "$1" ".masters[] | select(.name==\$n) | $2"; }
expect() { local got; got=$(j "$1" "$2"); [[ "$got" == "$3" ]] && ok "$4" || ko "$4" "atteso '$3', avuto '$got'"; }

# 1. tutto chiuso
export FAKE_bast=closed FAKE_dev=closed FAKE_manu=closed FAKE_orfana=closed FAKE_AGENT=dead
expect bast .reason_code MASTER_CLOSED            "chiusa: MASTER_CLOSED"
expect bast .proxy null                           "chiusa: proxy non mostrato (niente 'stale' a master chiusa)"
expect dev  .reason_code VIA_CLOSED               "via chiusa: VIA_CLOSED"
expect manu .reason_code MANUAL_ONLY              "accesso manuale: MANUAL_ONLY anche se chiusa"
expect bast .agent_can_activate false             "agent_can_activate sempre false"

# 2. sandbox: socket presente, connect negato (caso del 3/12)
touch "$HOME/.rx/cm/bast"   # il file del socket c'è (basta che esista)
export FAKE_bast=eperm
expect bast .master_state unknown                 "EPERM: stato unknown, non closed"
expect bast .reason_code SOCKET_NOT_REACHABLE     "EPERM: SOCKET_NOT_REACHABLE"
expect bast .next_action rerun_with_escalation    "EPERM: escalation, non rxm open"
out=$("$RXM" status)
grep -q 'ATTENZIONE: socket presenti ma non raggiungibili' <<<"$out" && ok "EPERM: avviso in testa alla tabella" || ko "EPERM: avviso in testa alla tabella"
grep -q "rxm proxy up" <<<"$out" && ko "tabella: nessun invito a 'rxm proxy up'" || ok "tabella: nessun invito a 'rxm proxy up'"

# 2b. sandbox di Codex: ssh non parte per la configurazione di sistema (caso del 5/12)
export FAKE_bast=badconf
expect bast .master_state unknown                 "ssh_config rifiutata, socket presente: unknown, non closed"
expect bast .next_action rerun_with_escalation    "ssh_config rifiutata: escalation, non rxm open"
rm -f "$HOME/.rx/cm/bast"
expect bast .master_state closed                  "ssh_config rifiutata, socket assente: closed"

# 3. master aperta, proxy nei vari stati
export FAKE_bast=open
FAKE_AGENT=on     expect bast '.capabilities.put' ready              "aperta, proxy on: put pronto"
FAKE_AGENT=dead   expect bast '.capabilities.exec' ready             "aperta, proxy morto: exec pronto (rx ripiega su sshr)"
FAKE_AGENT=dead   expect bast .reason_code PUT_NEEDS_PROXY           "aperta, proxy morto: PUT_NEEDS_PROXY"
FAKE_AGENT=eperm  expect bast .proxy unknown                         "aperta, agent in EPERM: proxy unknown, non stale"
FAKE_AGENT=eperm  expect bast .reason_code PROXY_NOT_REACHABLE       "aperta, agent in EPERM: PROXY_NOT_REACHABLE"
FAKE_AGENT=locked expect bast .proxy locked                          "aperta, keychain bloccato: locked"

# 4. via aperta, master chiusa; master senza inventario
export FAKE_dev=closed FAKE_orfana=open
expect dev .reason_code MASTER_CLOSED             "via aperta, master chiusa: MASTER_CLOSED"
expect orfana .reason_code NO_INVENTORY_ROW       "aperta ma senza inventario: NO_INVENTORY_ROW"

# 5. contratto: schema e campi
[[ $("$RXM" status --json | jq -r .schema_version) == 1 ]] && ok "schema_version 1" || ko "schema_version 1"
"$RXM" status --json | jq -e '.generated_at | test("Z$")' >/dev/null && ok "generated_at in UTC" || ko "generated_at in UTC"

echo "$((n - fails))/$n superati"
(( fails == 0 ))
