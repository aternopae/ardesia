# Vault di rx (formato v2) e aggiornamento dalla 0.1.x

Il vault `~/.rx/vault.gpg` tiene le credenziali che gli strumenti usano senza mostrarle: password delle master
(`rxm`), token delle API (`rapi`), credenziali dei vCenter (`vci`), passphrase delle chiavi ssh (`rxm`). È un file GPG
simmetrico (AES256), senza cache della passphrase; il chiaro vive solo in variabili e pipe, e per `rxm vault edit` in
un file di `/dev/shm` cancellato con `shred` all'uscita. Codice comune: `tools/rxvault.sh`.

Chi lo usa: solo l'operatore, da terminale. All'agente `gpg`, `rxm vault` e la lettura del vault sono negati
(`.claude/settings.json`).

## Formato

```
# rx-vault 2
voce<TAB>tipo<TAB>utente<TAB>segreto
```

| Tipo | Voce | Utente | Chi la usa |
|---|---|---|---|
| `ssh-password` | nome della master in `~/.rx/masters.tsv` | utente ssh | `rxm open` |
| `api-token` | `voce_vault` di `~/.rx/apis.tsv` (di solito `api-<cliente>-<api>`) | utente dell'API | `rapi open` |
| `vcenter` | `vcenter-<nome corto del server>` (o `$VCI_VAULT_ENTRY`) | `DOMINIO\utente` | `vci login` |
| `ssh-key-passphrase` | nome del file in `~/.rx/keys/` | `-` | `rxm open`, `rxm vault keys` |

Righe vuote e righe con `#` ignorate. La stessa voce può comparire con tipi diversi; la stessa coppia voce e tipo una
volta sola. Il formato v1 della 0.1.x (`nome<TAB>utente<TAB>segreto`, senza intestazione) resta leggibile da tutti gli
strumenti; si scrive solo v2.

## Comandi

| Comando | Cosa fa |
|---|---|
| `rxm vault init` | crea il vault v2 (passphrase di almeno 12 caratteri, chiesta due volte), con una riga d'esempio commentata per ogni master con password |
| `rxm vault edit` | una passphrase, editor sul chiaro; se la sintassi non torna mostra le righe sbagliate (mai i segreti) e riapre l'editor; senza modifiche non riscrive niente |
| `rxm vault check` | formato, sintassi, voci (voce, tipo, utente: mai i segreti), confronto con `masters.tsv`, `apis.tsv` e chiavi |
| `rxm vault migrate` | v1 → v2 con la stessa passphrase, vecchio file archiviato |
| `rxm vault keys [list]` | chiavi in `~/.rx/keys/`: protette o no, passphrase nel vault o no |
| `rxm vault keys protect <file>` | passphrase casuale (mai mostrata) sulla chiave, registrata nel vault; `rxm open` la usa da sé |
| `rxm vault keys unprotect <file>` | il contrario: chiave senza passphrase, voce tolta dal vault |

Ogni scrittura cifra in `vault.gpg.new`, la rilegge e la confronta con il chiaro, poi la mette al posto del vault; il
precedente resta in `vault.gpg.prev`. Ogni apertura (`rxm open` con password o chiave protetta, `rapi open`,
`vci login`) chiede la passphrase: niente cache, finché operatore e agente girano con lo stesso utente.

## Aggiornamento dalla 0.1.x

Gli strumenti nuovi leggono anche il vault v1: dopo l'aggiornamento tutto funziona come prima, e la migrazione si
fa quando si vuole. Tempo: dieci minuti.

### 1. Prima: residui in chiaro della 0.1.0

Fino alla 0.1.0 `rxm vault init` ed `edit` lasciavano una copia in chiaro in `/dev/shm` (CHANGELOG, 0.1.1):

```
ls -l /dev/shm/rxvault.*        # niente = a posto
shred -u /dev/shm/rxvault.*     # se ce ne sono
```

### 2. Strumenti

`git pull` nel clone del kit, poi `tools/install.sh` (link in `~/bin`; `rxvault.sh` si trova da sé accanto a `rxm`).
Le sessioni `rapi` e `vci` già aperte non cambiano: hanno il codice vecchio caricato fino alla chiusura.

### 3. Controllo, senza cambiare niente

```
rxm vault check
```

Mostra "formato v1", le voci e il confronto. Una riga "da sistemare" è un nome che non corrisponde, già nel v1:
per esempio una master `demo-storage-bkp` e una voce `demo-storage-bck`. `rxm open` cerca la voce con il nome
esatto della master, quindi quella master oggi non si apre. Si corregge dopo la migrazione, al punto 5.

### 4. Migrazione

```
rxm vault migrate
```

- Stessa passphrase, chiesta una volta. Il v1 resta in `~/.rx/vault.gpg.v1-<data UTC>`.
- I tipi si deducono: master con password in `masters.tsv` → `ssh-password`; voci `api-*` → `api-token`.
- Per le altre voci chiede il tipo. Di solito sono password di master passate alla chiave (`auth=key`) o voci di
  master che non ci sono più: `1` (`ssh-password`) le tiene come riserva. Un vCenter è `3`.
- Prima di scrivere valida il v2, lo confronta in memoria con il v1 (stampa solo conteggi e nomi: `voci v1: N,
  voci v2: N, uguali: N, da controllare: 0`), poi cifra e rilegge. Se qualcosa non torna, non scrive niente.
- **Rollback**: `mv ~/.rx/vault.gpg.v1-<data UTC> ~/.rx/vault.gpg`.

### 5. Ritocchi con `rxm vault edit`

- Nomi che non corrispondono (punto 3): si cambia la prima colonna della voce, o il nome della master in
  `masters.tsv` e negli altri file che la citano. Una riga del vault di solito costa meno.
- Credenziali del vCenter, perché `vci login` non chieda più utente e password:
  `vcenter-<nome corto>	vcenter	DOMINIO\utente	<password>`. L'utente nella forma che il vCenter mostra in
  `vci status` dopo un login riuscito.
- **Separatori**: TAB, non spazi. Una riga copiata dal terminale arriva con gli spazi: si scrive a mano con il tasto
  Tab. In nano Alt+P mostra i TAB (`»`) e gli spazi (`·`). Se una riga non ha 4 colonne, l'editor si riapre.

Alla fine `rxm vault check` deve dire "formato v2", "sintassi: ok" e "tutto allineato".

### 6. Prova

Una per tipo, dopo la migrazione: `rxm open <master con password>`, `rapi open <api>`, `vci login` (solo la
passphrase del vault, niente richiesta di utente e password). Poi `rxm status`.

### 7. Chiavi (facoltativo)

`rxm vault keys` elenca le chiavi senza passphrase. `rxm vault keys protect <file>` ne mette una casuale e la
registra nel vault: la chiave copiata fuori dalla macchina non basta più. In cambio `rxm open` di quella master
chiede la passphrase del vault, che prima per una chiave non serviva. Una chiave alla volta, con una `rxm open` di prova dopo ciascuna. Rollback:
`rxm vault keys unprotect <file>`.

Limite dichiarato: finché agente e operatore usano lo stesso utente Unix, il confine vero è la passphrase del vault,
che l'agente non vede; la protezione delle chiavi ferma le copie, non un processo dello stesso utente.
