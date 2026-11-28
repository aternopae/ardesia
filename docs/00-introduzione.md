# 0. Introduzione: un repo di file markdown come "seconda memoria" dell'assistente

Da leggere prima di tutto il resto. Semplificato di proposito.

## L'idea in tre righe
Il modello (Claude, o un altro) sa molte cose **in generale**: Linux, ssh, la sintassi di FortiOS, come si legge un
log. Non sa nulla dei **tuoi** clienti: quali bastion, quali host, quali regole avete concordato, quali errori avete
già fatto. Questo repo è il posto dove scrivi quella conoscenza, in file markdown che l'assistente legge quando
serve, e che restano validi anche quando cambi modello o strumento.

## Tre livelli di conoscenza
| Livello | Da dove viene | Esempi | Quanto dura |
|---|---|---|---|
| **Generale** | addestramento del modello | comandi `dnf`, REST API di FortiOS, cos'è un ControlMaster | cambia con il modello; può essere vecchia o imprecisa |
| **Specifica** | questo repo (markdown + script) | "il bastion X raggiunge solo il dominio Y", "su questo cliente niente sudo", "il wrapper ha un bug con gli apici", procedure collaudate | finché la tieni aggiornata; indipendente dal modello |
| **Stato attuale** | il sistema, letto al momento | `df`, `dnf history`, risposta di `rapi read` | qualche minuto: si rilegge sempre (baseline) |

Il repo non insegna al modello a fare il sistemista: gli dice **dove** e **come** farlo da voi, con quali vincoli. La
parte generale la mette il modello; quella specifica e i vincoli li mettete voi; lo stato lo dà il sistema.
Per questo nei file si scrivono soprattutto le cose che **non** si trovano in un manuale: decisioni, eccezioni,
gotcha, fatti datati.

## Come Claude Code legge il repo
Quando lanci `claude` dentro la cartella del repo:

1. **`CLAUDE.md`** (radice del repo) viene letto **sempre**, all'inizio di ogni sessione. Le righe `@percorso/file.md`
   importano altri file (qui: gli `ACCESS.md` dei clienti e `CONTRIBUTING.md`). C'è anche un `~/.claude/CLAUDE.md`
   personale, letto in tutte le sessioni di tutti i progetti. Va tenuto corto: lo paghi a ogni sessione.
2. **Skill**: cartelle `.claude/skills/<nome>/` con dentro un `SKILL.md`. In cima al file c'è un'intestazione:
   ```markdown
   ---
   name: net-fortigate
   description: [Vendor] FortiGate in sola lettura via REST... Usare per "non passa il traffico tra X e Y", ...
   ---
   # testo della procedura
   ```
   All'avvio Claude vede solo `name` e `description` di tutte le skill (poche righe ciascuna). Quando la tua
   richiesta corrisponde a una descrizione, carica il testo completo della skill; i file in `references/` dentro
   la cartella li apre solo se la skill glieli indica. Così puoi avere molte skill senza appesantire ogni sessione.
   Conseguenza pratica: **la `description` decide se la skill viene usata**. Scrivila con le parole che userai.
3. **Il resto del repo** (`clients/`, `inventory/`, `history/`, `docs/`) **non** viene letto in automatico: Claude
   lo apre quando una regola o una skill lo indica ("i fatti sugli host stanno in `clients/<c>/inventory/`") o
   quando glielo chiedi. È voluto: carica solo quello che serve al lavoro in corso.
4. **`.claude/settings.json`**: non è conoscenza, sono permessi (cosa può fare senza chiedere, cosa chiede, cosa è
   vietato). Il file condiviso vale per tutti; `.claude/settings.local.json` è personale.
5. **Memoria** di Claude (`~/.claude/projects/.../memory/`): appunti che Claude scrive per sé tra una sessione e
   l'altra. Qui la usiamo solo come segnalibro temporaneo: ciò che resta vero va nel repo, dove lo leggono anche i
   colleghi e gli altri strumenti.

In breve: `CLAUDE.md` = regole sempre attive; skill = procedure caricate quando servono; resto del repo = archivio
consultato al bisogno; script in `tools/` e `bastion/` = le mani; settings = i limiti.

## Perché markdown (e non un database, un wiki o un prompt lungo)
- Lo leggono allo stesso modo una persona, Claude e un altro assistente: nessun formato proprietario.
- Sta in git: storia, revisioni, rami, chi ha cambiato cosa e quando. Una regola sbagliata si corregge con un commit.
- Si scrive mentre si lavora: Claude stesso aggiorna schede e voci di storia a fine intervento, tu rileggi.
- Sopravvive al modello: con un modello nuovo cambia la qualità del ragionamento, non quello che sai dei tuoi
  clienti. Anzi: un modello più capace sfrutta meglio la stessa base.

## Usare lo stesso repo con altri strumenti (Codex e simili)
Gli assistenti da terminale si somigliano: leggono un file di istruzioni nella radice del progetto e, sempre più
spesso, cartelle di skill in markdown con la stessa intestazione `name`/`description` (il formato delle skill è
stato pubblicato come standard aperto ed è adottato anche da altri strumenti). In pratica:

| Pezzo | Claude Code | Altri strumenti (es. OpenAI Codex CLI) | Come renderlo portabile |
|---|---|---|---|
| Istruzioni di progetto | `CLAUDE.md` | di solito `AGENTS.md` (convenzione condivisa da più strumenti) | un `AGENTS.md` che contiene le regole, oppure un link: `ln -s CLAUDE.md AGENTS.md`. Attenzione: la sintassi `@file` per gli import è di Claude Code; per gli altri scrivi "leggi `clients/<c>/ACCESS.md`" come istruzione normale. |
| Skill | `.claude/skills/<nome>/SKILL.md` | stessa struttura `SKILL.md` dove supportata, in una cartella diversa | un link simbolico dalla cartella che lo strumento si aspetta verso `.claude/skills/`. Controlla nella documentazione aggiornata dello strumento il percorso esatto. Dove le skill non sono supportate, cita le procedure dal file di istruzioni ("per il FortiGate segui `.claude/skills/net-fortigate/SKILL.md`"). |
| Permessi | `.claude/settings.json` | sistema proprio di ogni strumento (sandbox, approvazioni) | **non** si converte: va rifatto per ogni strumento con lo stesso spirito (niente ssh diretto, conferma su `rx`, niente lettura di vault e chiavi). |
| Strumenti (`rx`, `rxm`, `rapi`, script da bastion) | comandi della shell | comandi della shell | portabili così come sono: è il motivo per cui le protezioni importanti stanno nei processi e non nel prompt. |
| Conoscenza (`clients/`, `docs/`, `history/`) | file | file | portabile così com'è. |

La regola d'oro vale per qualunque assistente: **le protezioni vere non stanno nelle istruzioni in markdown**
(l'assistente può sbagliare o essere ingannato da un contenuto letto), ma negli strumenti: la VPN e le master le apri
tu, il token resta nel processo `rapi`, le scritture si approvano sul tuo terminale, i profili sui sistemi del
cliente sono minimi. Cambiando strumento queste restano intatte; il markdown dà solo il contesto e le buone abitudini.

Se adotti un secondo strumento: provalo su un cliente di prova, verifica che legga le regole (chiedigli di
riassumerle) e che rispetti le conferme, e scrivi in `docs/05-evoluzione.md` cosa hai dovuto adattare.

## Dove andare adesso
- Setup da zero: `../PRIMI-PASSI.md`.
- Perché è fatto così: `02-architettura.md`.
- Come si scrive una skill: `03-skill.md`.
- Come far crescere il tutto: `05-evoluzione.md`.
