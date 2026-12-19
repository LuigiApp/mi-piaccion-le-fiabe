# Mi piaccion le fiabe raccontane altre

Sito statico in la radice del repository, configurazione del database in i file SQL. Nessuna dipendenza di build. Il sito riprende la barra scura, le fasce rosso-blu, la locandina e la scheda RSVP del riferimento, con uno smile animato e rispetto di `prefers-reduced-motion`.

## Collegare il database

1. In Supabase, crea un progetto dedicato in una regione UE. Non riutilizzare il database dell’invito originale. Nel **SQL Editor**, esegui `setup.sql` una sola volta come ruolo `postgres`.
2. Sempre nello **SQL Editor**, esegui `verifica.sql`: simula invio, reinvio, rinuncia, dati non validi e tentativi di lettura non autorizzati. Usa il rollback e non lascia RSVP di prova.
3. Nella documentazione Data API/API Docs del progetto, seleziona la funzione `submit_rsvp`, copia l’endpoint POST completo indicato nell’esempio e incollalo in `config.mjs` come `endpoint`. In **Project Settings → API Keys**, copia la chiave **Publishable** (`sb_publishable_…`) nel campo `publishableKey`. Non inserire mai password, chiavi secret o `service_role` nel repository. Senza configurazione il pulsante rimane inattivo.

## Pubblicare con GitHub Pages

1. Crea un nuovo repository sotto **luigiapp** con nome `mi-piaccion-le-fiabe`, senza modificare il precedente. Un repository pubblico rende accessibili anche la foto e i file del sito.
2. Carica i file mantenendo la radice del repository alla radice del nuovo repository e verifica che `.nojekyll` sia incluso.
3. In **Settings → Pages**, scegli **Deploy from a branch**, ramo `main`, cartella `/ (root)`. Dopo il deploy, copia l’URL mostrato da Pages. Non pubblicare CSV o credenziali nel repository.
4. Sul sito pubblicato verifica il passaggio Sì/No, poi invia una sola risposta di collaudo con contatti fittizi (`@example.invalid`). Controlla in Supabase che ci sia una sola riga dopo un reinvio con la stessa mail, e rimuovi esclusivamente la riga fittizia. Verifica anche da smartphone.

## Consultare ed esportare

- **Table Editor → `rsvp`**: risposte, recapiti, numeri e timestamp con fuso orario.
- **SQL Editor**, esegui `select * from public.rsvp_totals;` per risposte, conferme, rinunce, adulti, bambini e vegetariani. I vegetariani sono inclusi nei partecipanti, non si sommano ad adulti e bambini.
- **SQL Editor**, esegui `select * from public.rsvp_csv order by created_at desc;` e nei risultati seleziona **Export → Download CSV**. La vista antepone un apostrofo nei campi che il foglio elettronico potrebbe interpretare; i valori originali restano in `rsvp`. Conserva il CSV solo in uno spazio a cui accedono gli organizzatori autorizzati.

## Accesso e gestione

L’unica operazione disponibile ai visitatori è l’invio: RLS e permessi impediscono la lettura, la modifica e la cancellazione delle risposte via API pubblica. Il database valida i campi e conserva la prima risposta per ogni email normalizzata, anche in caso di clic ripetuti o connessione interrotta. Il modulo non richiede una prova di possesso dell’indirizzo: il blocco dei duplicati non è una protezione completa contro invii abusivi. Non aggiungere membri al progetto che non debbano gestire le risposte; rimuovi i dati quando non servono più. Il 3 gennaio è mostrato come scadenza nell’invito e non comporta una chiusura automatica del modulo.
