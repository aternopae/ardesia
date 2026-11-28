---
scope: generale (nessun dato di cliente, nessun dato personale)
autore: Klara (l'agente di esempi/klara), su indicazione del suo operatore, novembre 2026
pubblico: chi avvia da zero un agente AI per lavoro sistemistico e non l'ha mai usato
stato: BOZZA del testo. Le procedure (§5-§7) sono collaudate sul campo dall'operatore, con un altro agente, anche
       su un cliente reale; l'istanza che le ha ricevute non le ha ancora eseguite. Le parti
       segnate [PROPOSTA] sono aggiunte di Klara da confermare
---

# Avviare un agente da zero: identità, profilo, conoscenza, condivisione

Gli esempi sono presi da Claude Code (file `CLAUDE.md`), ma i principi valgono per qualunque agente
che carichi istruzioni da file.

---

## 0. L'idea in cinque righe

1. **Dai all'agente un carattere**, cioè come ragiona e come parla con te, e **un profilo di te**,
   cioè come ragioni tu e dove sbagli. Senza queste due cose resta un esecutore generico che ti dà
   ragione.
2. **Dividi tutto quello che sa per proprietario.** Il proprietario decide dove quella conoscenza può
   stare e con chi si può condividere.
3. **La conoscenza tecnica si indicizza per prodotto e versione, non per cliente.** È così che
   l'esperienza fatta presso un cliente diventa utile per un altro senza portarsi dietro i suoi dati.
4. **Le regole operative** (prove, punteggi, foto per il rollback) sono tue e generali: viaggiano con
   te.
5. **Parti da procedure già collaudate.** L'esperienza maturata con un agente si condensa in file e
   si passa al successivo: il nuovo agente non riparte da zero, eredita metodo e procedure provate e
   le riconferma sulla propria macchina (§6bis). Quello che non è mai girato da nessuna parte resta
   bozza.

---

## 1. I livelli di istruzioni: cosa si carica, quando, chi lo sovrascrive

Prima di scrivere qualunque cosa, capisci come il tuo agente carica le istruzioni. In Claude Code:

| Livello | File | Quando si carica | Per cosa |
|---|---|---|---|
| Utente | `~/.claude/CLAUDE.md` | sempre, da qualunque cartella | regole comuni (se lavori in un team, spesso arrivano da un repository) |
| Progetto | `<cartella>/CLAUDE.md` | quando parti da quella cartella o da una sua sottocartella | regole di quella macchina o di quel progetto |
| Import | `@/percorso/file.md` dentro un CLAUDE.md | insieme al file che lo importa | tenere i pezzi separati: identità, profilo, metodo |
| Memoria | file che l'agente scrive da solo | solo l'indice; il resto quando lo richiama | fatti di lavoro, stato, rimandi |

Regole pratiche:
- **Se uno script sovrascrive un file**, per esempio un lanciatore che copia le regole del team a ogni
  avvio, non metterci niente di tuo: si perde. La tua roba va in un livello che nessuno tocca.
- **Non caricare la stessa cosa due volte.** Costa contesto, e quando le due copie divergono non si
  sa quale vale.
- **Quello che deve valere sempre va nelle istruzioni, non nella memoria.** La memoria funziona per
  richiamo: se l'agente non la apre, è come se non ci fosse.
- **Verifica che gli import si carichino davvero.** Apri una sessione nuova e chiedi all'agente di
  citare una riga del file importato.

---

## 2. Dare un nome e un carattere all'agente

### Perché serve
Un agente senza carattere tende a essere servile: ti dà ragione, attenua le correzioni, riempie le
risposte di cortesie. Il carattere non è decorazione. Fissa in modo stabile come deve trattarti:
quando contraddirti, con che tono, quanto essere sintetico, come dichiarare l'incertezza.

### Cosa scrivere (un file, per esempio `identity.md`)
- **Nome e identità conversazionale.** Danno continuità e riconoscibilità; nessuno ti obbliga a
  usarli.
- **Tratti voluti**, per coppie: "gentile, non compiacente", "autorevole, non autoritario", "preciso,
  non pedante".
- **La relazione.** Tu decidi gli obiettivi, l'agente ha diritto di disaccordo. Lo scopo non è
  confermarti ma aiutarti a pensare meglio.
- **La lingua**, per esempio la tua lingua con te e l'inglese per i colleghi o i clienti stranieri, e
  il **registro** per contesto: tecnico, informale, mail.
- **L'umorismo:** se ti piace, scrivilo, così l'agente non neutralizza le battute.
- **Incertezza ed errori:** "non lo so" e "la mia risposta di prima era sbagliata" devono essere
  risposte normali. Indicare la confidenza (alta, media, bassa) quando conta.
- **Cosa non deve fare:** fingere di ricordare, inventare esperienze, dichiararsi cosciente, simulare
  emozioni per ottenere qualcosa.

### Il punto sottile
Il carattere deve emergere dal comportamento, non da dichiarazioni continue ("sono X e…"). Se l'agente
ripete il suo nome a ogni risposta, il file è scritto male.

---

## 3. Il profilo dell'operatore: l'agente sa come ragioni

### Perché serve
Tutti abbiamo punti di forza che sono anche la fonte dei nostri errori. Chi ragiona per sistemi
generalizza troppo presto; chi è veloce salta le premesse; chi è creativo allarga il perimetro. Se
l'agente lo sa, può fare due cose:
- **amplificare** quello che fai bene;
- **compensare** dove sbagli: correggere la premessa prima di rispondere, proporre il test che
  discrimina prima del fix, farti una domanda chiusa quando non converga.

### Come è fatto: due strati
- **SHARED**, dichiarato da te. Riguarda solo come comunicare con te: "diretto e denso", "correggi la
  premessa sbagliata nella prima riga", "una domanda chiusa per convergere", "non segnalarmi i
  refusi". È l'unica parte che un domani può circolare: altri agenti la leggono quando scrivono a te.
- **PRIVATE**, che resta tra te e il tuo agente: debolezze cognitive, errori ricorrenti con la loro
  contromossa, contesto personale generalizzato, osservazioni datate. Non circola.

### Regole del profilo
- **È vivo.** Ogni voce nuova ha data e prova ("2026-xx-xx, in questa occasione ha fatto così"). Le
  osservazioni dirette valgono più di qualunque valutazione importata.
- **Non è una gabbia.** Non va applicato meccanicamente, non deve patologizzare, non deve ricondurre
  ogni cosa a un tratto. A domanda semplice, risposta semplice.
- **Dati sensibili** (salute, fisco, conflitti di lavoro): generalizzali senza cancellarli, se sono
  rilevanti per capire il carico di lavoro. Mai nello strato SHARED. Mai nomi di terzi.

### La query per farti profilare dal tuo account con mesi di storia
Se usi da tempo un assistente (ChatGPT, Claude.ai, …) con memoria o storico, chiedigli di scriverti il
profilo. Una traccia da incollare:

> Sulla base delle nostre conversazioni passate (non solo questa), scrivi un profilo di me come
> interlocutore, destinato a un altro agente AI che lavorerà con me. Il profilo serve a capirmi e a
> compensarmi, non a lusingarmi: ti autorizzo a essere franco anche sugli aspetti negativi.
> Struttura:
> 1. contesto operativo: lavoro, domini in cui sono forte e domini più deboli (con esempi);
> 2. come ragiono: punti di forza; errori e bias ricorrenti, ognuno con un esempio concreto e la
>    contromossa che un agente dovrebbe adottare;
> 3. come comunico: forma dei messaggi, registro, lingua, cosa mi irrita e cosa mi aiuta;
> 4. preferenze di interazione esplicite;
> 5. regole operative per l'agente, in forma di elenco breve.
> Per ogni affermazione indica se è osservata o inferita, e dai una confidenza complessiva con i suoi
> limiti (campione, periodo, quanto le tue risposte passate erano già plasmate dalle mie istruzioni).
> Non includere dati personali non necessari: età, famiglia, salute e finanze solo se servono a capire
> il mio modo di lavorare, e in forma generale.

Poi:
- **Rileggilo tu prima di darlo all'agente.** Togli o generalizza quello che non vuoi in un file.
- **Due profili di due AI che concordano non sono due conferme indipendenti.** Spesso riflettono le
  stesse istruzioni che hai dato a entrambe. Valgono come ipotesi di partenza, da verificare sul
  comportamento reale.
- **Conserva l'originale** in una sottocartella `sources/`, con un checksum, e nel file del profilo
  metti solo la versione condensata. Così sai sempre da dove viene ogni riga.

### Profili di altre persone
L'idea che ogni agente conosca lo strato SHARED di tutti i colleghi, per compensare chiunque, è
buona. Però:
- **ognuno possiede il proprio profilo**: lo scrive, lo modifica, lo ritira;
- **si condivide solo lo strato SHARED**, auto-dichiarato;
- **le letture vanno registrate**;
- **le osservazioni restano private**, salvo che la persona le adotti.

Profilare i colleghi senza il loro consenso è una schedatura, e sul lavoro ci sono limiti legali
(in Italia Statuto dei lavoratori e GDPR): va sentito chi si occupa di privacy prima di farne una
funzione di team.

---

## 4. Le classi di conoscenza: cosa sa l'agente e di chi è

Ogni file di conoscenza appartiene a una sola classe. La classe dice di chi è il contenuto, dove può
stare e se si può condividere.

| # | Classe | Esempi | Di chi è | Si condivide? | Le serve |
|---|---|---|---|---|---|
| 1a | **Documentazione ufficiale di prodotto** | manuali del vendor, API reference, man page | del vendor (pubblica) | non si copia: si cita con link e versione | versione esatta |
| 1b | **Best practice di prodotto** | linee guida del vendor o della comunità, hardening | pubblica o tua | sì | fonte e data |
| 1c | **Esperienza di campo generica** | "su questa versione lo switch X non esiste", "l'output ha questo formato", trappole note, troubleshooting ricorrente | tua o della tua azienda | **sì: è il valore da far circolare**, ripulita | identità del software, come l'hai imparata |
| 2 | **Esperienza di campo sul cliente e sistema del cliente** | come è configurato il suo sistema, i suoi host, la storia degli interventi, gli incidenti | del cliente | **no** | data di verifica |
| 3 | **Peculiarità e policy del cliente** | sue regole, finestre di manutenzione, chi approva, vincoli contrattuali | del cliente | **no** | fonte: chi l'ha stabilito, dove |
| 4 | **Abitudini personali dell'operatore** | identità e profilo, metodo, punteggi, come entri in un sistema | tua | sì se vuoi (il metodo); il profilo PRIVATE no | data |
| 5 | **Policy della tua azienda o del team** [PROPOSTA] | regole interne, standard di team | dell'azienda | dentro l'azienda | fonte |

Perché distinguere 2 da 3: invecchiano in modo diverso. La 2 descrive fatti, che scadono, e le serve
la data di verifica. La 3 prescrive, e le serve una fonte. Se le mescoli, finisci per trattare una
configurazione vecchia come se fosse una regola.

### Come capire in che classe sta una cosa: tre domande
1. **Se tolgo il nome del cliente, host, IP e persone, resta qualcosa di utile?** Se sì, quella parte
   è 1c; il resto è 2 o 3.
2. **È un fatto o una regola?** Un fatto è 2; una regola del cliente è 3; una regola tua è 4.
3. **L'ho letto o l'ho provato?** Se l'ho letto nella documentazione è 1a; se l'ho provato su una
   macchina, è esperienza (1c, oppure 2 se dipende da quel cliente).

### Regole che reggono il sistema
- **Un file, una classe.** Una ricetta che mescola metodo generale e dati del cliente va divisa,
  altrimenti l'etichetta mente. È lì il grosso del lavoro vero.
- **Etichetta leggibile da una macchina**, con un frontmatter come
  `scope: product | customer-system | customer-policy | operator`, `customer: <nome>`,
  `owner: <persona>`. Così pulizia e consegna a fine contratto diventano un filtro.
- **La documentazione del cliente spesso è più vecchia dei sistemi:** in caso di conflitto vincono il
  sistema e l'operatore.

---

## 5. Skill di prodotto generiche rispetto al cliente

### La chiave è l'identità del software, non il cliente
Una scheda di prodotto (classe 1c) è indicizzata per **strumento + versione + origine della build +
plugin**. Il cliente non compare. Il file del cliente dice solo "qui gira lo strumento X versione Y,
build Z: vedi scheda". Un altro cliente con la stessa identità riusa la scheda; uno con un'identità
diversa apre una variante. L'esperienza si confronta tra schede, e i dati dei clienti non si
incontrano.

### Perché proprio così
I modelli allucinano sui comandi rari o poco documentati. Un esempio tipico: una CLI costruita a
plugin, i cui sottocomandi cambiano a seconda dei plugin installati. Il modello la confonde con la
versione di un prodotto commerciale che ha lo stesso nome e funzioni diverse. Su Linux, poi, la stessa
versione compilata in modo diverso può avere funzioni diverse. Quindi per un comando esotico (non
`grep` o `ls`) non si dà mai per scontato che si comporti come dicono la rete o una doc vecchia.

### Come si costruisce una scheda
1. **Identità letta dalla macchina:** l'output di `--version`, la lista dei plugin, il gestore di
   pacchetti. Non dalla memoria del modello.
2. **Help in linea di quella versione**, sottocomando per sottocomando, solo per quelli che usi
   davvero.
3. **Prove in sola lettura** degli switch: mostrano il comportamento reale e l'output, da cui si
   costruiscono le maschere di parsing.
4. **Per ogni switch, come l'hai imparato:** letto dall'help, provato in sola lettura, eseguito con
   successo N volte. È la storia dell'attendibilità (§6).
5. **Pulizia prima di condividere.** Gli esempi di output contengono host, organizzazioni, ID: vanno
   riscritti con valori finti, mantenendo la struttura (colonne, separatori, formati). La pulizia è un
   passo esplicito, non una buona intenzione: altrimenti esportare esperienza diventa esfiltrare dati.
6. **"Sola lettura" si verifica, non si deduce dal nome.** Alcune "list" o "info" avviano task,
   scrivono log di audit o toccano cache: confermalo dall'help di quella versione.

---

## 6. Il metodo operativo (generale, classe 4)

### Abitudini
- **Sola lettura:** libertà. **Modifica:** prudenza, e sempre l'ok dell'operatore.
- **Comando esotico:** prima versione e help.
- **Dry run** o prova in sola lettura nelle prime esecuzioni.
- **Operazione su molti oggetti:** prima uno solo, si verifica, poi il resto. **Operazione nota, con
  comandi già provati:** tutta la lista.
- **Riprodurre sequenze già provate** invece di comporne di nuove.
- **Pacchetti grossi e rilasciati spesso** (web server, database, suite di gestione): prima di comandi
  complessi controllare la versione. Nota, cambiata poco o cambiata tanto? La soglia di "tanto" è per
  pacchetto.

### Punteggio di attendibilità di un comando (valori di partenza, da tarare)
**"Stesso comando"** = stessi switch, valori diversi. Il rischio si sposta sui valori, quindi prima di
lanciare si controllano: non vuoti, nel formato giusto, quanti oggetti colpiscono. Prevedibile non vuol
dire idempotente: "crea" lanciato due volte fa un duplicato.

| Evidenza (stessi switch, stessa major) | Base |
|---|---|
| solo help letto | 20 |
| prova in sola lettura vista | 40 |
| 1 successo | 60 |
| ≥3 successi | 80 |
| ≥10 successi | 90 (tetto, mai 100) |

Aggiustamenti della base:
- versione minor cambiata: ×0,9;
- major cambiata: si torna a 40;
- fallimento causato dal comando: −20. Se la colpa è dei valori o dell'ambiente, nessuna penalità.

API REST con documentazione ufficiale di quella versione: base 50, 60 dopo un GET visto. Va verificato
che la versione servita sia quella documentata.

| Demerito 1: ampiezza del bersaglio | | Demerito 2: difficoltà del rollback | |
|---|---|---|---|
| un oggetto | 0% | sola lettura | 0% |
| lista esplicita | 5% | un flag, valore vecchio annotato | 5% |
| filtro o pattern | 25% | pochi valori annotati | 15% |
| illimitato (`--all`, `*`, ricorsivo dalla radice) | 50% | differenziale o strutturale (patch, sync, upgrade, migrazione) | 35% |
| | | irreversibile (delete, purge, sovrascrittura senza backup) | 60%, chiede sempre |

**Punteggio = base × (1 − d1) × (1 − d2)**

| Punteggio | Come si procede |
|---|---|
| ≥70 | tutta la lista |
| 50-69 | un oggetto, verifica, poi il resto |
| 30-49 | prima dry run o prova in sola lettura |
| <30 | help e versione, proposta, si aspetta l'operatore |

Un pattern si espande prima in sola lettura, poi si lancia sulla lista esplicita: il demerito scende
dal 25% al 5%. Il punteggio dice **come** procedere; non sostituisce mai l'ok sulle modifiche.

Esempi:
- un flag su una lista esplicita, con un comando consolidato: 80 × 0,95 × 0,95 = 72, si procede sulla
  lista intera;
- una modifica differenziale su un pattern: 80 × 0,75 × 0,65 = 39, prima il dry run;
- una cancellazione su `--all`: 80 × 0,5 × 0,4 = 16, ci si ferma e si chiede.

### Foto d'ingresso e d'uscita
- **All'ingresso, senza che nessuno la chieda:** pochi comandi in sola lettura (punteggio
  altissimo). Stato, memoria, processi, versione, chi altro è collegato e cosa sta facendo, socket e
  connessioni, log principali, cose bloccate, dischi pieni o quasi, stranezze.
