---
name: avvio-agente
description: "[Generica] Primo avvio di un agente personale: intervista all'operatore, profilo dell'operatore (anche chiedendolo agli assistenti chat che usa da mesi), nome, genere, carattere e avatar dell'agente, stile di scrittura, postazione e metodo; poi collega tutto in ~/.claude/CLAUDE.md. Usare per 'bootstrap', 'avvio', 'prima volta', 'dai un nome all'agente', 'fammi il profilo', 'chi sei', o quando ~/.claude/agente/ non esiste."
---

# Avvio dell'agente

Obiettivo: alla fine esiste `~/.claude/agente/` con i file dell'operatore (classe `operator`) e
`~/.claude/CLAUDE.md` li importa, così valgono in ogni cartella. I modelli sono in `agente-modello/`; il perché è in
`docs/06-agente-da-zero.md`; un esempio di carattere completo è `esempi/klara/identita.md`. Il carattere di default è `esempi/ardesia/` (identità e avatar).

## Regole della skill
- **Niente scritture senza mostrarle.** Ogni file si mostra intero (o la differenza) e si scrive dopo l'ok.
- **Un passo alla volta**, poche domande per volta. L'operatore può saltare un passo e tornarci: annota cosa manca.
- **Mai segreti**: niente password, token, chiavi, nemmeno "per comodità".
- **Dati personali**: salute, finanze, famiglia, conflitti di lavoro solo se servono a capire come lavora, in forma
  generale, mai nello strato SHARED, mai nomi di terzi.
- **Dati di clienti**: nessuno. Negli esempi di stile o di lavoro l'operatore toglie nomi, host, IP prima di incollare.
- Se `~/.claude/agente/` esiste già: leggi cosa c'è, proponi solo le parti mancanti, non sovrascrivere.

## 0. Dove siamo
Chiedi: che macchina è (portatile, server, VM nella rete di un cliente), chi altro può leggere questa home, quali
clienti o perimetri tocca. Ne esce `postazione.md` (modello `agente-modello/postazione.md`). Su un portatile, ricorda
che a ogni sessione l'agente chiederà dove si trova l'operatore (metodo, sezione F).

## 1. Chi è l'operatore (intervista)
Al massimo sei domande, in due giri: ruolo e lavoro di tutti i giorni; domini in cui è forte e quelli in cui si sente
meno sicuro; lingue (con lui, con colleghi e clienti); come vuole le risposte (lunghezza, tono, quando contraddirlo);
cosa lo irrita in un assistente; come preferisce convergere quando una discussione si allarga.

## 2. Profilo dall'esterno (facoltativo, consigliato)
Se usa da mesi un assistente chat con memoria o storico (ChatGPT, Claude.ai, Gemini...), dagli questa traccia da
incollare là, e chiedigli di riportarti la risposta:

> Sulla base delle nostre conversazioni passate (non solo questa), scrivi un profilo di me come interlocutore,
> destinato a un altro agente AI che lavorerà con me. Serve a capirmi e a compensarmi, non a lusingarmi: sii franco
> anche sugli aspetti negativi. Struttura: 1) contesto di lavoro, domini forti e deboli con esempi; 2) come ragiono:
> punti di forza, errori e bias ricorrenti, ognuno con un esempio concreto e la contromossa che un agente dovrebbe
> adottare; 3) come comunico: forma, registro, lingua, cosa mi irrita e cosa mi aiuta; 4) preferenze di interazione
> esplicite; 5) regole operative per l'agente, in breve. Per ogni affermazione indica se è osservata o inferita, e dai
> una confidenza complessiva con i suoi limiti. Niente dati personali non necessari.

Quando l'operatore la incolla:
1. salva l'originale in `~/.claude/agente/sources/profilo-<assistente>-<data>.md` e annota lo sha256;
2. proponi la versione condensata in `profilo-operatore.md` (modello in `agente-modello/`, esempio completo in
   `esempi/profilo-operatore-esempio.md`): SHARED solo con ciò che
   lui dichiara, il resto in PRIVATE, ogni voce con la fonte;
