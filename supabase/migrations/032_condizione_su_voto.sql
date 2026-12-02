-- Domande che compaiono dopo certi voti: oltre che da una scelta, una domanda può dipendere da una
-- domanda a scala (per esempio «Cosa non va?» solo a chi ha dato 1 o 2).
-- Da eseguire UNA volta nell'SQL Editor di Supabase, PRIMA di pubblicare il sito. Dati e domande restano.

begin;

-- 1. I voti che fanno comparire la domanda
alter table public.domande add column mostra_se_valori smallint[] not null default '{}';
alter table public.domande drop constraint mostra_se_coerente;
alter table public.domande add constraint mostra_se_coerente check (
  case when mostra_se_domanda_id is null
    then cardinality(mostra_se_opzioni) = 0 and cardinality(mostra_se_valori) = 0
    else (cardinality(mostra_se_opzioni) = 0) <> (cardinality(mostra_se_valori) = 0)
  end);

-- 2. Controlli sulle domande
CREATE OR REPLACE FUNCTION private.proteggi_domande()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare n int; mn int; mx int; g public.domande%rowtype; cambia_tipo boolean;
begin
  if tg_op = 'UPDATE' then
    -- Cambiare tipo e ammesso solo da scelta singola a scelta multipla
    cambia_tipo := new.tipo_risposta is distinct from old.tipo_risposta
      and not (old.tipo_risposta = 'scelta_singola' and new.tipo_risposta = 'scelta_multipla');
    if (exists (select 1 from public.risposte where domanda_id = old.id)
        or exists (select 1 from public.risposte_extra where domanda_id = old.id))
       and (new.categoria is distinct from old.categoria
         or cambia_tipo
         or new.testo is distinct from old.testo
         or new.scala_min is distinct from old.scala_min
         or new.scala_max is distinct from old.scala_max
         or new.ambito_docente is distinct from old.ambito_docente
         or new.mostra_se_domanda_id is distinct from old.mostra_se_domanda_id
         or new.mostra_se_opzioni is distinct from old.mostra_se_opzioni
         or new.mostra_se_valori is distinct from old.mostra_se_valori) then
      raise exception 'Domanda con risposte gia raccolte: disattivala e creane una nuova';
    end if;
    -- Una domanda da cui ne dipendono altre attive non si disattiva e non cambia natura
    if exists (select 1 from public.domande c where c.mostra_se_domanda_id = old.id and c.attiva)
       and (not new.attiva
         or new.categoria is distinct from old.categoria
         or cambia_tipo) then
      raise exception 'Altre domande attive dipendono da questa: disattivale prima';
    end if;
  end if;

  if new.mostra_se_domanda_id is not null then
    if new.categoria not in ('generica','generica_docente','extra') then
      raise exception 'La condizione e ammessa solo nelle domande generiche, generiche sui docenti ed Extra';
    end if;
    select * into g from public.domande where id = new.mostra_se_domanda_id;
    if not found or g.id = new.id then raise exception 'Domanda da cui dipende non valida'; end if;
    if g.categoria <> new.categoria then
      raise exception 'La domanda da cui dipende deve avere la stessa categoria';
    end if;
    if g.tipo_risposta not in ('scelta_singola', 'scelta_multipla', 'scala') then
      raise exception 'La domanda da cui dipende deve essere a scelta o con un voto';
    end if;
    -- Da un voto dipende con dei voti, da una scelta con delle opzioni
    if (g.tipo_risposta = 'scala') <> (cardinality(new.mostra_se_valori) > 0) then
      raise exception 'La condizione non corrisponde al tipo della domanda da cui dipende: riscegli le risposte';
    end if;
    if g.mostra_se_domanda_id is not null then
      raise exception 'La domanda da cui dipende non puo dipendere a sua volta da un''altra';
    end if;
    if new.attiva then
      if not g.attiva then
        raise exception 'Attiva prima la domanda da cui dipende';
      end if;
      if exists (select 1 from unnest(new.mostra_se_opzioni) o
                 where not exists (select 1 from public.opzioni_risposta r
                                   where r.id = o and r.domanda_id = g.id)) then
        raise exception 'La condizione usa opzioni che la domanda non ha piu: riscegli le opzioni';
      end if;
      if exists (select 1 from unnest(new.mostra_se_valori) v where v < g.scala_min or v > g.scala_max) then
        raise exception 'La condizione usa voti fuori dalla scala: riscegli i voti';
      end if;
    end if;
  end if;

  if new.attiva then
    if new.tipo_risposta in ('scelta_singola', 'scelta_multipla') then
      select count(*) into n from public.opzioni_risposta where domanda_id = new.id;
      mn := private.get_setting_int('opzioni_min', 3);
      mx := private.get_setting_int('opzioni_max', 5);
      if n < mn or n > mx then
        raise exception 'Una domanda a scelta attiva deve avere da % a % opzioni (ora %)', mn, mx, n;
      end if;
    end if;
    if new.categoria in ('specifica_materia','specifica_docente')
       and not exists (select 1 from public.collegamenti_domanda where domanda_id = new.id) then
      raise exception 'Una domanda specifica attiva deve avere almeno un collegamento';
    end if;
  end if;
  return new;
