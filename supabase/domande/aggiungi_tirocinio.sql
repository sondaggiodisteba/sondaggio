-- Due domande sul tirocinio, per ogni materia, aggiunte come BOZZE.
-- Da eseguire UNA volta nell'SQL Editor di Supabase, DOPO carica_domande.sql.

begin;

do $tirocinio$
declare
  v_lotto timestamptz;
  v_base int;
  q_previsto uuid;
  q_tempo uuid;
  si uuid;
begin
  if exists (select 1 from public.domande where testo = 'Per questo insegnamento è previsto un tirocinio?' and eliminato_il is null) then
    raise exception 'Le domande sul tirocinio risultano già caricate';
  end if;
  -- Il momento in cui sono state caricate le altre: usandolo, attiva_domande.sql attiva anche queste
  select created_at into v_lotto from public.domande
    where testo = 'Che percentuale di lezioni hai seguito?' and eliminato_il is null limit 1;
  if v_lotto is null then
    raise exception 'Prima va eseguito carica_domande.sql';
  end if;
  select coalesce(max(ordine), 0) into v_base from public.domande where categoria = 'generica';

  insert into public.domande(testo, categoria, gruppo, tipo_risposta, obbligatoria, attiva, ordine, created_at)
    values ('Per questo insegnamento è previsto un tirocinio?', 'generica', 'Tirocinio', 'scelta_singola', true, false, v_base + 10, v_lotto)
    returning id into q_previsto;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (q_previsto, 'Sì', 1) returning id into si;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (q_previsto, 'No', 2), (q_previsto, 'Non lo so', 3);

  insert into public.domande(testo, categoria, gruppo, tipo_risposta, obbligatoria, attiva, ordine, created_at, mostra_se_domanda_id, mostra_se_opzioni)
    values ('In quanto tempo è stato attivato il tirocinio, dalla tua richiesta?', 'generica', 'Tirocinio', 'scelta_singola', true, false,
            v_base + 20, v_lotto, q_previsto, array[si])
    returning id into q_tempo;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values
    (q_tempo, 'Entro un mese', 1), (q_tempo, 'Da 1 a 3 mesi', 2), (q_tempo, 'Oltre 3 mesi', 3),
    (q_tempo, 'Non è ancora stato attivato', 4), (q_tempo, 'Non l’ho richiesto', 5);

  -- Prova di attivazione, annullata subito
  begin
    update public.domande set attiva = true where id = q_previsto;
    update public.domande set attiva = true where id = q_tempo;
    raise exception 'prova superata';
  exception when others then
    if sqlerrm <> 'prova superata' then raise; end if;
  end;
end
$tirocinio$;

commit;

select testo, attiva from public.domande where gruppo = 'Tirocinio' and eliminato_il is null order by ordine;
