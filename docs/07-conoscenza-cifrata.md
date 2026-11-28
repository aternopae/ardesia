---
stato: IDEA DI FONDO, non ancora implementata né collaudata
---

# 7. Conoscenza cifrata per perimetro (idea di fondo)

## Il problema
Gli agenti e le persone di un team scrivono conoscenza in markdown e la condividono attraverso git. Le classi di
conoscenza (`docs/06-agente-da-zero.md` §4) dicono di chi è ogni file e dove può stare; ma un repository collettivo,
una copia, un backup o un errore di destinazione possono portare un documento di un cliente fuori dal suo perimetro.
Le regole lo vietano; nulla lo impedisce.

## L'idea
**Cifrare inline le parti riservate dei markdown**, per perimetro e per operatore, lasciando in chiaro ciò che serve a
capire il documento e a sapere chi può aprirle.

- **Ogni persona e ogni agente ha la propria coppia di chiavi.** Le private non lasciano mai il vault di chi le
  possiede.
- **Un perimetro è un elenco di chiavi pubbliche** (persone e agenti allocati su quel cliente o progetto). Un blocco
  si cifra per tutti i destinatari del perimetro; un blocco personale, per l'operatore e i suoi agenti. Si
  distribuiscono solo chiavi pubbliche: entrare o uscire da un perimetro è una riga in un file e una nuova cifratura.
- **Il blocco resta comprensibile**: un'intestazione in chiaro dice di cosa si tratta, la classe e il perimetro (da
  cui il motivo della cifratura è implicito), chi può aprirlo, quando e da chi è stato cifrato.
- **Il vault è una regola generica attuata per postazione**: il metodo dice come si apre un blocco (uno strumento che
  scrive il testo in chiaro solo all'agente, mai su disco; la chiave non si legge mai); la postazione dice quali
  perimetri si possono sbloccare lì e dove sta la chiave. Su una macchina di un cliente si sblocca solo quel cliente:
  un blocco di un altro, arrivato per errore, resta illeggibile anche all'agente.
- **Proporzionalità**: lo sblocco dura un turno di lavoro (per esempio 8 ore), così non si digitano password in
  continuazione. Sono dati riservati, non segreti di stato: per dati di valore molto alto si adottano policy più
  strette (sblocchi brevi, chiavi su hardware, approvazioni).

## Forma del blocco (proposta)
````markdown
<!-- cifrato v1
argomento: accessi e indirizzi del cluster SQL di produzione
perimetro: cliente-acme
classe: customer-system
destinatari: perimetri/cliente-acme.recipients rev 4 (op:anna, op:luca, agente:ardesia)
cifrato: 2026-11-28T13:05Z, agente:ardesia per op:anna
-->
```age
-----BEGIN AGE ENCRYPTED FILE-----
...
-----END AGE ENCRYPTED FILE-----
```
<!-- /cifrato -->
````
`argomento` si scrive come l'oggetto di una mail che passa da un server altrui: dice di cosa si tratta, non il dato.

## Cosa protegge e cosa no
| Protegge | Non protegge |
|---|---|
| repository collettivi, copie, backup, perimetri sbagliati, operatore o cliente sbagliato | la macchina su cui si decifra: chi ne è amministratore legge la chiave in memoria o il testo in chiaro |
| la parte personale di un profilo in un repository condiviso | le tracce: trascrizioni dell'agente, cronologia dei file, memoria |
| | il fornitore del modello, che lavora sul testo in chiaro |
| | le versioni vecchie nella storia git, leggibili da chi era destinatario allora |

Un dato che non deve essere letto dagli amministratori di una macchina non deve stare su quella macchina: la
cifratura non sostituisce il perimetro, lo rende difficile da violare per errore.

## Precedenti
`age` (più destinatari, formato armato in ASCII), `sops` (cifratura parziale con più destinatari, ma per YAML, JSON,
ENV), `git-crypt` e `git-secret` (file interi). Nuovo: il formato inline in markdown con intestazione leggibile, legato
alle classi di conoscenza e al perimetro della postazione.

## Primo passo per chi vuole provarla
Due perimetri finti, tre identità (due persone, un agente), un repository di prova: un blocco di un perimetro non si
legge dall'altro; una postazione rifiuta lo sblocco di un perimetro che non prevede; un destinatario rimosso non legge
la versione nuova; un controllo prima del commit blocca un blocco lasciato in chiaro; lo sblocco scade dopo il turno.