end $function$;

-- 3. Invio delle materie: una condizione vale anche sui voti
CREATE OR REPLACE FUNCTION public.invia_compilazioni(p_edizione uuid, p_fuori_corso boolean, p_materie jsonb, p_anno smallint DEFAULT NULL::smallint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  m jsonb;
  v_mc uuid;
  v_materia uuid;
  v_comp uuid;
  v_saltati uuid[];
  v_mancanti int;
begin
  if p_materie is null or jsonb_typeof(p_materie) <> 'array' or jsonb_array_length(p_materie) = 0 then
    raise exception 'Nessuna materia da inviare';
  end if;
  if (select count(distinct e->>'materia_corso_id') from jsonb_array_elements(p_materie) e)
     <> jsonb_array_length(p_materie) then
    raise exception 'Una materia compare piu volte';
  end if;
  if not p_fuori_corso and p_anno is null then
    raise exception 'Indica il tuo anno oppure fuori corso';
  end if;

  for m in select * from jsonb_array_elements(p_materie) loop
    v_mc := (m->>'materia_corso_id')::uuid;
    select mc.materia_id into v_materia from public.materie_corso mc where mc.id = v_mc;
    if v_materia is null then raise exception 'Materia non valida'; end if;

    if exists (select 1 from jsonb_to_recordset(coalesce(m->'risposte', '[]'::jsonb)) as r(testo text)
               where length(btrim(coalesce(r.testo, ''))) > 1000) then
      raise exception 'Una risposta scritta supera i 1000 caratteri';
    end if;

    insert into public.compilazioni(edizione_id, materia_corso_id, anno_studente, fuori_corso)
      values (p_edizione, v_mc, case when p_fuori_corso then null else p_anno end, p_fuori_corso)
      returning id into v_comp;

    insert into public.blocchi_saltati(compilazione_id, insegnamento_id)
      select v_comp, t.val::uuid
      from jsonb_array_elements_text(coalesce(m->'blocchi_saltati', '[]'::jsonb)) as t(val);

    insert into public.risposte(compilazione_id, domanda_id, insegnamento_id, valore_numero, opzione_id, testo)
      select v_comp, r.domanda_id, r.insegnamento_id, r.valore_numero, r.opzione_id, nullif(btrim(r.testo), '')
      from jsonb_to_recordset(coalesce(m->'risposte', '[]'::jsonb))
        as r(domanda_id uuid, insegnamento_id uuid, valore_numero smallint, opzione_id uuid, testo text)
      where r.valore_numero is not null or r.opzione_id is not null or btrim(coalesce(r.testo, '')) <> '';

    -- Un testo solo nelle domande a risposta scritta, e solo testo in quelle
    if exists (
      select 1 from public.risposte r
      join public.domande d on d.id = r.domanda_id
      where r.compilazione_id = v_comp and ((r.testo is not null) <> (d.tipo_risposta = 'testo'))
    ) then
      raise exception 'Una risposta non corrisponde al tipo della domanda';
    end if;

    -- Piu risposte alla stessa domanda solo se e a scelta multipla
    if exists (
      select 1 from public.risposte r
      join public.domande d on d.id = r.domanda_id
      where r.compilazione_id = v_comp
      group by r.domanda_id, r.insegnamento_id, d.tipo_risposta
      having count(*) > 1 and d.tipo_risposta <> 'scelta_multipla'
    ) then
      raise exception 'Una domanda ammette una sola risposta';
    end if;

    -- Nessuna risposta a una domanda che, secondo le risposte precedenti, non andava mostrata
    if exists (
      select 1 from public.risposte r
      join public.domande d on d.id = r.domanda_id
      where r.compilazione_id = v_comp and d.mostra_se_domanda_id is not null
        and not exists (
          select 1 from public.risposte p
          where p.compilazione_id = v_comp and p.domanda_id = d.mostra_se_domanda_id
            and p.insegnamento_id is not distinct from r.insegnamento_id
            and (p.opzione_id = any(d.mostra_se_opzioni) or p.valore_numero = any(d.mostra_se_valori)))
    ) then
      raise exception 'Una risposta non e prevista in base alle risposte precedenti';
    end if;

    select coalesce(array_agg(t.val::uuid), '{}')
      into v_saltati
      from jsonb_array_elements_text(coalesce(m->'blocchi_saltati', '[]'::jsonb)) as t(val);

    -- Domande obbligatorie applicabili alla materia che non hanno risposta
    select count(*) into v_mancanti
    from (
      select d.id as domanda_id, null::uuid as insegnamento_id
      from public.domande d
      where d.attiva and d.obbligatoria
        and (d.categoria = 'generica'
          or (d.categoria = 'specifica_materia' and exists (
                select 1 from public.collegamenti_domanda c
                where c.domanda_id = d.id and c.materia_id = v_materia)))
        and (d.mostra_se_domanda_id is null or exists (
              select 1 from public.risposte p
              where p.compilazione_id = v_comp and p.domanda_id = d.mostra_se_domanda_id
                and p.insegnamento_id is null and (p.opzione_id = any(d.mostra_se_opzioni) or p.valore_numero = any(d.mostra_se_valori))))
      union all
      select d.id, i.id
      from public.domande d
      join public.insegnamenti i on i.materia_id = v_materia
      join public.docenti dc on dc.id = i.docente_id and dc.attivo
      where d.attiva and d.obbligatoria
        and not (i.id = any(v_saltati))
        and (d.categoria = 'generica_docente'
          or (d.categoria = 'specifica_docente' and (
                (d.ambito_docente = 'docente' and exists (
                   select 1 from public.collegamenti_domanda c
                   where c.domanda_id = d.id and c.docente_id = i.docente_id))
             or (d.ambito_docente = 'insegnamento' and exists (
                   select 1 from public.collegamenti_domanda c
                   where c.domanda_id = d.id and c.insegnamento_id = i.id)))))
        and (d.mostra_se_domanda_id is null or exists (
              select 1 from public.risposte p
              where p.compilazione_id = v_comp and p.domanda_id = d.mostra_se_domanda_id
                and p.insegnamento_id = i.id and (p.opzione_id = any(d.mostra_se_opzioni) or p.valore_numero = any(d.mostra_se_valori))))
    ) richieste
    where not exists (
      select 1 from public.risposte r
      where r.compilazione_id = v_comp
        and r.domanda_id = richieste.domanda_id
        and r.insegnamento_id is not distinct from richieste.insegnamento_id
    );
    if v_mancanti > 0 then
      raise exception 'Mancano % risposte obbligatorie', v_mancanti;
    end if;
  end loop;
end
$function$;

-- 4. Condizioni delle domande Extra
create or replace function private.condizione_extra_ok(p_dom uuid, p_op uuid[], p_val smallint[], p_extra jsonb)
returns boolean language sql stable set search_path to '' as $$
  select p_dom is null or exists (
    select 1 from jsonb_to_recordset(p_extra)
      as r(domanda_id uuid, valore_numero smallint, opzione_id uuid, opzioni_ids uuid[])
    where r.domanda_id = p_dom
      and (r.opzione_id = any(p_op) or r.opzioni_ids && p_op or r.valore_numero = any(p_val)));
$$;

CREATE OR REPLACE FUNCTION public.invia_compilazioni_verificate(p_hash text, p_edizione uuid, p_fuori_corso boolean, p_materie jsonb, p_anno smallint DEFAULT NULL::smallint, p_extra jsonb DEFAULT NULL::jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  m jsonb;
  v_extra jsonb := coalesce(p_extra, '[]'::jsonb);
  v_fatto boolean;
  v_manc int;
  v_corso uuid;
  v_anno smallint := case when p_fuori_corso then null else p_anno end;
  v_scelta public.scelte_studenti%rowtype;
begin
  if p_hash is null or length(p_hash) < 32 then
    raise exception 'Verifica dello studente mancante';
  end if;
  if p_materie is null or jsonb_typeof(p_materie) <> 'array' or jsonb_array_length(p_materie) = 0 then
    raise exception 'Nessuna materia da inviare';
  end if;
  if jsonb_typeof(v_extra) <> 'array' then
    raise exception 'Risposte extra non valide';
  end if;
  if (select count(distinct e->>'materia_corso_id') from jsonb_array_elements(p_materie) e)
     <> jsonb_array_length(p_materie) then
    raise exception 'Una materia compare piu volte';
  end if;

  -- Tutte le materie di un invio appartengono allo stesso corso
  select min(mc.corso_id::text)::uuid into v_corso
    from jsonb_array_elements(p_materie) e
    join public.materie_corso mc on mc.id = (e->>'materia_corso_id')::uuid;
  if v_corso is null or (select count(distinct mc.corso_id)
                         from jsonb_array_elements(p_materie) e
                         join public.materie_corso mc on mc.id = (e->>'materia_corso_id')::uuid) <> 1 then
    raise exception 'Le materie inviate devono essere di un solo corso';
  end if;

  -- Corso e anno: al primo invio si registrano, poi devono restare quelli
  select * into v_scelta from public.scelte_studenti
    where edizione_id = p_edizione and studente_hash = p_hash;
  if found then
    if v_scelta.corso_id <> v_corso or v_scelta.fuori_corso <> p_fuori_corso
       or v_scelta.anno_studente is distinct from v_anno then
      raise exception 'In questa edizione hai gia inviato risposte con un altro corso o un altro anno: non si possono cambiare.';
    end if;
  else
    insert into public.scelte_studenti(edizione_id, studente_hash, corso_id, anno_studente, fuori_corso)
      values (p_edizione, p_hash, v_corso, v_anno, p_fuori_corso);
  end if;

  for m in select * from jsonb_array_elements(p_materie) loop
    begin
      insert into public.partecipazioni(edizione_id, materia_corso_id, studente_hash)
        values (p_edizione, (m->>'materia_corso_id')::uuid, p_hash);
    exception when unique_violation then
      raise exception 'Hai gia compilato una delle materie scelte. Torna indietro e togli quelle gia inviate.';
    end;
  end loop;

  perform public.invia_compilazioni(p_edizione, p_fuori_corso, p_materie, p_anno);

  v_fatto := exists (select 1 from public.partecipazioni_extra
                     where edizione_id = p_edizione and studente_hash = p_hash);
  if v_fatto then
    if jsonb_array_length(v_extra) > 0 then
      raise exception 'Hai gia risposto alle domande extra.';
    end if;
  elsif jsonb_array_length(v_extra) > 0
     or exists (select 1 from public.domande where attiva and categoria = 'extra' and obbligatoria) then
    if (select count(distinct e->>'domanda_id') from jsonb_array_elements(v_extra) e)
       <> jsonb_array_length(v_extra) then
      raise exception 'Una domanda extra compare piu volte';
    end if;
    if exists (select 1 from jsonb_to_recordset(v_extra)
                 as r(domanda_id uuid, valore_numero smallint, opzione_id uuid, opzioni_ids uuid[], testo text)
               where length(btrim(coalesce(r.testo, ''))) > 1000) then
      raise exception 'Una risposta scritta supera i 1000 caratteri';
    end if;

    -- Nessuna risposta a una domanda Extra che le risposte precedenti non prevedevano
    if exists (select 1 from jsonb_to_recordset(v_extra)
                 as r(domanda_id uuid, valore_numero smallint, opzione_id uuid, opzioni_ids uuid[], testo text)
               join public.domande d on d.id = r.domanda_id
               where not private.condizione_extra_ok(d.mostra_se_domanda_id, d.mostra_se_opzioni, d.mostra_se_valori, v_extra)) then
      raise exception 'Una risposta extra non e prevista in base alle risposte precedenti';
    end if;

    select count(*) into v_manc
    from public.domande d
    where d.attiva and d.categoria = 'extra' and d.obbligatoria
      and private.condizione_extra_ok(d.mostra_se_domanda_id, d.mostra_se_opzioni, d.mostra_se_valori, v_extra)
      and not exists (
        select 1 from jsonb_to_recordset(v_extra)
          as r(domanda_id uuid, valore_numero smallint, opzione_id uuid, opzioni_ids uuid[], testo text)
        where r.domanda_id = d.id
          and (r.valore_numero is not null or r.opzione_id is not null or cardinality(r.opzioni_ids) > 0
               or btrim(coalesce(r.testo, '')) <> ''));
    if v_manc > 0 then
      raise exception 'Mancano % risposte obbligatorie nelle domande extra', v_manc;
    end if;

    -- Scelta multipla: tutte le opzioni segnate stanno nella stessa riga, quindi una riga resta una persona
    insert into public.risposte_extra(edizione_id, domanda_id, valore_numero, opzione_id, opzioni_ids, testo, corso_id, anno_studente, fuori_corso)
      select p_edizione, r.domanda_id, r.valore_numero, r.opzione_id, nullif(r.opzioni_ids, '{}'), nullif(btrim(r.testo), ''), v_corso, v_anno, p_fuori_corso
      from jsonb_to_recordset(v_extra)
        as r(domanda_id uuid, valore_numero smallint, opzione_id uuid, opzioni_ids uuid[], testo text)
      where r.valore_numero is not null or r.opzione_id is not null or cardinality(r.opzioni_ids) > 0
         or btrim(coalesce(r.testo, '')) <> '';

    if jsonb_array_length(v_extra) > 0 then
      insert into public.partecipazioni_extra(edizione_id, studente_hash) values (p_edizione, p_hash)
        on conflict do nothing;
    end if;
  end if;
end
$function$;

drop function private.condizione_extra_ok(uuid, uuid[], jsonb);

commit;
