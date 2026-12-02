-- Prova della modifica 033. Crea dati finti, controlla e ANNULLA tutto (il «rollback» in fondo):
-- non cambia nulla, nemmeno un'edizione aperta. Se va tutto bene il risultato è «Tutte le prove superate».

begin;

update public.domande set attiva = false where mostra_se_domanda_id is not null and attiva;
update public.domande set attiva = false where attiva;
update public.edizioni set aperta = false where aperta;

do $prova$
declare
  v_admin uuid; v_dip uuid; v_corso uuid; v_materia uuid; v_mc uuid; v_docente uuid; v_ins uuid; v_ed uuid;
  q_materia uuid; q_docente uuid; q_inutile uuid; v_nuovo uuid;
  n bigint;
begin
  -- «Elimina» è riservato agli admin: per la prova ci si presenta come il primo
  select user_id into v_admin from public.admin_utenti where ruolo = 'admin' limit 1;
  perform set_config('request.jwt.claims', json_build_object('sub', v_admin, 'role', 'authenticated')::text, true);

  select id into v_dip from public.dipartimenti limit 1;
  insert into public.corsi_di_laurea(dipartimento_id, nome, tipo, durata_anni)
    values (v_dip, 'PROVA corso 033', 'triennale', 3) returning id into v_corso;
  insert into public.materie(nome) values ('PROVA materia 033') returning id into v_materia;
  insert into public.materie_corso(materia_id, corso_id, anno) values (v_materia, v_corso, 1) returning id into v_mc;
  insert into public.docenti(nome, cognome) values ('PROVA', 'DOCENTE 033') returning id into v_docente;
  insert into public.insegnamenti(materia_id, docente_id) values (v_materia, v_docente) returning id into v_ins;
  insert into public.edizioni(nome, anno_accademico, aperta) values ('PROVA edizione 033', '2026/27', true)
    returning id into v_ed;
  insert into public.domande(testo, categoria, tipo_risposta, scala_min, scala_max, obbligatoria, attiva, ordine)
    values ('PROVA materia', 'generica', 'scala', 1, 5, true, true, 10) returning id into q_materia;
  insert into public.domande(testo, categoria, tipo_risposta, scala_min, scala_max, obbligatoria, attiva, ordine)
    values ('PROVA docente', 'generica_docente', 'scala', 1, 5, true, true, 10) returning id into q_docente;
  insert into public.domande(testo, categoria, tipo_risposta, scala_min, scala_max, obbligatoria, attiva, ordine)
    values ('PROVA senza risposte', 'generica', 'scala', 1, 5, false, false, 20) returning id into q_inutile;

  perform public.invia_compilazioni(v_ed, false, jsonb_build_array(jsonb_build_object('materia_corso_id', v_mc,
    'risposte', jsonb_build_array(
      jsonb_build_object('domanda_id', q_materia, 'valore_numero', 4),
      jsonb_build_object('domanda_id', q_docente, 'insegnamento_id', v_ins, 'valore_numero', 3)))), 1::smallint);

  -- 1. A edizione aperta non si elimina ciò che ha già risposte
  begin
    perform public.elimina_voce('domanda', q_materia, true);
    raise exception 'PROVA 1 fallita';
  exception when others then
    if sqlerrm not like '%edizione aperta%' then raise; end if;
  end;
  begin
    perform public.elimina_voce('docente', v_docente, true);
    raise exception 'PROVA 2 fallita';
  exception when others then
    if sqlerrm not like '%edizione aperta%' then raise; end if;
  end;

  -- 3. Una voce senza dati si cancella davvero
  perform public.elimina_voce('domanda', q_inutile, true);
  if exists (select 1 from public.domande where id = q_inutile) then raise exception 'PROVA 3 fallita'; end if;

  -- 4. A edizione chiusa le voci spariscono ma i dati restano
  update public.edizioni set aperta = false where id = v_ed;
  perform public.elimina_voce('domanda', q_materia, true);
  perform public.elimina_voce('domanda', q_docente, true);
  perform public.elimina_voce('docente', v_docente, true);
  perform public.elimina_voce('materia', v_materia, true);
  perform public.elimina_voce('corso', v_corso, true);
  select count(*) into n from public.risposte where domanda_id in (q_materia, q_docente);
  if n <> 2 then raise exception 'PROVA 4 fallita: risposte rimaste %', n; end if;
  if (select count(*) from public.domande where id in (q_materia, q_docente) and eliminato_il is not null and not attiva) <> 2
     or not exists (select 1 from public.docenti where id = v_docente and eliminato_il is not null)
     or not exists (select 1 from public.materie where id = v_materia and eliminato_il is not null)
     or not exists (select 1 from public.corsi_di_laurea where id = v_corso and eliminato_il is not null) then
    raise exception 'PROVA 5 fallita: le voci con dati andavano conservate';
  end if;
  select coalesce(sum(s.n), 0) into n from public.stat_risposte(v_ed) s;
  if n <> 2 then raise exception 'PROVA 6 fallita: le statistiche contano % risposte', n; end if;

  -- 7. Non tornano attive; il nome del corso si può riusare
  begin
    update public.domande set attiva = true where id = q_materia;
    raise exception 'PROVA 7 fallita';
  exception when check_violation then null;
  end;
  insert into public.corsi_di_laurea(dipartimento_id, nome, tipo, durata_anni)
    values (v_dip, 'PROVA corso 033', 'triennale', 3) returning id into v_nuovo;

  -- 8. Eliminando l'edizione se ne vanno anche le voci conservate
  perform public.elimina_voce('edizione', v_ed, true);
  if exists (select 1 from public.domande where id in (q_materia, q_docente))
     or exists (select 1 from public.docenti where id = v_docente)
     or exists (select 1 from public.materie where id = v_materia)
     or exists (select 1 from public.corsi_di_laurea where id = v_corso)
     or not exists (select 1 from public.corsi_di_laurea where id = v_nuovo) then
    raise exception 'PROVA 8 fallita';
  end if;
end
$prova$;

rollback;

select 'Tutte le prove superate' as esito;