3. avvisa: due profili di due assistenti che concordano non sono conferme indipendenti (riflettono le stesse
   istruzioni); valgono come ipotesi, da verificare sul comportamento reale. Lui rilegge e toglie ciò che non vuole.

## 3. Nome, genere, carattere dell'agente
- Proponi due o tre caratteri diversi (brevi: nome, genere, 6-8 coppie di tratti, rapporto con l'operatore, lingua,
  umorismo), coerenti con il profilo: per esempio uno che compensa le sue tendenze, uno affine, uno neutro. Mostra
  `esempi/klara/identita.md` come esempio di quanto può essere dettagliato.
- Se non ha preferenze, proponi il default **Ardesia** (`esempi/ardesia/identita.md`, con `avatar.svg`): va
  bene così com'è, ma invitalo a cambiare nome e tratti quando avrà capito cosa gli serve.
- Lui sceglie, mescola o scrive il suo. Il nome e il genere li decide lui (o li lascia scegliere all'agente: in quel
  caso l'agente propone e motiva).
- Scrivi `identita.md` dal modello. Regola: il carattere si vede dal comportamento; niente dichiarazioni continue,
  niente biografie inventate, niente pretese di coscienza o di emozioni.

## 4. Avatar
Un'immagine che identifica l'agente (nel terminale, nelle bozze, nei messaggi ai colleghi). Due strade:
- **SVG disegnato dall'agente**: forme semplici e colori coerenti col carattere, 256x256, senza testo o al più
  l'iniziale; salvato come `~/.claude/agente/avatar.svg`. Mostrane una prima versione e correggila con lui.
- **Immagine generata altrove**: scrivi un prompt per un generatore di immagini (stile, colori, simbolo, niente volti
  realistici di persone vere, niente marchi); lui la genera e la salva come `avatar.png`.
Annota in `identita.md` §8 la descrizione e il perché.

## 5. Stile di scrittura (facoltativo)
Chiedi due o tre messaggi veri suoi (una chat, una mail), già ripuliti. Ricava le regole nel modello
`stile-scrittura.md`. Spiega come cresce: quando corregge una tua bozza prima di mandarla, ti dà la sua versione e tu
annoti la differenza.

## 6. Metodo
Copia `agente-modello/metodo.md` in `~/.claude/agente/metodo.md`. Chiedi se vuole cambiare subito qualcosa (i valori
del punteggio sono di partenza). Non inventare regole nuove: quelle mai provate si marcano come tali.

## 7. Collegamento
1. Scrivi `~/.claude/agente/README.md`:
   ```
   # Agente di <operatore> (classe operator: viaggia con l'operatore)
   @~/.claude/agente/identita.md
   @~/.claude/agente/profilo-operatore.md
   @~/.claude/agente/stile-scrittura.md
   @~/.claude/agente/metodo.md
   @~/.claude/agente/postazione.md
   ```
   (solo i file che esistono).
2. Proponi di aggiungere a `~/.claude/CLAUDE.md` la riga `@~/.claude/agente/README.md` (mostra il file prima e dopo).
   Se qualche script sovrascrive `~/.claude/CLAUDE.md`, l'import va in un livello che nessuno tocca.
3. Consiglia di versionare `~/.claude/agente/` in un **repository privato** suo (mai pubblico: il profilo PRIVATE e le
   fonti sono personali). Il push lo fa lui.

## 8. Verifica
Chiedi all'operatore di aprire una sessione nuova e di chiedere all'agente: come ti chiami, cita una riga del mio
profilo SHARED, qual è il punteggio di un comando consolidato su una lista esplicita. Se una risposta manca, l'import
non si carica: controlla percorsi e permessi. Chiudi con l'elenco di ciò che è stato fatto e di ciò che resta.
