---
name: disk-triage
description: Diagnosi di filesystem pieni, in crescita o con inode esauriti su un host Linux raggiunto con rx. Usare per richieste su spazio disco, df, partizioni piene.
---
# Diagnosi spazio disco (solo lettura)

Nessuna cancellazione o troncamento senza conferma esplicita.

1. Panoramica spazio e inode:
   ```
   rx <host> <<'EOF'
   df -hPT -x tmpfs -x devtmpfs -x overlay
   echo ---
   df -iP -x tmpfs -x devtmpfs -x overlay | awk 'NR==1 || $5+0 > 80'
   EOF
   ```
2. Per ogni filesystem oltre l'85%, principali consumatori (resta sul filesystem con -x):
   ```
   rx <host> <<'EOF'
   timeout 120 du -xh --max-depth=2 <mountpoint> 2>/dev/null | sort -rh | head -20
   EOF
   ```
3. File cancellati ma ancora aperti (spazio non liberato):
   ```
   rx <host> <<'EOF'
   if command -v lsof >/dev/null; then lsof -nP +L1 2>/dev/null | head -30
   else find /proc/[0-9]*/fd -lname '*(deleted)' -printf '%p -> %l\n' 2>/dev/null | head -30; fi
   EOF
   ```
4. Log e journal:
   ```
   rx <host> <<'EOF'
   journalctl --disk-usage 2>/dev/null
   find /var/log -xdev -type f -size +100M -exec ls -lh {} + 2>/dev/null
   EOF
   ```
5. Report finale come tabella: filesystem, uso %, inode %, principale consumatore,
   causa probabile, intervento proposto (con il comando esatto). Gli interventi sono
   solo proposte: non eseguirli.
