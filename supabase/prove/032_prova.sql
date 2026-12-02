-- Prova della modifica 032. Si può eseguire quando si vuole: crea dati finti, controlla e ANNULLA tutto
-- (il «rollback» in fondo), quindi non cambia nulla, nemmeno un'edizione aperta.
-- Se va tutto bene il risultato è «Tutte le prove superate»; altrimenti compare l'errore.

begin;

-- Per la durata della prova non contano le domande e l'edizione vere
update public.domande set attiva = false where mostra_se_domanda_id is not null and attiva;
update public.domande set attiva = false where attiva;
update public.edizioni set aperta = false where aperta;

do $prova$
declare
  v_dip uuid; v_corso uuid; v_materia uuid; v_mc uuid; v_ed uuid;
  q_voto uuid; q_perche uuid; x_voto uuid; x_perche uuid; q_scelta uuid;
  materie_ok jsonb;
begin
  select id into v_dip from public.dipartimenti limit 1;
  insert into public.corsi_di_laurea(dipartimento_id, nome, tipo, durata_anni)
    values (v_dip, 'PROVA corso', 'triennale', 3) returning id into v_corso;
  insert into public.materie(nome) values ('PROVA materia') returning id into v_materia;
  insert into public.materie_corso(materia_id, corso_id, anno) values (v_materia, v_corso, 1) returning id into v_mc;
  insert into public.edizioni(nome, anno_accademico, aperta) values ('PROVA edizione', '2026/27', true)
    returning id into v_ed;

  insert into public.domande(testo, categoria, tipo_risposta, scala_min, scala_max, obbligatoria, attiva, ordine)
    values ('PROVA voto', 'generica', 'scala', 1, 5, true, true, 10) returning id into q_voto;
  insert into public.domande(testo, categoria, tipo_risposta, obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_valori)
    values ('PROVA perché', 'generica', 'testo', true, true, 20, q_voto, array[1, 2]::smallint[]) returning id into q_perche;
  insert into public.domande(testo, categoria, tipo_risposta, scala_min, scala_max, obbligatoria, attiva, ordine)
    values ('PROVA voto extra', 'extra', 'scala', 1, 5, true, true, 10) returning id into x_voto;
  insert into public.domande(testo, categoria, tipo_risposta, obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_valori)
    values ('PROVA perché extra', 'extra', 'testo', true, true, 20, x_voto, array[1, 2]::smallint[]) returning id into x_perche;

  -- Materie: voto basso senza spiegazione
  begin
    perform public.invia_compilazioni(v_ed, false, jsonb_build_array(jsonb_build_object('materia_corso_id', v_mc,
      'risposte', jsonb_build_array(jsonb_build_object('domanda_id', q_voto, 'valore_numero', 1)))), 1::smallint);
    raise exception 'PROVA 1: un voto basso senza la domanda collegata doveva essere rifiutato';
  exception when others then
    if sqlerrm not like 'Mancano%' then raise; end if;
  end;
  -- Materie: voto basso con spiegazione
  perform public.invia_compilazioni(v_ed, false, jsonb_build_array(jsonb_build_object('materia_corso_id', v_mc,
    'risposte', jsonb_build_array(jsonb_build_object('domanda_id', q_voto, 'valore_numero', 2),
                                  jsonb_build_object('domanda_id', q_perche, 'testo', 'perché sì')))), 1::smallint);
  -- Materie: voto alto, la domanda collegata non serve e non è ammessa
  materie_ok := jsonb_build_array(jsonb_build_object('materia_corso_id', v_mc,
    'risposte', jsonb_build_array(jsonb_build_object('domanda_id', q_voto, 'valore_numero', 5))));
  perform public.invia_compilazioni(v_ed, false, materie_ok, 1::smallint);
  begin
    perform public.invia_compilazioni(v_ed, false, jsonb_build_array(jsonb_build_object('materia_corso_id', v_mc,
      'risposte', jsonb_build_array(jsonb_build_object('domanda_id', q_voto, 'valore_numero', 5),
                                    jsonb_build_object('domanda_id', q_perche, 'testo', 'non prevista')))), 1::smallint);
    raise exception 'PROVA 2: una risposta non prevista doveva essere rifiutata';
  exception when others then
    if sqlerrm not like '%non e prevista%' then raise; end if;
  end;

  -- Extra: voto basso senza spiegazione
  begin
    perform public.invia_compilazioni_verificate(repeat('a', 64), v_ed, false, materie_ok, 1::smallint,
      jsonb_build_array(jsonb_build_object('domanda_id', x_voto, 'valore_numero', 1)));
    raise exception 'PROVA 3: nelle Extra un voto basso senza la domanda collegata doveva essere rifiutato';
  exception when others then
    if sqlerrm not like 'Mancano%' then raise; end if;
  end;
  begin
    perform public.invia_compilazioni_verificate(repeat('b', 64), v_ed, false, materie_ok, 1::smallint,
      jsonb_build_array(jsonb_build_object('domanda_id', x_voto, 'valore_numero', 4),
                        jsonb_build_object('domanda_id', x_perche, 'testo', 'non prevista')));
    raise exception 'PROVA 4: nelle Extra una risposta non prevista doveva essere rifiutata';
  exception when others then
    if sqlerrm not like '%non e prevista%' then raise; end if;
  end;
  perform public.invia_compilazioni_verificate(repeat('c', 64), v_ed, false, materie_ok, 1::smallint,
    jsonb_build_array(jsonb_build_object('domanda_id', x_voto, 'valore_numero', 1),
                      jsonb_build_object('domanda_id', x_perche, 'testo', 'perché sì')));
  perform public.invia_compilazioni_verificate(repeat('d', 64), v_ed, false, materie_ok, 1::smallint,
    jsonb_build_array(jsonb_build_object('domanda_id', x_voto, 'valore_numero', 3)));

  -- Condizioni sbagliate: voti fuori scala, voti su una domanda a scelta
  begin
    insert into public.domande(testo, categoria, tipo_risposta, obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_valori)
      values ('PROVA fuori scala', 'generica', 'testo', false, true, 30, q_voto, array[9]::smallint[]);
    raise exception 'PROVA 5: un voto fuori scala doveva essere rifiutato';
  exception when others then
    if sqlerrm not like '%fuori dalla scala%' then raise; end if;
  end;
  insert into public.domande(testo, categoria, tipo_risposta, obbligatoria, attiva, ordine)
    values ('PROVA scelta', 'generica', 'scelta_singola', false, false, 40) returning id into q_scelta;
  begin
    insert into public.domande(testo, categoria, tipo_risposta, obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_valori)
      values ('PROVA voti su scelta', 'generica', 'testo', false, false, 50, q_scelta, array[1]::smallint[]);
    raise exception 'PROVA 6: i voti su una domanda a scelta dovevano essere rifiutati';
  exception when others then
    if sqlerrm not like '%non corrisponde al tipo%' then raise; end if;
  end;
end
$prova$;

rollback;

select 'Tutte le prove superate' as esito;
