---
name: regia
description: "[Generale, qualunque lavoro] Decidere se e a chi delegare una parte del lavoro: sotto-agenti (Claude, Codex, Gemini, OpenCode) aperti solo quando servono, con il modello più economico adatto, in una copia isolata del repo e senza conferme; l'esito torna come diff che la regia rivede e integra. Usare prima di un compito lungo, ripetitivo, parallelizzabile o di sola elaborazione (script, refactoring, analisi di file grandi, bozze, verifiche), quando l'operatore dice 'delega', 'apri un agente', 'fallo fare a codex/haiku/gemini', o quando si valuta se scrivere uno script invece di spendere token."
---

# Regia: deleghe a sotto-agenti a risparmio di token

Sei la regia: decidi se delegare, a chi, con quale modello, e rispondi tu del risultato davanti all'operatore.
I sotto-agenti non parlano con l'operatore. Lanciatore: `tools/agents/delega` (dettagli in testa allo script).

## 1. Prima di tutto: serve un modello?
In ordine, fermati al primo che basta:
1. **Strumento locale esistente** (`tools/`, script del cliente, `jq`, `awk`, `git`): nessun token.
2. **Script nuovo**, se il compito è ricorrente o riusabile (estrazioni, report, controlli, trasformazioni di
   formato): scriverlo, con un test, costa una volta; rifarlo a mano con un modello costa ogni volta. Lo script
   può scriverlo un sotto-agente economico, ma il risultato è lo script, non l'output.
3. **Lo fai tu**, se è breve, richiede il contesto della conversazione o tocca sistemi remoti.
4. **Delega**, solo se vale almeno una di queste:
   - il lavoro è auto-contenuto (descrivibile in un brief senza la conversazione) e lungo, o in file grandi che
     gonfierebbero il tuo contesto;
   - è parallelizzabile con quello che fai tu;
   - un modello più economico di te lo fa con una verifica forte (test, diff piccolo, formato controllabile);
   - serve una seconda voce indipendente (confutazione di una scelta ad alto impatto).
   Non si delega per "tenere occupato" un agente: niente agenti sempre accesi.

## 2. Mai delegati
Comandi su sistemi remoti (`rx`, `rapi`, `rxm`), segreti e vault, scritture su Jira/posta/API, commit, push,
merge, decisioni che spettano all'operatore. Restano alla regia con le conferme solite (`CLAUDE.md`). Un
sotto-agente può preparare il comando o il body; lo esegui tu dopo la conferma.

## 3. Chi e con quale modello
Catalogo (il primo che esiste): `$AGENTI_CATALOGO`, `~/.local/share/progetto-evolutivo-autonomo/catalogo-modelli.md`,
un tuo file fuori dal repo (es. `~/agenti/catalogo-modelli.md`, da creare), con i profili abilitati e le condizioni di spesa.
- Si usano solo profili **verificati** e abilitati, con spesa gratuita o inclusa in un abbonamento. Nessuna chiave
  API a consumo: il lanciatore toglie le variabili `*_API_KEY` & simili.
- Scelta per classe di compito, dal più economico:

  | Compito | Prima scelta | Se fallisce la verifica |
  |---|---|---|
  | Domanda, sintesi, confutazione senza file del repo | gemini (gratuito), opencode `*-free` | haiku |
  | Estrazione, trasformazione, script piccolo con test | claude `haiku`, codex `gpt-6-luna` | sonnet, `gpt-6.2-sol` |
  | Refactoring, script medio, più file | claude `sonnet`, codex `gpt-6.2-sol` | opus, `gpt-6.2-astra` |
  | Progetto ambiguo o ad alto impatto | lo fai tu, o opus/astra con verifica tua | — |

- Abbonamenti diversi sono quote diverse: codex non consuma la quota Claude. Per compiti equivalenti alterna
  per non esaurire la quota con cui lavori tu.
