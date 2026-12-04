#!/usr/bin/env bash
# agents.sh — postazione dell'agente in tmux: a sinistra l'agente (Claude Code in ~/ops), a destra una bash in ~.
# Lo installa la skill avvio-agente alla fine del bootstrap, in ~/agents.sh. Guida per la persona: ~/SESSIONE-AGENTE.md.
#
# Idempotente:
#   - sessione assente             -> la crea (agente a sinistra, bash a destra) e si collega;
#   - sessione e agente presenti   -> si collega e basta;
#   - agente fermo (nel suo pannello c'è solo la shell) -> lo rilancia lì;
#   - pannello o finestra dell'agente spariti -> li ricrea.
# Finestra e pannello si riconoscono da opzioni tmux (@agents=regia, @nick=<nome>), non da nome o id, che cambiano.
# Icona e nome (~/.claude/agente/icona e nome, una riga ciascuno, scelti all'avvio dell'agente) si rileggono a ogni
# lancio: finestra "<icona> <nome>", status-left e titolo del terminale. Solo opzioni di questa sessione.
# La stessa sessione "agents" ospita le finestre delle deleghe (tools/agents/delega, skill regia).
#
# Uso: ~/agents.sh [--dry-run]     Staccarsi: Ctrl+B, D.  Pannelli: Ctrl+B, frecce.
# Variabili: AGENTS_SESSION (agents), AGENTS_DIR (~/ops), AGENTS_NICK (nome dell'agente), AGENTS_CMD (claude).
set -euo pipefail

SESSION="${AGENTS_SESSION:-agents}"
DIR="${AGENTS_DIR:-$HOME/ops}"
CMD="${AGENTS_CMD:-claude}"
ID="$HOME/.claude/agente"
riga() { [[ -r "$1" ]] && head -n 1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' || true; }
NOME=$(riga "$ID/nome"); ICONA=$(riga "$ID/icona")
NICK="${AGENTS_NICK:-${NOME:-agente}}"
ETICHETTA="${ICONA:-🤖} ${NOME:-$NICK}"
DRY=0; [[ "${1:-}" == --dry-run ]] && DRY=1

command -v tmux >/dev/null 2>&1 || { echo "manca tmux: sudo apt install tmux" >&2; exit 2; }
[[ -d "$DIR" ]] || { echo "cartella di lavoro assente: $DIR (AGENTS_DIR)" >&2; exit 2; }
command -v "${CMD%% *}" >/dev/null 2>&1 || { echo "comando dell'agente non trovato: $CMD" >&2; exit 2; }

run() { if (( DRY )); then echo "[dry-run] tmux $*"; else tmux "$@"; fi; }
uno() { [[ $(grep -c . <<<"$1") -eq 1 ]] && echo "$1" || true; }   # esattamente un risultato, altrimenti vuoto
regia() { uno "$(tmux list-windows -t "=$SESSION" -F '#{window_id} #{@agents}' 2>/dev/null | awk '$2=="regia" {print $1}')"; }
agente() { uno "$(tmux list-panes -s -t "=$SESSION" -F '#{pane_id} #{@nick}' 2>/dev/null | awk -v n="$NICK" '$2==n {print $1}')"; }
is_shell() { [[ "$1" =~ ^-?(bash|zsh|sh|dash|fish)$ ]]; }

if ! tmux has-session -t "=$SESSION" 2>/dev/null; then
  echo "sessione $SESSION assente: la creo (agente $NICK in $DIR, bash in $HOME)"
  if (( DRY )); then
    echo "[dry-run] tmux new-session -d -s $SESSION -c $DIR; @agents=regia; @nick=$NICK; send-keys '$CMD'; split-window -h -c $HOME"
    echo "[dry-run] decorazione: \"$ETICHETTA\""; exit 0
  fi
  win=$(tmux new-session -d -P -F '#{window_id}' -s "$SESSION" -c "$DIR")
  tmux set-option -w -t "$win" @agents regia
  pane=$(tmux display-message -p -t "$win" '#{pane_id}')
  tmux set-option -p -t "$pane" @nick "$NICK"
  # Shell nel pannello e comando inviato dopo: se l'agente esce, il pannello resta aperto.
  tmux send-keys -t "$pane" "$CMD" Enter
  tmux split-window -h -d -t "$pane" -c "$HOME"
else
  win=$(regia); pane=$(agente)
  if [[ -z "$pane" && -n "$win" ]]; then
    # Nome cambiato (es. scelto dopo il primo avvio): adotta l'unico pannello già marcato nella finestra dell'agente.
    old=$(uno "$(tmux list-panes -t "$win" -F '#{pane_id} #{@nick}' | awk 'NF==2 {print}')")
    if [[ -n "$old" ]]; then
      pane=${old%% *}; echo "pannello $pane marcato '${old#* }': ora è '$NICK'"
      run set-option -p -t "$pane" @nick "$NICK"
    fi
  fi
  if [[ -z "$win" ]]; then
    echo "finestra dell'agente assente nella sessione $SESSION: la creo"
    (( DRY )) || { win=$(tmux new-window -d -P -F '#{window_id}' -t "=$SESSION:" -c "$DIR"); tmux set-option -w -t "$win" @agents regia; }
  fi
  if [[ -z "$pane" ]]; then
    echo "pannello dell'agente ($NICK) assente: lo ricreo a sinistra"
    if (( ! DRY )); then
      pane=$(tmux split-window -b -h -d -P -F '#{pane_id}' -t "$win" -c "$DIR")
      tmux set-option -p -t "$pane" @nick "$NICK"
      tmux send-keys -t "$pane" "$CMD" Enter
    fi
  else
    cur=$(tmux display-message -p -t "$pane" '#{pane_current_command}')
    if is_shell "$cur"; then
      echo "agente fermo nel pannello $pane (c'è solo $cur): lo rilancio"
      run send-keys -t "$pane" "$CMD" Enter
    else
      echo "sessione $SESSION e agente già attivi (pannello $pane, $cur): mi collego"
    fi
  fi
fi

# Decorazione a ogni lancio, anche a sessione già aperta: un'icona o un nome cambiati si vedono al lancio successivo.
if [[ -n "${win:-}" ]]; then
  run rename-window -t "$win" "$ETICHETTA"
  run set-option -w -t "$win" allow-rename off
fi
run set-option -t "=$SESSION:" status-left "$ETICHETTA │ "
run set-option -t "=$SESSION:" status-left-length 30
run set-option -t "=$SESSION:" set-titles on
run set-option -t "=$SESSION:" set-titles-string "$ETICHETTA"

(( DRY )) && exit 0
[[ -n "${win:-}" ]] && tmux select-window -t "$win"
[[ -n "${pane:-}" ]] && tmux select-pane -t "$pane"
if [[ -n "${TMUX:-}" ]]; then tmux switch-client -t "=$SESSION"; else tmux attach-session -t "=$SESSION"; fi
