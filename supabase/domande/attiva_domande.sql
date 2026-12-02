-- Attiva in una volta le domande caricate con carica_domande.sql (quelle create tutte nello stesso istante),
-- nell'ordine giusto: prima quelle da cui altre dipendono. Dal pannello si dovrebbe fare una per una.
-- Da eseguire dopo averle controllate. Le domande eliminate non vengono toccate.

begin;

update public.domande set attiva = true
where not attiva and eliminato_il is null and mostra_se_domanda_id is null
  and created_at in (select created_at from public.domande group by created_at having count(*) >= 10);

update public.domande set attiva = true
where not attiva and eliminato_il is null and mostra_se_domanda_id is not null
  and created_at in (select created_at from public.domande group by created_at having count(*) >= 10);

commit;

select categoria, count(*) as attive from public.domande where attiva group by categoria order by categoria;
