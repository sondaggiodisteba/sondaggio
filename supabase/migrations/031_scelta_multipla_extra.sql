-- Scelta multipla anche nelle domande Extra.
-- Le risposte Extra non sono collegate fra loro né a chi le ha date: per contare le persone, tutte le
-- opzioni segnate si salvano in una riga sola (colonna opzioni_ids). Nessun nuovo identificativo.
-- Da eseguire UNA volta nell'SQL Editor di Supabase, prima di pubblicare il sito. Le risposte già raccolte restano.

begin;

-- 1. Dove si salvano le opzioni segnate
alter table public.risposte_extra add column opzioni_ids uuid[];
alter table public.risposte_extra drop constraint un_solo_valore_extra;
alter table public.risposte_extra add constraint un_solo_valore_extra
  check (num_nonnulls(valore_numero, opzione_id, opzioni_ids, testo) = 1);
alter table public.risposte_extra add constraint opzioni_extra_non_vuote
  check (opzioni_ids is null or cardinality(opzioni_ids) > 0);

-- 2. Il tipo ora è ammesso
alter table public.domande drop constraint scelta_multipla_non_extra;

-- 3. Controllo di ogni risposta Extra
create or replace function private.valida_risposta_extra() returns trigger
language plpgsql security definer set search_path to '' as $$
declare d public.domande%rowtype;
begin
  if not exists (select 1 from public.edizioni where id = new.edizione_id and aperta) then
    raise exception 'L''edizione non e aperta alla compilazione';
  end if;
  select * into d from public.domande where id = new.domanda_id;
  if not found or not d.attiva or d.categoria <> 'extra' then
    raise exception 'Domanda non valida o non attiva';
  end if;
  if d.tipo_risposta = 'scala' then
    if new.valore_numero is null or new.valore_numero < d.scala_min or new.valore_numero > d.scala_max then
      raise exception 'Valore fuori dalla scala';
    end if;
  elsif d.tipo_risposta = 'scelta_singola' then
    if new.opzione_id is null or not exists (
      select 1 from public.opzioni_risposta o where o.id = new.opzione_id and o.domanda_id = d.id) then
      raise exception 'Opzione non valida per questa domanda';
    end if;
  elsif d.tipo_risposta = 'scelta_multipla' then
    -- Almeno un'opzione, tutte di questa domanda e nessuna ripetuta
    if new.opzioni_ids is null or cardinality(new.opzioni_ids) <> (
      select count(*) from public.opzioni_risposta o where o.domanda_id = d.id and o.id = any(new.opzioni_ids)) then
      raise exception 'Opzioni non valide per questa domanda';
    end if;
  elsif new.testo is null then
    raise exception 'Serve una risposta scritta';
  end if;
  return new;
end $$;

-- 4. Con risposte Extra raccolte le opzioni non si toccano (prima bastava il legame diretto, che qui non c'è)
create or replace function private.proteggi_opzioni() returns trigger
language plpgsql security definer set search_path = '' as $$
declare did uuid; n int; mx int; mn int; att boolean;
begin
  if tg_op = 'DELETE' then did := old.domanda_id; else did := new.domanda_id; end if;
  if exists (select 1 from public.risposte where domanda_id = did)
     or exists (select 1 from public.risposte_extra where domanda_id = did) then
    raise exception 'Domanda con risposte gia raccolte: le opzioni non sono modificabili';
  end if;
  select count(*) into n from public.opzioni_risposta where domanda_id = did;
  if tg_op = 'INSERT' or (tg_op = 'UPDATE' and old.domanda_id <> new.domanda_id) then
    mx := private.get_setting_int('opzioni_max', 5);
    if n >= mx then raise exception 'Massimo % opzioni per domanda', mx; end if;
  end if;
  if tg_op = 'DELETE' then
    select attiva into att from public.domande where id = did;
    mn := private.get_setting_int('opzioni_min', 3);
    if found and att and (n - 1) < mn then
      raise exception 'Una domanda attiva deve avere almeno % opzioni', mn;
    end if;
    return old;
  end if;
  return new;
end $$;

-- 5. Domande Extra condizionate: vale anche se la domanda da cui dipendono è a scelta multipla
create or replace function private.condizione_extra_ok(p_dom uuid, p_op uuid[], p_extra jsonb)
returns boolean language sql stable set search_path to '' as $$
  select p_dom is null or exists (
    select 1 from jsonb_to_recordset(p_extra) as r(domanda_id uuid, opzione_id uuid, opzioni_ids uuid[])
    where r.domanda_id = p_dom and (r.opzione_id = any(p_op) or r.opzioni_ids && p_op));
$$;

-- 6. Invio: come prima, in più le opzioni multiple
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
               where not private.condizione_extra_ok(d.mostra_se_domanda_id, d.mostra_se_opzioni, v_extra)) then
      raise exception 'Una risposta extra non e prevista in base alle risposte precedenti';
    end if;

    select count(*) into v_manc
    from public.domande d
    where d.attiva and d.categoria = 'extra' and d.obbligatoria
      and private.condizione_extra_ok(d.mostra_se_domanda_id, d.mostra_se_opzioni, v_extra)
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

-- 7. Statistiche: n sono le persone, la distribuzione conta ogni opzione segnata
create or replace function public.stat_extra(p_edizione uuid)
returns table(domanda_id uuid, n bigint, somma bigint, distribuzione jsonb)
language sql stable set search_path to '' as $$
  with risposte as (
    select r.domanda_id, r.valore_numero, r.opzione_id, r.opzioni_ids
    from public.risposte_extra r
    where r.edizione_id = p_edizione and r.testo is null
  ),
  persone as (
    select x.domanda_id, count(*) as n, coalesce(sum(x.valore_numero), 0) as somma
    from risposte x group by x.domanda_id
  ),
  voci as (
    select x.domanda_id, v.chiave, count(*) as k
    from risposte x
    cross join lateral unnest(
      case when x.opzioni_ids is not null then x.opzioni_ids::text[]
           else array[coalesce(x.valore_numero::text, x.opzione_id::text)] end
    ) as v(chiave)
    group by x.domanda_id, v.chiave
  )
  select p.domanda_id, p.n::bigint, p.somma::bigint, jsonb_object_agg(v.chiave, v.k)
  from persone p join voci v on v.domanda_id = p.domanda_id
  group by p.domanda_id, p.n, p.somma
$$;

commit;
