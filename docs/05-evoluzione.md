# 5. Come far evolvere il kit (e come si è evoluto finora)

Questo kit non è stato progettato a tavolino: è il distillato di circa quattro settimane di lavoro reale su due clienti
(cliente A: datacenter Linux/Windows dietro bastion con wrapper, gestione patch, Jira; cliente B: stack di switch in
routing diretto), 70 commit circa. Qui sotto trovi come è cresciuto, gli errori che hanno prodotto le regole e il
metodo che ne è uscito.

## 5.1 Cronologia in breve

| Fase | Cosa è successo | Cosa è nato |
|---|---|---|
| Giorno 1 | Un incidente vero, iniziato in una chat web: a ogni sessione il contesto andava ricostruito a mano. | Repo con `CLAUDE.md`, primo `rx` (ssh via bastion), prima skill di prodotto, voce di incidente aggiornata in append. Quattro commit di correzione sui fatti dei bastion nello stesso giorno: normale, i fatti si aggiustano man mano. |
| Giorni 1-3 | Diagnosi lunga, con ipotesi che cambiavano. Una revisione delle conclusioni ha trovato 9 punti da rettificare (due riavvii e non uno, un'estensione disco letta come pulizia, un'attribuzione di causa ritirata). Una prova è andata persa perché un collega ha riavviato il servizio prima della raccolta. | Sezione "Rettifiche" nelle voci di storia; distinzione verificato/ipotesi; script di raccolta prove in sola lettura da lanciare *prima* di un restart. |
| Giorno 5 | Arriva il secondo cliente, con accesso del tutto diverso. | Struttura multi-cliente "un fatto, un posto" (ACCESS / README / inventory / history / tools), skill vendor separate da quelle del cliente, `CONTRIBUTING.md` per lavorare in team, `rx -net` per gli switch, `rxm` con vault GPG, deny in `settings.json`, percorsi di rete per sede. |
| Settimana 2 | Serve leggere (poi scrivere) su Jira senza dare il token a Claude. | Prima la **specifica** di `rapi` (modello di minaccia, fasi, test di accettazione), poi il codice, poi una trentina di test su un server HTTPS finto. Fase 1 sola lettura; fase 2 scritture approvate sulla console. |
| Settimane 2-4 | La policy Jira cresce un pezzo alla volta: commenti su un progetto → transizioni con id ammessi → un solo attributo di due tipi di oggetto in CMDB. Ogni regola è nata da un lavoro reale e porta un commento col perché. | Il modello "policy che cresce per evidenza", con i limiti dichiarati nel commento (es. `body_match` non entra negli array: lo verifica l'operatore sulla console). |
| Settimana 4 | FortiGate raggiungibile solo dal bastion, certificato scaduto da anni. | `fgt`/`fmg` in sola lettura con impronta fissata e credenziale digitata dall'operatore; skill di diagnosi del routing. Nel kit: `rapi` con `pin=` per farlo dalla WSL. |
| Settimana 4 | Un caso in cui lo stato di partenza (lavori fatti da altri prima di noi) cambiava la diagnosi. | Ciclo obbligatorio baseline → assessment → modifiche → verifica → resoconto, con le stesse sezioni nella storia e nel ticket. |
| Settimana 4 | Accesso più comodo e sicuro ai target. | `rxm` a fasi, ognuna collaudata su un bastion prima della successiva: chiavi ed25519 al posto delle password, inoltro dell'agent del bastion, host key lette per un percorso fidato, `rx` via proxy, `rx get/put` con sha256. Durante il lavoro la memoria di Claude teneva il segnalibro (fase, commit, cosa manca), cancellata a fine lavoro. |

## 5.2 Errori e attriti → regola che ne è nata

| Cosa è successo | Regola / strumento |
|---|---|
| Tentativi ripetuti verso un bastion che conta i fallimenti per il lockout | `rx` in BatchMode, nessun retry; al primo errore di autenticazione ci si ferma e si indica lo sblocco mancante. |
| Il wrapper di sistema sul bastion aveva un bug (passava un solo argomento senza virgolette) | Wrapper nostro nella home (`hop`), quello di sistema non si tocca (è condiviso con altri team). |
| `su -` non usabile da script (il profilo lanciava una shell di audit che senza tty perdeva il comando) | `rx -u <utente>` via sudo; la scelta è stata concordata e scritta in `ACCESS.md` con data. |
| Host key nuove sul bastion; il known_hosts del bastion aveva solo ECDSA mentre il client preferiva ED25519 | Mai accept-new né `StrictHostKeyChecking=no` come scorciatoia; le impronte si leggono sul target per un percorso fidato (`rxm hostkeys`). |
| Una chiave privata copiata per sbaglio in `/tmp` con permessi larghi per circa dieci minuti | Cartella di appoggio con permessi 600, cancellazione con `shred`; l'errore è scritto nella voce di storia, senza nasconderlo. |
| Una credenziale comparsa in chiaro in un file di configurazione letto durante una diagnosi | Pendenza di rotazione nel README del cliente; regola "non leggere né stampare segreti", anche quando sono lì. |
| Un token passato in una riga di comando è finito nel log di `rx` | `rx` maschera Bearer e JWT nel log; i token si gestiscono in modo che non passino da argv. |
| La regola "prima un host campione" applicata anche a uno script già collaudato centinaia di volte | Eccezione decisa dall'operatore, scritta col motivo e limitata a quello script. Le regole si possono allentare solo così. |
| "Mai root sul bastion" bloccava il patching del bastion stesso | Eccezione esplicita e ristretta (sudo solo per il patching del bastion, da shell, con conferma). |
| Timeout verso un bastion: era la VPN sbagliata, non un guasto | Percorsi di rete per sede in `ACCESS.md`; al timeout si chiede da dove si lavora, non si riprova. |
| Un aggiornamento lanciato da altri prima di noi, visibile solo nella cronologia dei pacchetti | Baseline obbligatoria, e quello che emerge va anche nel ticket. |
| Contesto perso tra una sessione e l'altra | Stato nel repo (`history/`, pendenze), memoria di Claude solo come segnalibro temporaneo. |
| Conclusioni scritte come fatti e poi smentite | Ipotesi marcate come tali; le rettifiche verificate sul sistema in una sezione dedicata; in `inventory/` solo fatti datati. |
| Il ramo principale restava indietro rispetto ai rami di lavoro | Rami `<utente>/<tema>`, integrazione frequente; un argomento per commit. |

## 5.3 Il metodo

1. **Parti da un lavoro vero.** Non scrivere skill o strumenti "per quando servirà". Lavora, scrivi la voce di storia,
   e alla seconda volta estrai la procedura in una skill.
2. **Ogni attrito diventa una riga, nel posto giusto.**

   | È... | Va in |
   |---|---|
   | un fatto su un host/apparato (datato) | `clients/<c>/inventory/` |
   | come si entra, uno sblocco, un errore tipico di accesso | `clients/<c>/ACCESS.md` |
   | come si fa una cosa | skill (cliente, vendor o generica) |
   | una regola che vale sempre, per tutti | `CLAUDE.md` (tienilo corto) |
   | una preferenza tua | `~/.claude/CLAUDE.md` |
   | stato di un lavoro interrotto | memoria di Claude, da cancellare a fine lavoro |
   | cosa è successo | `history/`; cosa resta: pendenze nel README |

3. **Strumenti che toccano segreti: prima la specifica.** Modello di minaccia, cosa protegge e cosa no, fasi con
   criterio di uscita, test di accettazione (vedi `tools/rapi-spec.md`). Poi chiedi a Claude di implementare una fase
   alla volta, con i test; tu confermi ogni fase prima della successiva.
4. **Collauda su un oggetto prima di estendere** (un bastion, un host, un ticket di prova). Scrivi nel `README` o
   nella scheda dove è collaudato e dove no.
5. **Le regole di sicurezza si aggiungono, non si tolgono.** Un'eccezione è esplicita, motivata, datata, ristretta.
6. **Fai rivedere le conclusioni.** Chiedi a Claude (in una sessione nuova, o a un collega) di rileggere la voce di
   storia come un revisore: cosa non è verificato? Le correzioni si verificano sul sistema e si scrivono come rettifiche.
7. **Permessi: parti stretto.** `ask` su `rx`, `rapi read/send`; allarga solo con evidenza (ad es. comandi locali di
   sola lettura che approvi sempre). Le deny non si tolgono per comodità.
8. **Chiudi sempre il lavoro.** Voce di storia, schede, pendenze, commit piccolo. Una sessione non chiusa è contesto
   perso.
9. **Rileggi `CLAUDE.md` ogni tanto.** Se cresce, sposta i dettagli nelle skill o negli `ACCESS.md`: viene caricato
   sempre, ogni riga costa a ogni sessione.

## 5.4 Frasi che funzionano con Claude
- "Baseline in sola lettura su `<host>`: stato, cosa è cambiato di recente, chi ci ha lavorato. Niente modifiche."
- "Proponi la modifica: stato attuale, comando esatto, verifica, rollback. Aspetta il mio ok."
- "Prima su `<host campione>`, poi mi fai vedere l'esito prima degli altri."
- "Chiudi il lavoro: voce di storia con le cinque sezioni, scheda inventory, pendenze, bozza del commento per il ticket."
- "Rileggi la voce come un revisore: cosa è ipotesi e cosa è verificato? Dove potrei sbagliarmi?"
- "Da questa voce e da quella del <data> estrai una skill `<c>-<tema>`: solo procedura, niente fatti sugli host."
- "Scrivi la specifica (modello di minaccia, fasi, test) prima del codice; non implementare finché non confermo."
- "Ricorda in memoria dove siamo arrivati (fase, commit, cosa manca); a fine lavoro cancellala."
- Quando sbaglia: "Questo era sbagliato perché X. Dove va scritta la regola che lo evita?" Così l'errore diventa una riga
  nel posto giusto invece di una correzione che si perde con la sessione.

## 5.5 Aperto (possibili prossimi passi)
- `rapi` fase 4: autenticazione `session-login` (FortiManager JSON-RPC, vCenter).
- `rapi` fase 5: API raggiungibili solo dal bastion, tramite inoltro su socket Unix della master (`rapi-spec.md` §9).
- Canale Windows/PowerShell (`tools/windows-remoting.md`, ancora proposta).
- Test automatici per `rx`/`rxm` (oggi collaudati a mano su bastion reali).
