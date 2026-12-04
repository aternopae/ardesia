#!/usr/bin/env bash
# Installa gli strumenti condivisi per l'utente corrente: link di rx/rxm/rapi/agents-tmux in ~/bin e ~/.rx con file vuoti.
# Non tocca ~/.ssh né il vault: quelli li prepara l'operatore (rxm gen-ssh, rxm vault init).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$HOME/bin" "$HOME/.rx"
chmod 700 "$HOME/.rx"
for t in rx rxm rapi vci agents-tmux ora-check; do
  ln -sfn "$here/$t" "$HOME/bin/$t" && echo "~/bin/$t -> $here/$t"
done
[[ -f "$HOME/.rx/inventory.tsv" ]] || printf '# host\tbastion\tambiente\tcliente      (separatore: TAB; righe con # ignorate)\n' > "$HOME/.rx/inventory.tsv"
[[ -f "$HOME/.rx/apis.tsv" ]] || printf '# nome\tcliente\tbase_url\tauth(bearer|header:Nome)\tttl\tvoce_vault\trete(direct)\topzioni(-|ca=,connect=,read=)   (TAB)\n' > "$HOME/.rx/apis.tsv"
[[ -f "$HOME/.rx/masters.tsv" ]] || printf '# nome\tip\tprofilo(default|legacy-rsa)\tttl(ControlPersist)\tcliente   (separatore TAB)\n' > "$HOME/.rx/masters.tsv"
case ":$PATH:" in *":$HOME/bin:"*) ;; *) echo "ATTENZIONE: ~/bin non è nel PATH";; esac
cat <<'EOF'
Prossimi passi (a mano, vedi tools/README.md):
  1. compila ~/.rx/masters.tsv e ~/.rx/inventory.tsv (bastion e IP: clients/<cliente>/ACCESS.md)
  2. rxm gen-ssh   e aggiungi in cima a ~/.ssh/config:  Include ~/.ssh/rx_masters.conf
  3. rxm vault init
  4. rxm open all ; rxm status
EOF