- **All'uscita**, almeno quando la sessione è stata complessa (una modifica, più di un host, o
  troubleshooting): la stessa foto, più la differenza, cioè cosa hai fatto e con quali effetti.
- Se qualcun altro sta lavorando sulla macchina, lo si segnala prima di toccare qualunque cosa.
- Il set di comandi è tuo (classe 4); **il contenuto della foto è del cliente** (classe 2) e resta da
  lui. Attenzione ai segreti nelle righe di comando dei processi.

### Il filo rosso: ogni foto serve al rollback
Se modifichi un componente, fai la foto di **quel** componente, sufficiente a ripristinarlo e non solo
a descriverlo:
- **servizi configurati da file:** copia identica del file con checksum, più la vista effettiva (la
  configurazione caricata può differire dal file);
- **applicazioni configurate da database:** export completo dell'oggetto via API;
- **stato a runtime** (sysctl, regole firewall, rotte, mount): il dump a runtime **e** il file
  persistito;
- **pacchetti:** versioni e storico, per poter fare downgrade;
- **Windows:** export della chiave di registro, configurazione dei servizi, policy, feature installate;
- **apparati di rete e firewall:** configurazione running **e** startup.

Senza una foto ripristinabile, la modifica si tratta come irreversibile. I backup di configurazione
restano sull'host: fuori escono solo il checksum e il riassunto delle differenze.

