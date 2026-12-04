#!/bin/sh
# load-private.sh — hook SessionStart di Claude Code: porta nel contesto della sessione la parte PRIVATE del profilo
# dell'operatore, cifrata con age. Il testo in chiaro va solo sullo stdout (che l'harness aggiunge al contesto), mai su
# disco. Lo installa la skill avvio-agente (passo 2) in ~/.claude/agente/load-private.sh.
#
# Struttura (stessi nomi su ogni postazione):
#   ~/.claude/agente/chiavi/<agente>.key      chiave privata dell'agente (600), resta su questa macchina
#   ~/.claude/agente/chiavi/<agente>.pub      sua chiave pubblica
#   ~/.claude/agente/chiavi/<operatore>.pub   chiave pubblica dell'operatore (la privata la tiene lui, altrove)
#   ~/.claude/agente/rapporto/destinatari.txt le chiavi pubbliche dei destinatari (agente e operatore)
#   ~/.claude/agente/rapporto/profilo-private.md.age
#
# In ~/.claude/settings.json:
#   "hooks": { "SessionStart": [ { "hooks": [ { "type": "command",
#              "command": "~/.claude/agente/load-private.sh" } ] } ] }
#
# Prova: ~/.claude/agente/load-private.sh | head -3   (deve stampare l'intestazione e le prime righe del profilo)
d="$HOME/.claude/agente"
key=$(ls "$d"/chiavi/*.key 2>/dev/null | head -n 1)
f="$d/rapporto/profilo-private.md.age"
[ -r "$f" ] || exit 0          # niente parte PRIVATE: niente da caricare
echo "Profilo dell'operatore, parte PRIVATE (decifrata all'avvio da $f; non citarla fuori da questa sessione):"
if [ -n "$key" ] && command -v age >/dev/null 2>&1; then
  age -d -i "$key" "$f" 2>/dev/null || echo "(decifratura fallita: avvisa l'operatore)"
else
  echo "(manca age o la chiave dell'agente in $d/chiavi: avvisa l'operatore)"
fi
