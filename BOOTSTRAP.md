# Bootstrap: il tuo agente in un'ora

Questo kit contiene due cose diverse:
1. **un metodo di lavoro sistemistico con un agente** (regole in `CLAUDE.md`, strumenti `rx`/`rxm`/`rapi`, skill,
   un cliente d'esempio): serve se amministri server e apparati;
2. **un agente personale**: un nome, un carattere, un profilo di te, un metodo che viaggia con te. Serve a chiunque.

Questo file è il percorso per il punto 2. Per il punto 1: `PRIMI-PASSI.md`.

## Prima di iniziare
- Claude Code installato e autenticato (`docs/01-setup-wsl.md` per Windows con WSL).
- Leggi `docs/00-introduzione.md` (dieci minuti) e, se hai tempo, `docs/06-agente-da-zero.md`: spiega il perché di
  ogni passo qui sotto.

## Il percorso
Dalla cartella del kit: `claude`, poi scrivi **«avvia l'agente»** (skill `avvio-agente`). L'agente ti guida:

| Passo | Cosa fai tu | Cosa ne esce |
|---|---|---|
| 0. Dove siamo | dici su che macchina sei e chi altro la usa | `postazione.md` |
| 1. Intervista | rispondi a poche domande su lavoro, lingue, come vuoi le risposte | bozza del profilo |
| 2. Profilo dall'esterno | incolli in ChatGPT/Claude.ai/Gemini (quello che usi da mesi) una traccia che ti dà l'agente, e riporti la risposta | `profilo-operatore.md` (SHARED e PRIVATE) e l'originale in `sources/` |
| 3. Nome e carattere | scegli tra le proposte, o scrivi il tuo; senza preferenze parti da **Ardesia** (`esempi/ardesia/`), il carattere di default; `esempi/klara/` è un esempio più ricco | `identita.md` |
| 4. Avatar | approvi un SVG disegnato dall'agente, o generi un'immagine col prompt che ti prepara | `avatar.svg` o `avatar.png` |
| 5. Stile | (facoltativo) incolli due o tre tuoi messaggi ripuliti | `stile-scrittura.md` |
| 6. Metodo | leggi e, se vuoi, cambi i valori di partenza | `metodo.md` |
| 7. Collegamento | approvi la riga di import in `~/.claude/CLAUDE.md` | l'agente è attivo in ogni cartella |
| 8. Verifica | apri una sessione nuova e fai tre domande di controllo | |

Tutto finisce in `~/.claude/agente/`, fuori da questo repository. Mettila in un **repository privato tuo**: il profilo
e le fonti sono personali e non vanno mai in un repository pubblico.

## Provarlo in isolamento
Se sulla tua macchina un agente è già configurato, Claude Code lo carica (legge tutto da `~/.claude`). Per vedere il
bootstrap come lo vede una persona nuova: `tools/prova-bootstrap.sh`. Crea una HOME finta con una copia del kit e un
ambiente ripulito; dentro fai `/login`. Con `--credenziali` copia il solo file delle credenziali, ma se la prova
rinnova il token la tua sessione normale potrebbe dover rifare il login.

## Dopo
- Il profilo è vivo: quando l'agente nota qualcosa di nuovo su come lavori, lo propone con data e prova.
- Lo stile cresce dalle tue correzioni alle sue bozze.
- Il metodo si tara: il punteggio dei comandi sale con i successi e scende con i fallimenti.
- Le procedure tecniche che funzionano diventano skill (`docs/03-skill.md`, `docs/05-evoluzione.md`).
