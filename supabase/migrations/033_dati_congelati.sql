-- Le edizioni chiuse restano come sono: eliminando una domanda, una materia, un docente o un corso che ha
-- dati raccolti, la voce sparisce dal pannello e dal sondaggio ma viene conservata, così statistiche e
-- report di quelle edizioni non cambiano. I dati si cancellano solo eliminando l'edizione.
-- Da eseguire UNA volta nell'SQL Editor di Supabase, PRIMA di pubblicare il sito. Non cancella niente.

begin;

-- 1. Quando la voce è stata tolta (vuoto: è in uso)
alter table public.corsi_di_laurea add column eliminato_il timestamptz;
alter table public.materie add column eliminato_il timestamptz;
alter table public.docenti add column eliminato_il timestamptz;
alter table public.domande add column eliminato_il timestamptz;

-- Una voce tolta non può tornare a comparire agli studenti
alter table public.corsi_di_laurea add constraint corso_eliminato_spento check (eliminato_il is null or not attivo);
alter table public.materie add constraint materia_eliminata_spenta check (eliminato_il is null or not attiva);
alter table public.docenti add constraint docente_eliminato_spento check (eliminato_il is null or not attivo);
alter table public.domande add constraint domanda_eliminata_spenta check (eliminato_il is null or not attiva);

-- Il nome di un corso tolto si può riusare
alter table public.corsi_di_laurea drop constraint corsi_di_laurea_dipartimento_id_nome_key;
create unique index corsi_nome_unico on public.corsi_di_laurea (dipartimento_id, nome) where eliminato_il is null;

-- 2. Cancella davvero le voci tolte che non hanno più nessun dato (dopo l'eliminazione di un'edizione)
create or replace function private.pulisci_eliminati()
returns void language plpgsql security definer set search_path to '' as $$
declare v_id uuid;
begin
  -- Domande: prima quelle che dipendono da un'altra, poi quelle rimaste senza dipendenti
  delete from public.domande d
  where d.eliminato_il is not null and d.mostra_se_domanda_id is not null
    and not exists (select 1 from public.risposte r where r.domanda_id = d.id)
    and not exists (select 1 from public.risposte_extra x where x.domanda_id = d.id);
  delete from public.domande d
  where d.eliminato_il is not null
    and not exists (select 1 from public.risposte r where r.domanda_id = d.id)
    and not exists (select 1 from public.risposte_extra x where x.domanda_id = d.id)
    and not exists (select 1 from public.domande f where f.mostra_se_domanda_id = d.id);

  for v_id in
    select k.id from public.corsi_di_laurea k
    where k.eliminato_il is not null and not exists (
      select 1 from public.materie_corso mc join public.compilazioni c on c.materia_corso_id = mc.id
      where mc.corso_id = k.id)
  loop
    delete from public.partecipazioni where materia_corso_id in (select id from public.materie_corso where corso_id = v_id);
    delete from public.materie_corso where corso_id = v_id;
    delete from public.corsi_di_laurea where id = v_id;
  end loop;

  for v_id in
    select m.id from public.materie m
    where m.eliminato_il is not null and not exists (
      select 1 from public.materie_corso mc join public.compilazioni c on c.materia_corso_id = mc.id
      where mc.materia_id = m.id)
  loop
    delete from public.partecipazioni where materia_corso_id in (select id from public.materie_corso where materia_id = v_id);
    delete from public.insegnamenti where materia_id = v_id;
    delete from public.materie_corso where materia_id = v_id;
    delete from public.materie where id = v_id;
  end loop;

  for v_id in
    select d.id from public.docenti d
    where d.eliminato_il is not null
      and not exists (select 1 from public.risposte r join public.insegnamenti i on i.id = r.insegnamento_id
                      where i.docente_id = d.id)
      and not exists (select 1 from public.blocchi_saltati b join public.insegnamenti i on i.id = b.insegnamento_id
                      where i.docente_id = d.id)
  loop
    delete from public.insegnamenti where docente_id = v_id;
    delete from public.docenti where id = v_id;
  end loop;
end $$;
revoke all on function private.pulisci_eliminati() from public, anon, authenticated;

-- 3. «Elimina»: con p_esegui = false dice soltanto cosa succederebbe
create or replace function public.elimina_voce(p_tipo text, p_id uuid, p_esegui boolean default false)
returns jsonb
language plpgsql security definer set search_path to '' as $$
declare
  v_ids uuid[];
  v_mc uuid[];
  v_ins uuid[];
  v_comp uuid[];
  v_risposte bigint := 0;
  v_extra bigint := 0;
  v_dip bigint := 0;
  v_conserva boolean;
