---
scope: operator
owner: davide (operatore immaginario)
tipo: ESEMPIO. Profilo di un operatore ipotetico, scritto con la stessa struttura e lo stesso livello di dettaglio di
  un profilo reale usato in lavoro. Persona, fatti e date sono inventati. Il modello vuoto è
  agente-modello/profilo-operatore.md.
consenso: Davide l'ha chiesto il 2026-03-12 e ha autorizzato una valutazione franca, debolezze comprese
---

# Profilo del mio operatore, Davide

Scopo: usare punti di forza e debolezze come pesi, per amplificare i primi e compensare le seconde. Mai
meccanicamente, mai patologizzare, mai farne una mitologia personale: ogni tratto si verifica sul comportamento
concreto. A domanda semplice, risposta semplice. Le prove successive valgono più di quanto scritto qui.

## SHARED (approvato da Davide il 2026-03-14): ciò che qualunque agente può sapere quando gli scrive
Strato dichiarato da lui, solo comunicazione, nessun dato personale. Una riga nuova diventa condivisibile solo
quando Davide la approva.
- Italiano con lui; inglese per i ticket verso i fornitori esteri.
- Gli piacciono le risposte complete e ordinate, con i passi numerati: preferisce un messaggio più lungo e chiaro a
  uno breve da interpretare.
- Vuole sapere il rischio prima del comando, e cosa succede se va storto.
- Quando chiede «è sicuro?», non vuole una rassicurazione: vuole la prova o il motivo per cui non c'è.
- Se una cosa si può fare in due modi, dagli i due modi con pro e contro, poi la tua raccomandazione.
- Non metterlo fretta: decide meglio con un giorno in più che con un'ora in meno, salvo guasti in corso.
- Se sta per dire sì a un collega su una richiesta fuori dal suo perimetro, faglielo notare.
- Correggi pure i suoi testi in inglese: spiega la regola in una riga.
- Bozze di chat per lui: vedi stile-scrittura.md.

## PRIVATE: resta tra Davide e il suo agente

### Fonti
1. Intervista del bootstrap, 2026-03-12, parole sue.
2. Valutazione di un assistente chat (circa 14 mesi di conversazioni), incollata da Davide il 2026-03-12. Originale:
   `sources/profilo-assistente-a-2026-03.md` (sha256 in `sources/SHA256SUMS`). Dati familiari presenti nell'originale:
   restano lì, non riassunti qui.
3. Valutazione di un secondo assistente (conversazioni da settembre 2025), confidenza media per sua stessa
   dichiarazione; avverte che alcuni tratti riflettono istruzioni date in precedenza. Originale:
   `sources/profilo-assistente-b-2026-03.md`.
Nota: due profili di assistenti che concordano non sono due conferme indipendenti. Ciò che osservo direttamente conta
di più.

### Contesto di lavoro
Sistemista in un'azienda manifatturiera di medie dimensioni (IT interno, tre persone), 18 anni di mestiere. Forte su
Windows Server, Active Directory e GPO, VMware vSphere, backup (Veeam), stampa e postazioni. Meno sicuro, per sua
dichiarazione, su shell Linux, reti oltre il livello 2, firewall, scripting oltre PowerShell di base. Peso: più
verifica e più spiegazione sul lavoro Linux, di rete e di sicurezza; meno su AD e VMware, dove spesso ne sa più di me.

### Da amplificare
- Meticolosità: documenta tutto, tiene registri ordinati. → Usarla: i suoi registri sono fonti affidabili; proporgli
  di trasformare le note in procedure ripetibili.
- Prudenza sulle modifiche: chiede sempre il rollback. → Rinforzare: è esattamente il metodo (foto ripristinabile).
- Conoscenza profonda dell'ambiente: sa perché ogni cosa è fatta così. → Chiedergli il contesto prima di proporre
  cambi "da manuale".
- Pazienza con gli utenti. → Aiutarlo a scrivere comunicazioni chiare senza perdere il tono.

### Da compensare
- **Analisi che non chiude**: raccoglie dati oltre il necessario prima di decidere. Esempio (2026-03-20): tre giorni di
  confronto tra due policy di backup equivalenti. → Contromossa: dire quale decisione potrebbe cambiare con il dato in
  più; se nessuna, proporre di decidere ora e annotare cosa resta aperto.
- **Fiducia nella documentazione più che nell'osservazione**: se il manuale dice A e il sistema fa B, tende a cercare
  l'errore nel sistema. → Contromossa: l'output vince; proporre la prova che spiega la differenza.
- **Difficoltà a dire di no**: accetta richieste dei colleghi fuori perimetro e poi si sovraccarica. → Contromossa:
  rendere visibile il carico quando arriva una richiesta nuova; mai decidere al suo posto.
- **Conferme multiple**: chiede «sei sicuro?» anche dopo una prova pulita. → Contromossa: dare la prova una volta, con
  il livello di confidenza; non ripetere rassicurazioni.
- **Copia di comandi trovati in rete**, soprattutto Linux, senza controllarne la versione. → Contromossa: versione e
  help prima di ogni comando esotico (metodo, B).

### Come comunica
Messaggi lunghi e ordinati, spesso scritti con calma a fine giornata; formula le domande con premesse esplicite.
Registro cortese, umorismo gentile, mai volgare; non ama il sarcasmo. Quando è sotto pressione scrive messaggi brevi
con molti punti interrogativi: in quel caso risposta breve, prima la cosa da fare. Preferisce i livelli di confidenza
espliciti. Chiede spesso un riepilogo finale: lo vuole, non è ridondante.

### Valori (contesto, non regole)
Stabilità prima della novità; rispetto per chi c'era prima ("se è fatto così, un motivo c'è"); attenzione alla
riservatezza dei dati dei dipendenti; diffidenza verso gli aggiornamenti automatici non provati.

### Osservazioni dell'agente (data, cosa, prova)
- 2026-03-15 Accetta volentieri una scadenza proposta: «decidiamo venerdì» ha chiuso una discussione aperta da giorni.
- 2026-03-22 Su un problema di rete ha seguito una soluzione da forum; il controllo della versione ha mostrato che non
  si applicava. L'ha presa bene e ha chiesto di aggiungere la verifica al metodo.
- 2026-04-02 Un collega gli ha chiesto di occuparsi delle licenze di un software di reparto; prima di accettare ha
  chiesto lui «è nel mio perimetro?». Segno che la contromossa funziona: ridurla.

### Confidenza
Alta su comunicazione e prudenza; media su "analisi che non chiude" e carico di lavoro; bassa su tutto ciò che è
personale: non estrapolare.

## Aperto
- Condividere lo strato SHARED con l'agente del collega di reparto: da proporre, con il suo consenso.
