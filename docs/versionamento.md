# Versionamento di Ardesia

**Revisione 0.1, 2026-11-28. Stato: candidata.** Adatta ad Ardesia il nucleo della guida di versionamento di
Contrappunto (`docs/versionamento.md` del kit, 0.1 del 2026-11-25) e ne riprende alcune parti della guida estesa
(contratto, adozione su un progetto esistente, discendenze, rilascio recuperabile). Diventa "adottata" dopo il primo
rilascio fatto seguendola.

## 1. Chi riceve che cosa

| Destinatario | Che cosa riceve | Come aggiorna | Da che cosa dipende |
|---|---|---|---|
| Chi installa il metodo sistemistico | `tools/` (link in `~/bin` con `install.sh`), `CLAUDE.md`, `.claude/settings.json`, skill, `clients/demo/` come esempio | `git pull` nel proprio clone | sintassi e codici di uscita di `rx`, `rxm`, `rapi`, `vci`, `delega`, `ora-check`; **formati dei file in `~/.rx/`** (`inventory.tsv`, `masters.tsv`, `keys.tsv`, `apis.tsv`, policy `*.policy.toml`); permessi negati e da confermare; nomi e inneschi delle skill |
| Chi crea il proprio agente | `BOOTSTRAP.md`, skill `avvio-agente`, `agente-modello/`, `esempi/` | rilancia la skill o confronta a mano | struttura dei file in `~/.claude/agente/` (nomi, sezioni, import da `~/.claude/CLAUDE.md`) |
| Chi legge e basta | `docs/` | rilegge | niente di eseguibile |

Il secondo destinatario è particolare: il bootstrap genera file che **diventano suoi** (`~/.claude/agente/`). Sono
discendenze, non installazioni: il kit non li sovrascrive mai. Vedi §5.

## 2. Unità e identità

| Unità | Identità |
|---|---|
| **Kit** | Un'unica sequenza pubblica `0.y.z`, tag git annotato `vX.Y.Z` su un commit verificato, voce in `CHANGELOG.md` |
| Strumenti (`tools/`) | Versione del kit. Una sequenza propria solo se un giorno qualcuno li installa separatamente |
| Skill | Versione del kit; nessuna sequenza propria (si installano insieme) |
| Modelli dell'agente (`agente-modello/`) | Revisione editoriale nel frontmatter (`versione:`) più la versione del kit da cui una persona li ha generati (§5) |
| Esempi di identità (`esempi/`) | Revisione editoriale propria nel frontmatter (es. Ardesia 1.0.0): sono testi, non contratti |
| Metodo (`agente-modello/metodo.md`) | Revisione editoriale con stato (candidata, adottata). Le regole nuove entrano come candidate, con la data e il caso che le ha prodotte; diventano adottate con evidenza propria, non perché il kit riceve un tag |
| Questo documento | Revisione editoriale con stato |

**Contro la proliferazione**: un commit, un ramo, una delega a un sotto-agente, un aggiornamento di una skill non
creano versioni. La versione pubblica cambia solo con una consegna.

## 3. Impatto e numero

Si valuta una volta, sul diff integrato rispetto all'ultima versione consegnata e sui test, non sui messaggi di
commit.

| Impatto rispetto all'ultima consegna | Fase `0.y.z` (oggi) | Dalla 1.0 |
|---|---|---|
| Nessun effetto per i destinatari (refusi, commenti) | nessun rilascio, si accumula | idem |
| Correzione compatibile, documentazione | `z` | PATCH |
| Strumento, skill, opzione o documento nuovo, compatibile | `y` | MINOR |
| Rottura: colonna di un `.tsv` cambiata, codice di uscita cambiato, opzione rimossa o con significato diverso, skill rinominata, permesso tolto, struttura di `~/.claude/agente/` cambiata | `y`, con la rottura e la migrazione scritte nel CHANGELOG | MAJOR |
| Effetto incerto | proposta condizionata e verifica mirata prima del numero | idem |

Un prefisso `fix:` o il parere di un agente non dimostrano la compatibilità: la dimostrano un test o una prova sul
formato vecchio. Un permesso **aggiunto** in `.claude/settings.json` (una nuova negazione) è compatibile; un
permesso tolto o allentato è una rottura del contratto di sicurezza e va scritto come tale.

La 1.0 arriva quando il contratto del §1 è dichiarato stabile e il bootstrap è stato provato da almeno una persona
che non l'ha scritto.

## 4. Rilascio

Ruoli: l'agente propone l'impatto e il numero con le evidenze; **l'operatore decide** il numero e la pubblicazione.
La pubblicazione è un'azione verso l'esterno: mai senza il suo ok esplicito.

1. **Base**: ultimo tag (`git describe --tags --abbrev=0`) e commit pubblicato su `origin/main`. Se non coincidono,
   si annotano entrambi e si chiarisce prima di numerare.
2. **Diff integrato** rispetto alla base, mostrato all'operatore, con la proposta d'impatto (§3).
3. **Igiene**: `tools/tests/termini-vietati.sh` con l'elenco locale dei termini vietati (nomi di clienti, persone,
   host, domini, indirizzi), indicato da `ARDESIA_TERMINI` e tenuto **fuori** dal repository. Nessuna riga trovata,
   oppure ogni riga spiegata. Va eseguito su tutta la storia che si pubblica, non solo sul diff.
4. **Test**: `tools/tests/` e `tools/agents/tests/`; `bash -n` sugli script; JSON di `.claude/settings.json` valido.
5. **CHANGELOG**: la sezione `## Non rilasciato` diventa `## X.Y.Z, AAAA-MM-GG`, con le rotture e le migrazioni in
   testa.
6. **Tag annotato** `vX.Y.Z` sul commit verificato, poi push di commit e tag. Una versione pubblicata è immutabile:
   un errore si corregge con la versione successiva, mai spostando il tag.
7. **Chiusura**: rilettura della destinazione (`git ls-remote --tags origin`, commit del tag uguale a quello
   verificato), riga nella storia dell'operatore.

Consegne fuori da GitHub (un archivio dato a una persona): nome del file, versione o commit di partenza, sha256 del
file, destinatario, data. Si registrano nel CHANGELOG.

## 5. Discendenze: gli agenti generati dal kit

- La skill `avvio-agente` scrive nel frontmatter di ogni file generato `kit: ardesia vX.Y.Z` (o il commit) e la
  `versione:` del modello da cui è nato.
- Aggiornare un agente esistente = la skill confronta i modelli della versione nuova con quelli d'origine e **propone
  le differenze** alla persona; non sovrascrive mai i suoi file.
- Un'istanza privata da cui il kit nasce (l'agente reale dell'autore) non è versionata pubblicamente: ciò che ne sale
  al kit entra come candidato, ripulito, con il caso che l'ha prodotto.

## Rinviati al primo caso pertinente
Linee di manutenzione e backport; versioni separate per singoli strumenti; firme dei tag; distribuzione come
pacchetto; migrazioni automatiche dei file in `~/.rx/`.
