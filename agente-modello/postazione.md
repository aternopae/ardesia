---
scope: operator
---

<!-- Manifesto della postazione: uno per ogni macchina su cui gira l'agente. Sta sulla macchina, non viaggia. -->

# Postazione: <nome macchina>

- **Operatore**: sede abituale <città>, fuso `<nome IANA, es. Europe/Rome>` (metodo, G). Time server di riferimento: <es. il controller di dominio, o ntp1.inrim.it ntp2.inrim.it ntp.inrim.it>.
- **Tipo**: <fissa | portatile>
- **Dove**: <es. WSL sul mio portatile | VM nella rete del cliente X | server dell'azienda>
- **Perimetro (cosa può conservare)**: <es. tutti i miei clienti | solo il cliente X, più classi product e operator>
- **Mai qui**: <es. dati di altri clienti: host, IP, persone, log, configurazioni, documenti>
- **Chi altro può leggere la home dell'agente**: <es. gli amministratori del cliente: cronologia, bozze, memoria>
- **Eccezioni**: si registrano PRIMA in `eccezioni-perimetro.md` (data, percorso, origine, scopo, chi autorizza,
  scadenza) e si cancellano alla scadenza.
- **Tracce**: le cronologie delle sessioni scadono dopo <N> giorni (`cleanupPeriodDays` in `~/.claude/settings.json`).
- **Posta letta da qui**: solo il messaggio che serve, filtrato per mittente o oggetto; mai "gli ultimi N".