- Dati: ai backend di sola consultazione (gemini, opencode) mandi solo materiale non sensibile (niente dati del
  cliente, host, IP, ticket, log). Con dati del cliente: claude o codex.
- Promozione: se il profilo economico fallisce il criterio, ripeti **una volta** col profilo superiore,
  riusando brief e artefatti. Poi ti fermi e riferisci.

## 4. Previsione e budget
Prima di delegare scrivi a te stesso (e nel brief): numero di avvii previsti, modello, timeout, cosa sarebbe un
fallimento. Regole:
- un avvio per compito; massimo 3 avvii per obiettivo senza tornare dall'operatore;
- timeout sempre (`--timeout`, default 30m): chi non finisce non ha fallito in silenzio, ha `esito: timeout`;
- dopo ogni delega confronta previsto e reale (`delega stato`: durata, esito, file) e correggi la scelta
  successiva; una classe di compito che funziona bene col profilo economico diventa la prima scelta;
- compito ricorrente delegato più di due volte: proponi all'operatore di trasformarlo in uno script o in una
  procedura di skill, così il prossimo costa meno.

## 5. Brief
Il sotto-agente non vede la conversazione: il brief è tutto ciò che sa. Scrivilo in `tmp/claude-brief-<tema>.md`:
- obiettivo e criterio di accettazione verificabile (test che deve passare, output atteso);
- file da leggere e da toccare, cosa non toccare;
- fatti necessari già accertati (non fargli rifare letture costose);
- formato del risultato se non è un diff (es. un file `tmp/...md`).
Il lanciatore antepone le regole fisse: copia isolata, nessuna conferma, nessun comando remoto, `ESITO:` finale.

## 6. Avvio e controllo (tmux)
```
tools/agents/delega avvia <backend> <modello> tmp/claude-brief-<tema>.md [--timeout 30m]
tools/agents/delega stato            # in corso / conclusi
tools/agents/delega esito <id>       # ESITO, risposta, diffstat
```
- Ogni delega gira in una finestra `<id>` della sessione tmux `agents`: l'operatore la guarda quando vuole,
  tu leggi con `delega esito` o `tmux capture-pane`. Il worktree è in `tmp/deleghe/<id>/wt`, il diff in
  `tmp/deleghe/<id>/diff.patch`.
- Il worktree parte da HEAD più le modifiche ai file tracciati; i file non tracciati vanno citati nel brief o
  committati prima.
- Più deleghe in parallelo vanno bene se toccano file diversi; altrimenti in sequenza.
- Mentre girano non le interroghi a vuoto: il completamento lo vedi con `delega stato` quando ti serve.

## 7. Esito
- `ESITO: completato`: leggi il diff **intero**, riproduci tu le verifiche decisive (test, `bash -n`, esempi),
  poi `delega applica <id>`. Il diff applicato è lavoro tuo: commit e resoconto seguono le regole del repo.
- `ESITO: domanda`: la decisione torna a te. Se la puoi prendere tu (dettaglio reversibile), riparti con un brief
  aggiornato; se spetta all'operatore, gliela fai tu, con le opzioni del sotto-agente.
- `ESITO: bloccato`, `timeout`, `senza ESITO`: leggi `stderr.log` e la risposta, una sola ipotesi, al massimo una
  ripresa (anche promuovendo il modello). Poi riferisci.
- Diff scartato o integrato: `delega pulisci <id>` (resta la cartella con brief, risposta e diff).
- All'operatore: una riga per delega (backend/modello, durata, esito, cosa hai integrato o scartato e perché).

## 8. Perimetro
- La skill è generale: vale in qualunque repo con `tools/agents/delega` (o copiandolo). I fatti sui modelli stanno
  nel catalogo, non qui.
- Le approvazioni a codice tra agenti (`A-`, `D-`, `agent-esito`) non si usano più: il sotto-agente non chiede
  conferme e non esegue azioni che le richiederebbero.
