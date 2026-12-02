-- Nelle domande sulla biblioteca specifica che è quella del plesso B.
-- Serve solo se le domande sono GIÀ state caricate (altrimenti carica_domande.sql ha già i testi nuovi).
-- Si può eseguire più volte. Se una di queste domande ha già risposte, il database rifiuta e non cambia nulla.

begin;

update public.domande set testo = 'I testi consigliati nel programma d’esame sono reperibili e in numero adeguato nella Biblioteca del plesso B? (salta se non li hai mai cercati)'
where testo = 'I testi consigliati nel programma d’esame sono reperibili e in numero adeguato in Biblioteca? (salta se non li hai mai cercati)' and eliminato_il is null;

update public.domande set testo = 'Quali testi mancano o non bastano nella Biblioteca del plesso B?'
where testo = 'Quali testi mancano o non bastano in Biblioteca?' and eliminato_il is null;

update public.domande set testo = 'Come valuti la Biblioteca del plesso B dopo la riqualificazione (spazi, disponibilità dei testi consigliati, comfort)?'
where testo = 'Come valuti la Biblioteca dopo la riqualificazione (spazi, disponibilità dei testi consigliati, comfort)?' and eliminato_il is null;

update public.domande set testo = 'Come valuti la disponibilità e il supporto del personale della Biblioteca del plesso B?'
where testo = 'Come valuti la disponibilità e il supporto del personale della Biblioteca?' and eliminato_il is null;

update public.domande set testo = 'Gli attuali orari di apertura della Biblioteca del plesso B sono adeguati ai tuoi ritmi di studio?'
where testo = 'Gli attuali orari di apertura della Biblioteca sono adeguati ai tuoi ritmi di studio?' and eliminato_il is null;

update public.domande set testo = 'Quale fascia oraria preferiresti per la Biblioteca del plesso B?'
where testo = 'Quale fascia oraria preferiresti?' and eliminato_il is null;

update public.domande set testo = 'Hai suggerimenti per migliorare Segreteria Didattica, Segreteria Studenti e la Biblioteca del plesso B?'
where testo = 'Hai suggerimenti per migliorare Segreteria Didattica, Segreteria Studenti e Biblioteca?' and eliminato_il is null;

commit;

select testo, attiva from public.domande where testo like '%plesso B%' and eliminato_il is null order by categoria, ordine;