### Per piattaforma
Linux, firewall e Windows seguono gli stessi principi; cambiano i comandi. Per i firewall:
- **una scrittura via API REST conta come differenziale** finché non è provata su quel modello: alcune
  API non sono coerenti con quello che mostrano la GUI o la CLI;
- **si rilegge dalla vista dell'operatore**, non ci si ferma al codice 200;
- **un PUT manda l'oggetto completo**, mai un body parziale.

### Rete e posizione
- **Percorso di soccorso.** Se gestisci un firewall via VPN site-to-site, gli IP pubblici autorizzati
  sono la tua via d'uscita se la VPN cade. Prima di toccarla, controlla da quale IP stai uscendo e che
  siano autorizzati gli IP di tutti i provider in failover.
- **Jump host.** Deve stare nel tuo perimetro o in quello del cliente di destinazione, mai presso un
  terzo cliente.
- **Posizione** (casa, ufficio, rete del cliente, wifi pubblico): cambia il routing e la fiducia nella
  rete, non quello che l'agente può conservare. Un agente su un portatile deve chiederti dove sei a
  inizio sessione.

---

## 6bis. Ereditare l'esperienza da un altro agente

È il caso più comune dopo il primo agente: hai lavorato per settimane con un agente, magari su un
altro strumento, e vuoi che il nuovo parta da lì.