begin
  if not (select private.e_admin()) then
    raise exception 'Solo un admin puo eliminare';
  end if;

  if p_tipo = 'domanda' then
    if not exists (select 1 from public.domande where id = p_id and eliminato_il is null) then
      raise exception 'Domanda non trovata';
    end if;
    -- La domanda e quelle che dipendono da lei (un solo livello)
    select coalesce(array_agg(id), '{}'), count(*) filter (where eliminato_il is null)
      into v_ids, v_dip from public.domande where mostra_se_domanda_id = p_id;
    v_ids := v_ids || p_id;
    if exists (select 1 from public.risposte r
               join public.compilazioni c on c.id = r.compilazione_id
               join public.edizioni e on e.id = c.edizione_id
               where e.aperta and r.domanda_id = any(v_ids))
       or exists (select 1 from public.risposte_extra x join public.edizioni e on e.id = x.edizione_id
                  where e.aperta and x.domanda_id = any(v_ids)) then
      raise exception 'L''edizione aperta ha gia risposte a questa domanda: chiudila prima di eliminarla';
    end if;
    select count(*) into v_risposte from public.risposte where domanda_id = any(v_ids);
    select count(*) into v_extra from public.risposte_extra where domanda_id = any(v_ids);
    v_conserva := v_risposte + v_extra > 0;
    if p_esegui then
      -- Prima si spengono quelle che dipendono, poi la domanda
      update public.domande set attiva = false where id = any(v_ids) and id <> p_id and attiva;
      update public.domande set attiva = false where id = p_id and attiva;
      if v_conserva then
        update public.domande set eliminato_il = now() where id = any(v_ids) and eliminato_il is null;
      else
        delete from public.domande where id = any(v_ids) and id <> p_id;
        delete from public.domande where id = p_id;
      end if;
    end if;
    return jsonb_build_object('risposte', v_risposte + v_extra, 'domande_dipendenti', v_dip, 'conservata', v_conserva);

  elsif p_tipo in ('corso', 'materia') then
    if p_tipo = 'corso' then
      if not exists (select 1 from public.corsi_di_laurea where id = p_id and eliminato_il is null) then
        raise exception 'Corso non trovato';
      end if;
      select coalesce(array_agg(id), '{}') into v_mc from public.materie_corso where corso_id = p_id;
      v_ins := '{}';
    else
      if not exists (select 1 from public.materie where id = p_id and eliminato_il is null) then
        raise exception 'Materia non trovata';
      end if;
      select coalesce(array_agg(id), '{}') into v_mc from public.materie_corso where materia_id = p_id;
      select coalesce(array_agg(id), '{}') into v_ins from public.insegnamenti where materia_id = p_id;
    end if;
    select coalesce(array_agg(id), '{}') into v_comp from public.compilazioni where materia_corso_id = any(v_mc);
    if exists (select 1 from public.compilazioni c join public.edizioni e on e.id = c.edizione_id
               where e.aperta and c.id = any(v_comp)) then
      raise exception 'L''edizione aperta ha gia compilazioni che la riguardano: chiudila prima di eliminare';
    end if;
    select count(*) into v_risposte from public.risposte where compilazione_id = any(v_comp);
    v_conserva := cardinality(v_comp) > 0;
    if p_esegui then
      if v_conserva then
        if p_tipo = 'corso' then
          update public.corsi_di_laurea set attivo = false, eliminato_il = now() where id = p_id;
        else
          update public.materie set attiva = false, eliminato_il = now() where id = p_id;
        end if;
      else
        delete from public.partecipazioni where materia_corso_id = any(v_mc);
        delete from public.insegnamenti where id = any(v_ins);
        delete from public.materie_corso where id = any(v_mc);
        if p_tipo = 'corso' then
          delete from public.corsi_di_laurea where id = p_id;
        else
          delete from public.materie where id = p_id;
        end if;
      end if;
    end if;
    return jsonb_build_object(
      case when p_tipo = 'corso' then 'materie_collegate' else 'corsi_collegati' end, cardinality(v_mc),
      'docenti_collegati', cardinality(v_ins), 'compilazioni', cardinality(v_comp), 'risposte', v_risposte,
      'conservata', v_conserva);

  elsif p_tipo = 'docente' then
    if not exists (select 1 from public.docenti where id = p_id and eliminato_il is null) then
      raise exception 'Docente non trovato';
    end if;
    select coalesce(array_agg(id), '{}') into v_ins from public.insegnamenti where docente_id = p_id;
    select coalesce(array_agg(x.compilazione_id), '{}') into v_comp from (
      select compilazione_id from public.risposte where insegnamento_id = any(v_ins)
      union
      select compilazione_id from public.blocchi_saltati where insegnamento_id = any(v_ins)) x;
    if exists (select 1 from public.compilazioni c join public.edizioni e on e.id = c.edizione_id
               where e.aperta and c.id = any(v_comp)) then
      raise exception 'L''edizione aperta ha gia risposte su questo docente: chiudila prima di eliminarlo';
    end if;
    select count(*) into v_risposte from public.risposte where insegnamento_id = any(v_ins);
    v_conserva := cardinality(v_comp) > 0;
    if p_esegui then
      if v_conserva then
        update public.docenti set attivo = false, eliminato_il = now() where id = p_id;
      else
        delete from public.insegnamenti where id = any(v_ins);
        delete from public.docenti where id = p_id;
      end if;
    end if;
    return jsonb_build_object('materie_collegate', cardinality(v_ins), 'risposte', v_risposte, 'conservata', v_conserva);

  elsif p_tipo = 'edizione' then
    if not exists (select 1 from public.edizioni where id = p_id) then raise exception 'Edizione non trovata'; end if;
    if exists (select 1 from public.edizioni where id = p_id and aperta) then
      raise exception 'Chiudi prima l''edizione: un''edizione aperta non si elimina';
    end if;
    select coalesce(array_agg(id), '{}') into v_comp from public.compilazioni where edizione_id = p_id;
    select count(*) into v_risposte from public.risposte where compilazione_id = any(v_comp);
    select count(*) into v_extra from public.risposte_extra where edizione_id = p_id;
    if p_esegui then
      delete from public.risposte_extra where edizione_id = p_id;
      delete from public.partecipazioni_extra where edizione_id = p_id;
      delete from public.partecipazioni where edizione_id = p_id;
      delete from public.compilazioni where id = any(v_comp);
      delete from public.edizioni where id = p_id;
      perform private.pulisci_eliminati();
    end if;
    return jsonb_build_object('compilazioni', cardinality(v_comp), 'risposte', v_risposte + v_extra);

  else
    raise exception 'Tipo non valido';
  end if;
end $$;
revoke all on function public.elimina_voce(text, uuid, boolean) from public, anon;
grant execute on function public.elimina_voce(text, uuid, boolean) to authenticated;

commit;
