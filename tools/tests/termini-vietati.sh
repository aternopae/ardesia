#!/usr/bin/env bash
# termini-vietati.sh: cerca nel kit i termini che non devono uscire (nomi di clienti, persone, host, domini,
# indirizzi). L'elenco sta FUORI dal repository, un termine per riga (righe vuote e con # ignorate), indicato da
# ARDESIA_TERMINI. Il confronto ignora maiuscole e minuscole; i termini sono testo, non espressioni regolari.
#
# Uso: ARDESIA_TERMINI=~/.config/ardesia/termini.txt tools/tests/termini-vietati.sh [--storia]
#   (default)  file tracciati e file nuovi non ignorati dell'albero di lavoro
#   --storia   anche tutti i commit raggiungibili (da usare prima di ogni pubblicazione: ciò che si pubblica è la storia)
# Exit: 0 nessun termine trovato, 1 trovati, 2 uso.
set -euo pipefail
STORIA=0
[[ ${1:-} == --storia ]] && STORIA=1
[[ -n ${ARDESIA_TERMINI:-} && -r $ARDESIA_TERMINI ]] || { echo "imposta ARDESIA_TERMINI (elenco fuori dal repo)" >&2; exit 2; }
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
case "$(readlink -f "$ARDESIA_TERMINI")" in "$PWD"/*) echo "l'elenco non deve stare nel repository" >&2; exit 2 ;; esac

PAT=$(mktemp); trap 'rm -f "$PAT"' EXIT
grep -v '^[[:space:]]*\(#\|$\)' "$ARDESIA_TERMINI" > "$PAT" || true
[[ -s $PAT ]] || { echo "elenco vuoto" >&2; exit 2; }

trovati=0
if git ls-files -z --cached --others --exclude-standard | xargs -0 -r grep -n -i -F -f "$PAT" -- 2>/dev/null; then
  trovati=1
fi
if [[ $STORIA -eq 1 ]]; then
  for c in $(git rev-list --all); do
    if git grep -n -i -F -f "$PAT" "$c" -- 2>/dev/null; then trovati=1; fi
  done
  if git log --all --format='%H %an <%ae> %s%n%b' | grep -n -i -F -f "$PAT"; then trovati=1; fi
fi
[[ $trovati -eq 0 ]] && echo "termini-vietati: nessun termine trovato" || echo "termini-vietati: TROVATI (sopra)" >&2
exit $trovati