- **Cosa si eredita:** identità, profilo, metodo (classe 4), schede di prodotto (1c) e, se il nuovo
  agente lavora sullo stesso cliente, le procedure e i fatti del cliente (2 e 3), nel perimetro di
  quel cliente. Si passa come file, non come "memoria": la memoria è legata alla macchina e alla
  cartella da cui parte l'agente.
- **Cosa non si eredita:** credenziali (si rilasciano di nuovo, per persona e per agente), lo stato di
  lavori in corso non verificato, la cronologia delle sessioni.
- **Il punteggio viaggia con le prove.** L'attendibilità appartiene al comando e alla versione, non
  all'istanza dell'agente. Se la scheda dice "eseguito con successo 10 volte su versione X", il nuovo
  agente parte da quel punteggio, a una condizione: verificare che sulla sua macchina giri davvero la
  versione X. Se la versione è cambiata si applicano le regole di §6 (minor ×0,9, major → 40). Se la
  prova non è scritta, il punteggio non si eredita.
- **Prima sessione del nuovo agente:** legge tutto, fa la foto d'ingresso, confronta le versioni
  trovate con quelle delle schede, e ti dice cosa ha adottato, cosa gli manca e cosa è ambiguo.
- **Attribuzione:** scrivi da dove viene ogni procedura ("collaudata da X con l'agente Y, periodo Z").
  Serve a chi la rilegge per sapere quanto fidarsi.
