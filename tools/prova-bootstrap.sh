#!/usr/bin/env bash
# prova-bootstrap.sh: avvia Claude Code su una copia del kit con una HOME finta e un ambiente ripulito, per provare il
# bootstrap (skill avvio-agente) come lo vedrebbe una persona nuova: niente ~/.claude/CLAUDE.md, niente agente, skill,
# memoria, cronologia, ~/.rx, ~/.ssh, ~/.gitconfig, variabili della sessione corrente.
#
# Uso: tools/prova-bootstrap.sh [--credenziali] [--base DIR] [--secca]
#   (default)      nella home finta si fa /login: token nuovo, nessun legame con la tua sessione
#   --credenziali  copia ~/.claude/.credentials.json nella home finta (solo il file, mai letto né stampato).
#                  ATTENZIONE: se la prova rinnova il token OAuth, la tua sessione normale può dover rifare il login.
#   --base DIR     dove creare la home finta (default /tmp)
#   --secca        prepara tutto e stampa il comando, senza avviare claude
set -euo pipefail
CRED=0 BASE=/tmp SECCA=0
while [[ $# -gt 0 ]]; do
  case $1 in
    --credenziali) CRED=1 ;;
    --base) BASE=$2; shift ;;
    --secca) SECCA=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "opzione sconosciuta: $1" >&2; exit 2 ;;
  esac; shift
done
KIT=$(cd "$(dirname "$0")/.." && pwd)
BIN=$(readlink -f "$(command -v claude)") || { echo "claude non trovato nel PATH" >&2; exit 1; }
H=$(mktemp -d "$BASE/prova-kit.XXXXXX")/home
mkdir -p "$H/.claude" "$H/bin"
chmod 700 "$H"
ln -s "$BIN" "$H/bin/claude"
cp -a "$KIT" "$H/ardesia"
rm -rf "$H/ardesia/.git"
if [[ $CRED -eq 1 ]]; then
  install -m 600 "$HOME/.claude/.credentials.json" "$H/.claude/.credentials.json"
  echo "credenziali copiate (file, non letto)"
fi
ENVV=(HOME="$H" USER="$USER" LOGNAME="$USER" SHELL=/bin/bash TERM="${TERM:-xterm-256color}" LANG="${LANG:-C.UTF-8}"
      PATH="$H/bin:/usr/local/bin:/usr/bin:/bin" DISABLE_AUTOUPDATER=1)
echo "home finta: $H"
echo "contenuto di ~/.claude nella prova: $(ls -A "$H/.claude" | tr '\n' ' ')"
echo "avvio:      cd $H/ardesia && env -i ${ENVV[*]} claude"
echo "pulizia:    rm -rf ${H%/home}"
[[ $SECCA -eq 1 ]] && exit 0
cd "$H/ardesia"
exec env -i "${ENVV[@]}" "$H/bin/claude"