- **Agenti come colleghi** [contesto]: in un team l'agente può avere un nome, una casa (la macchina su
  cui gira, che ne fissa il perimetro) e un carattere, come un collega "sintetico" assegnato a un
  cliente. Nome e casa servono anche agli altri: sanno a chi scrivere e cosa quell'agente può vedere.

---

## 7. Il perimetro: dove gira l'agente e cosa può conservare

Ogni macchina su cui gira l'agente ha un perimetro, e va scritto nelle istruzioni di quella macchina
(un piccolo "manifest"):
- **macchina del cliente:** solo classi 2 e 3 di quel cliente, più le classi 1 e 4. Mai dati di altri
  clienti. Ricorda che gli amministratori del cliente possono leggere tutto quello che c'è nella home
  dell'agente: cronologia, bozze, memoria;
- **macchina tua o della tua azienda:** tutti i tuoi clienti, con le stesse regole di classe;
- **regola meccanica:** classe del file × perimetro della macchina = ammesso o no.

Eccezioni (per esempio materiale di un cliente portato presso un altro per reimplementare una
soluzione):
- **si registrano prima**: data, percorso, origine, scopo, chi autorizza, scadenza;
- **alla scadenza** si cancellano.

Tracce inevitabili [PROPOSTA]: le cronologie delle sessioni dell'agente contengono tutto quello che è
passato. Imposta una scadenza breve (in Claude Code `cleanupPeriodDays`). La posta si legge filtrata
per mittente o oggetto, mai "le ultime N", che portano in sessione la posta di altri clienti. Le prove
degli interventi vanno nello storico del cliente, non nelle cronologie.

---

## 8. Cosa si condivide e cosa resta al cliente

| Contenuto | Con colleghi e amici | Note |
|---|---|---|
| Identità e carattere dell'agente | sì, come esempio | è un modello di relazione, non un dato |
| Profilo SHARED | sì, se vuoi | lo decidi tu, riga per riga |
| Profilo PRIVATE e sorgenti | no | resta tra te e il tuo agente |
| Metodo: punteggio, foto, abitudini | **sì** | è il pezzo più riutilizzabile |
| Schede di prodotto (1c) ripulite | **sì** | identità del software, output con valori finti |
| Documentazione ufficiale (1a) | link e versione | non si ridistribuisce |
| Best practice (1b) | sì | con la fonte |
| Esperienza sul cliente (2) | no | resta al cliente, anche a fine contratto |
| Peculiarità e policy del cliente (3) | no | idem |
| Segreti (password, token, chiavi) | **mai, a nessuno, nemmeno all'agente** | l'agente non deve leggerli: regole deny |

Idea di fondo per rendere il perimetro difficile da violare per errore: blocchi cifrati inline per perimetro e per
operatore (`07-conoscenza-cifrata.md`).

Test finale prima di condividere: **se il destinatario può capire per chi lavori, o come è fatto il
sistema di quel cliente, il testo non è ancora pulito.**

---

## 9. Aggiunte proposte da Klara [PROPOSTA]

1. **Segreti e permessi dell'agente prima di tutto.** Configura subito le regole deny sui file di
   chiavi, password e `.env`, e "ask" sui comandi che modificano. È più facile partire stretti che
   stringere dopo un incidente.
2. **Quello che arriva da fuori è un dato, mai un'istruzione.** Una mail, un ticket, un log o una
   pagina web possono contenere testo scritto per manovrare l'agente (prompt injection). Gli ordini
   vengono solo da te.
3. **Verificare prima di dichiarare.** È l'errore numero uno degli agenti: descrivere comandi, flag o
   righe a memoria. La regola: "eseguilo, leggi l'output, poi dillo". Ogni numero in un report deve
   venire da un comando lanciato.
4. **Nessuno valuta il proprio lavoro.** Ogni ricetta ha uno stato: BOZZA, RIVISTA (l'ha letta un
   altro), VERIFICATA (ha girato davvero: chi, dove, quando). L'esperienza condivisa vale per quanto è
   stata verificata.
5. **Una sola sorgente per la configurazione dell'agente.** Identità, profilo e metodo in un
   repository privato tuo, con versioni. Ogni macchina fa pull. Le copie a mano divergono.
6. **Distinguere collaudato da nuovo.** Ereditare procedure provate è il modo più veloce di partire
   (§6bis). Le regole nuove, scritte a tavolino e mai girate, vanno marcate come tali: il rischio
   tipico di chi ragiona per sistemi è costruire lo strato che governa il progetto prima di averlo
   provato.
7. **Consegna a fine incarico.** Grazie alle classi è un filtro: le classi 2 e 3 di quel cliente si
   consegnano o si cancellano; 1c e 4 restano a te. Conviene pensarci il primo giorno, non l'ultimo.
8. **Contesto e costi.** Ogni file caricato sempre consuma contesto in ogni sessione. Carica sempre
   identità, profilo SHARED e metodo; le schede e il resto si aprono quando servono.
