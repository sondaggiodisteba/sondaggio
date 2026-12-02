-- Le 64 domande del DiSTeBA, come BOZZE: gli studenti non le vedono finché non si attivano.
-- Da eseguire UNA volta nell'SQL Editor di Supabase. Non tocca le domande e i dati che ci sono già.
-- Prima di finire prova ad attivarle tutte (e annulla la prova): se una condizione non torna, non carica niente.

begin;

do $carica$
declare
  v_id uuid;
  v_ids uuid[] := '{}';
  d2 uuid;
  d2_o1 uuid;
  d2_o2 uuid;
  d2_o3 uuid;
  d5 uuid;
  d7 uuid;
  d10 uuid;
  d10_o1 uuid;
  d10_o2 uuid;
  d10_o3 uuid;
  d10_o4 uuid;
  d10_o5 uuid;
  d24 uuid;
  d24_o1 uuid;
  d24_o2 uuid;
  d27 uuid;
  d29 uuid;
  d29_o1 uuid;
  d29_o2 uuid;
  d29_o3 uuid;
  d36 uuid;
  d36_o1 uuid;
  d36_o2 uuid;
  d36_o3 uuid;
  d38 uuid;
  d38_o1 uuid;
  d38_o2 uuid;
  d38_o3 uuid;
  d38_o4 uuid;
  d42 uuid;
  d49 uuid;
  d51 uuid;
  d55 uuid;
  d55_o1 uuid;
  d55_o2 uuid;
  d58 uuid;
  d58_o1 uuid;
  d58_o2 uuid;
  d62 uuid;
  d62_o1 uuid;
  d62_o2 uuid;
  b_materia int;
  b_docente int;
  b_extra int;
begin
  if exists (select 1 from public.domande where testo = 'Che percentuale di lezioni hai seguito?' and eliminato_il is null) then
    raise exception 'Le domande risultano gia caricate';
  end if;

  select coalesce(max(ordine), 0) into b_materia from public.domande where categoria = 'generica';
  select coalesce(max(ordine), 0) into b_docente from public.domande where categoria = 'generica_docente';
  select coalesce(max(ordine), 0) into b_extra from public.domande where categoria = 'extra';

  -- 1
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Che percentuale di lezioni hai seguito?', 'generica', 'Frequenza', 'scelta_singola', null, null, null, null,
            true, false, b_materia + 10, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Quasi tutte (oltre 75%)', 1);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Più della metà (50–75%)', 2);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Meno della metà (sotto 50%)', 3);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Non frequentante', 4);

  -- 2
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Il docente mette a disposizione materiale proprio (slide, dispense, esercizi)?', 'generica', 'Materiale didattico e programmi', 'scelta_singola', null, null, null, null,
            true, false, b_materia + 20, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d2 := v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì, completo', 1) returning id into d2_o1;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì, ma parziale', 2) returning id into d2_o2;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'No', 3) returning id into d2_o3;

  -- 3
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Il materiale è stato caricato per tempo, permettendoti uno studio adeguato?', 'generica', 'Materiale didattico e programmi', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_materia + 30, d2, array[d2_o1, d2_o2], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 4
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Il materiale basta per preparare e superare l’esame senza acquistare testi costosi o cercare appunti esterni?', 'generica', 'Materiale didattico e programmi', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_materia + 40, d2, array[d2_o1, d2_o2], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 5
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('I testi consigliati nel programma d’esame sono reperibili e in numero adeguato nella Biblioteca del plesso B? (salta se non li hai mai cercati)', 'generica', 'Materiale didattico e programmi', 'scala', 1, 5, 'Per niente', 'Del tutto',
            false, false, b_materia + 50, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d5 := v_id;

  -- 6
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Quali testi mancano o non bastano nella Biblioteca del plesso B?', 'generica', 'Materiale didattico e programmi', 'testo', null, null, null, null,
            false, false, b_materia + 60, d5, '{}', array[1, 2]::smallint[])
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 7
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Gli argomenti svolti a lezione sono coerenti con il Syllabus pubblicato sul portale?', 'generica', 'Materiale didattico e programmi', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_materia + 70, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d7 := v_id;

  -- 8
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('In cosa divergono programma pubblicato e lezioni svolte?', 'generica', 'Materiale didattico e programmi', 'testo', null, null, null, null,
            false, false, b_materia + 80, d7, '{}', array[1, 2]::smallint[])
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 9
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Il carico di studio richiesto è proporzionato ai CFU dell’insegnamento?', 'generica', 'Materiale didattico e programmi', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_materia + 90, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 10
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Quante volte hai sostenuto questo esame?', 'generica', 'Prove d’esame e valutazione', 'scelta_singola', null, null, null, null,
            true, false, b_materia + 100, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d10 := v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Non ancora', 1) returning id into d10_o1;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, '1', 2) returning id into d10_o2;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, '2', 3) returning id into d10_o3;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, '3', 4) returning id into d10_o4;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, '4 o più', 5) returning id into d10_o5;

  -- 11
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Prima dell’esame, modalità e criteri di valutazione erano chiari?', 'generica', 'Prove d’esame e valutazione', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_materia + 110, d10, array[d10_o2, d10_o3, d10_o4, d10_o5], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 12
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Le domande d’esame erano coerenti con gli argomenti trattati a lezione e nel materiale fornito?', 'generica', 'Prove d’esame e valutazione', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_materia + 120, d10, array[d10_o2, d10_o3, d10_o4, d10_o5], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 13
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Durante la prova il clima è stato sereno e rispettoso?', 'generica', 'Prove d’esame e valutazione', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_materia + 130, d10, array[d10_o2, d10_o3, d10_o4, d10_o5], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 14
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('La privacy è stata tutelata nella comunicazione dei voti?', 'generica', 'Prove d’esame e valutazione', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_materia + 140, d10, array[d10_o2, d10_o3, d10_o4, d10_o5], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 15
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Un esame non superato è stato registrato come «assente» invece di «respinto/insufficiente»?', 'generica', 'Prove d’esame e valutazione', 'scelta_singola', null, null, null, null,
            true, false, b_materia + 150, d10, array[d10_o2, d10_o3, d10_o4, d10_o5], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì', 1);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'No', 2);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Non lo so', 3);

  -- 16
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('I risultati delle prove scritte vengono pubblicati in tempi ragionevoli?', 'generica', 'Prove d’esame e valutazione', 'scala', 1, 5, 'Per niente', 'Del tutto',
            false, false, b_materia + 160, d10, array[d10_o2, d10_o3, d10_o4, d10_o5], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 17
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('È possibile visionare il compito corretto?', 'generica', 'Prove d’esame e valutazione', 'scala', 1, 5, 'Per niente', 'Del tutto',
            false, false, b_materia + 170, d10, array[d10_o2, d10_o3, d10_o4, d10_o5], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 18
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Hai proposte o segnalazioni su questo insegnamento o sulle sue modalità d’esame?', 'generica', 'Prove d’esame e valutazione', 'testo', null, null, null, null,
            false, false, b_materia + 180, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 19
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Il docente espone gli argomenti in modo chiaro?', 'generica_docente', 'Didattica e rapporto con il docente', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_docente + 10, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 20
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Il docente stimola l’interesse per la materia?', 'generica_docente', 'Didattica e rapporto con il docente', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_docente + 20, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 21
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Il docente è reperibile per chiarimenti (ricevimento, email)?', 'generica_docente', 'Didattica e rapporto con il docente', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_docente + 30, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 22
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Il docente avvisa per tempo in caso di cambi di orario o aula?', 'generica_docente', 'Didattica e rapporto con il docente', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_docente + 40, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 23
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Se hai esigenze particolari (DSA, disabilità, studente lavoratore), il docente è venuto incontro alle tue esigenze didattiche?', 'generica_docente', 'Didattica e rapporto con il docente', 'scelta_singola', null, null, null, null,
            false, false, b_docente + 50, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì', 1);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'In parte', 2);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'No', 3);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Non mi riguarda', 4);

  -- 24
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Hai assistito o subìto comportamenti irrispettosi, denigratori o poco professionali da parte del docente?', 'generica_docente', 'Didattica e rapporto con il docente', 'scelta_singola', null, null, null, null,
            true, false, b_docente + 60, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d24 := v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì', 1) returning id into d24_o1;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'No', 2) returning id into d24_o2;

  -- 25
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Vuoi descrivere l’episodio? (senza nominare altri studenti)', 'generica_docente', 'Didattica e rapporto con il docente', 'testo', null, null, null, null,
            false, false, b_docente + 70, d24, array[d24_o1], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 26
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('In generale, quanto ritieni utili laboratori e attività pratiche del tuo corso per acquisire reali competenze pratiche?', 'extra', 'Laboratori, attività pratiche e tutoraggi', 'scala', 1, 5, 'Per niente', 'Moltissimo',
            true, false, b_extra + 10, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 27
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Spazi, attrezzature, materiali e strumenti dei laboratori sono disponibili e funzionanti in rapporto al numero di studenti?', 'extra', 'Laboratori, attività pratiche e tutoraggi', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_extra + 20, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d27 := v_id;

  -- 28
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Quali carenze di spazi, materiali o attrezzature vuoi segnalare?', 'extra', 'Laboratori, attività pratiche e tutoraggi', 'testo', null, null, null, null,
            false, false, b_extra + 30, d27, '{}', array[1, 2]::smallint[])
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 29
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('I docenti rispettano il monte ore previsto da manifesto per laboratori e attività pratiche (es. 10 ore = 1 CFU)?', 'extra', 'Laboratori, attività pratiche e tutoraggi', 'scelta_singola', null, null, null, null,
            true, false, b_extra + 40, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d29 := v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì, tutti', 1) returning id into d29_o1;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Solo alcuni', 2) returning id into d29_o2;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'No', 3) returning id into d29_o3;

  -- 30
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('In quali insegnamenti non viene rispettato il monte ore?', 'extra', 'Laboratori, attività pratiche e tutoraggi', 'testo', null, null, null, null,
            false, false, b_extra + 50, d29, array[d29_o2, d29_o3], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 31
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('L’esperienza di laboratorio ti ha permesso di acquisire autonomia operativa?', 'extra', 'Laboratori, attività pratiche e tutoraggi', 'scala', 1, 5, 'Per niente', 'Del tutto',
            false, false, b_extra + 60, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 32
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Per gli insegnamenti più complessi del tuo corso sono attivi servizi di tutoraggio utili?', 'extra', 'Laboratori, attività pratiche e tutoraggi', 'scelta_singola', null, null, null, null,
            true, false, b_extra + 70, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì, li ho seguiti e sono utili', 1);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì, ma poco utili', 2);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'No, ma servirebbero', 3);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Non ne sento il bisogno', 4);

  -- 33
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Quali tre aspetti miglioreresti e quali tecniche o competenze pratiche vorresti imparare che oggi mancano?', 'extra', 'Laboratori, attività pratiche e tutoraggi', 'testo', null, null, null, null,
            false, false, b_extra + 80, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 34
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Il numero di appelli d’esame a disposizione durante l’anno è adeguato?', 'extra', 'Organizzazione del corso di laurea e appelli', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_extra + 90, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 35
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Quanto reputi utili gli appelli straordinari di ottobre e novembre aperti a tutti gli studenti?', 'extra', 'Organizzazione del corso di laurea e appelli', 'scala', 1, 5, 'Per niente utili', 'Molto utili',
            true, false, b_extra + 100, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 36
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('In quegli appelli alcuni docenti adottano criteri più severi?', 'extra', 'Organizzazione del corso di laurea e appelli', 'scelta_singola', null, null, null, null,
            true, false, b_extra + 110, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d36 := v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì', 1) returning id into d36_o1;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'No', 2) returning id into d36_o2;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Non ho sostenuto esami in quegli appelli', 3) returning id into d36_o3;

  -- 37
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('In quali insegnamenti e qual è stata la tua esperienza?', 'extra', 'Organizzazione del corso di laurea e appelli', 'testo', null, null, null, null,
            false, false, b_extra + 120, d36, array[d36_o1], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 38
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Che corso di laurea frequenti?', 'extra', 'Organizzazione del corso di laurea e appelli', 'scelta_singola', null, null, null, null,
            true, false, b_extra + 130, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d38 := v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Triennale', 1) returning id into d38_o1;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Magistrale con curricula', 2) returning id into d38_o2;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Magistrale senza curricula', 3) returning id into d38_o3;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Ciclo unico', 4) returning id into d38_o4;

  -- 39
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('L’attuale suddivisione in curricula è equilibrata e rispondente alle tue aspettative formative?', 'extra', 'Organizzazione del corso di laurea e appelli', 'scala', 1, 5, 'Per niente', 'Del tutto',
            true, false, b_extra + 140, d38, array[d38_o2], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 40
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Se la valuti poco, come riorganizzeresti i curricula?', 'extra', 'Organizzazione del corso di laurea e appelli', 'testo', null, null, null, null,
            false, false, b_extra + 150, d38, array[d38_o2], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 41
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Se hai avuto rallentamenti nel tuo percorso di studi, quali sono state le cause principali?', 'extra', 'Organizzazione del corso di laurea e appelli', 'scelta_multipla', null, null, null, null,
            false, false, b_extra + 160, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Esami «scoglio» con alto tasso di bocciatura', 1);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sovrapposizione di lezioni o esami', 2);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Difficoltà nel reperire materiale o laboratori', 3);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Motivi lavorativi o personali', 4);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Altro', 5);

  -- 42
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Come valuti l’adeguatezza delle aule (capienza, acustica, climatizzazione, prese elettriche, attrezzature multimediali)?', 'extra', 'Spazi e infrastrutture', 'scala', 1, 5, 'Molto male', 'Molto bene',
            true, false, b_extra + 170, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d42 := v_id;

  -- 43
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Cosa vuoi segnalare sulle aule?', 'extra', 'Spazi e infrastrutture', 'testo', null, null, null, null,
            false, false, b_extra + 180, d42, '{}', array[1, 2]::smallint[])
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 44
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Come valuti gli spazi studio e gli spazi comuni disponibili?', 'extra', 'Spazi e infrastrutture', 'scala', 1, 5, 'Molto male', 'Molto bene',
            true, false, b_extra + 190, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 45
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Reputi necessario incrementare il numero di postazioni studio?', 'extra', 'Spazi e infrastrutture', 'scala', 1, 5, 'Per niente', 'Assolutamente sì',
            true, false, b_extra + 200, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 46
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Come valuti le postazioni informatiche a disposizione degli studenti?', 'extra', 'Spazi e infrastrutture', 'scala', 1, 5, 'Molto male', 'Molto bene',
            true, false, b_extra + 210, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 47
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Quanto incide la riapertura del bar di Economia sulla vivibilità del polo? (salta se non lo frequenti)', 'extra', 'Spazi e infrastrutture', 'scala', 1, 5, 'Per niente', 'Molto, in positivo',
            false, false, b_extra + 220, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 48
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Hai suggerimenti per migliorare aule, spazi studio, aree ristoro e strutture del polo?', 'extra', 'Spazi e infrastrutture', 'testo', null, null, null, null,
            false, false, b_extra + 230, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 49
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Come valuti efficienza e chiarezza della Segreteria Didattica di Dipartimento (piani di studio, orari, informazioni sui corsi)?', 'extra', 'Segreterie e Biblioteca', 'scala', 1, 5, 'Molto male', 'Molto bene',
            true, false, b_extra + 240, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d49 := v_id;

  -- 50
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Quali criticità vuoi segnalare sulla Segreteria Didattica?', 'extra', 'Segreterie e Biblioteca', 'testo', null, null, null, null,
            false, false, b_extra + 250, d49, '{}', array[1, 2]::smallint[])
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 51
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Come valuti i servizi della Segreteria Studenti (tasse, carriere, tempi di risposta di ticket e sportello)?', 'extra', 'Segreterie e Biblioteca', 'scala', 1, 5, 'Molto male', 'Molto bene',
            true, false, b_extra + 260, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d51 := v_id;

  -- 52
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Quali criticità vuoi segnalare sulla Segreteria Studenti?', 'extra', 'Segreterie e Biblioteca', 'testo', null, null, null, null,
            false, false, b_extra + 270, d51, '{}', array[1, 2]::smallint[])
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 53
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Come valuti la Biblioteca del plesso B dopo la riqualificazione (spazi, disponibilità dei testi consigliati, comfort)?', 'extra', 'Segreterie e Biblioteca', 'scala', 1, 5, 'Molto male', 'Molto bene',
            true, false, b_extra + 280, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 54
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Come valuti la disponibilità e il supporto del personale della Biblioteca del plesso B?', 'extra', 'Segreterie e Biblioteca', 'scala', 1, 5, 'Molto male', 'Molto bene',
            true, false, b_extra + 290, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 55
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Gli attuali orari di apertura della Biblioteca del plesso B sono adeguati ai tuoi ritmi di studio?', 'extra', 'Segreterie e Biblioteca', 'scelta_singola', null, null, null, null,
            true, false, b_extra + 300, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d55 := v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì', 1) returning id into d55_o1;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'No', 2) returning id into d55_o2;

  -- 56
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Quale fascia oraria preferiresti per la Biblioteca del plesso B?', 'extra', 'Segreterie e Biblioteca', 'scelta_singola', null, null, null, null,
            true, false, b_extra + 310, d55, array[d55_o2], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, '8:00–17:00', 1);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, '8:00–18:00', 2);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, '7:00–18:00', 3);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Apertura anche il sabato mattina', 4);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Altro', 5);

  -- 57
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Hai suggerimenti per migliorare Segreteria Didattica, Segreteria Studenti e la Biblioteca del plesso B?', 'extra', 'Segreterie e Biblioteca', 'testo', null, null, null, null,
            false, false, b_extra + 320, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 58
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Hai mai partecipato (o fatto domanda) a un programma di mobilità internazionale (Erasmus+ studio o traineeship)?', 'extra', 'Internazionalizzazione e post-laurea', 'scelta_singola', null, null, null, null,
            true, false, b_extra + 330, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d58 := v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì', 1) returning id into d58_o1;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'No', 2) returning id into d58_o2;

  -- 59
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Qual è stato il motivo principale?', 'extra', 'Internazionalizzazione e post-laurea', 'scelta_singola', null, null, null, null,
            true, false, b_extra + 340, d58, array[d58_o2], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Scarsa informazione sui bandi', 1);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Timore di rallentare gli esami o problemi con i CFU', 2);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Costi e borse insufficienti', 3);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Requisiti linguistici', 4);
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Nessun interesse', 5);

  -- 60
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Come miglioreresti il supporto e l’offerta Erasmus?', 'extra', 'Internazionalizzazione e post-laurea', 'testo', null, null, null, null,
            false, false, b_extra + 350, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 61
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Quali corsi di Laurea Magistrale vorresti venissero attivati?', 'extra', 'Internazionalizzazione e post-laurea', 'testo', null, null, null, null,
            false, false, b_extra + 360, d38, array[d38_o1], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 62
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Saresti interessato a Master di I o II livello?', 'extra', 'Internazionalizzazione e post-laurea', 'scelta_singola', null, null, null, null,
            true, false, b_extra + 370, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;
  d62 := v_id;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'Sì', 1) returning id into d62_o1;
  insert into public.opzioni_risposta(domanda_id, testo, ordine) values (v_id, 'No', 2) returning id into d62_o2;

  -- 63
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Su quali tematiche o ambiti professionali vorresti fossero incentrati?', 'extra', 'Internazionalizzazione e post-laurea', 'testo', null, null, null, null,
            false, false, b_extra + 380, d62, array[d62_o1], '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  -- 64
  insert into public.domande(testo, categoria, gruppo, tipo_risposta, scala_min, scala_max, etichetta_min, etichetta_max,
                             obbligatoria, attiva, ordine, mostra_se_domanda_id, mostra_se_opzioni, mostra_se_valori)
    values ('Hai altre segnalazioni o proposte concrete da portare all’attenzione dei Consigli Didattici e della Commissione Paritetica (CPDS) per migliorare la qualità del tuo corso di laurea?', 'extra', 'Proposte finali', 'testo', null, null, null, null,
            false, false, b_extra + 390, null, '{}', '{}')
    returning id into v_id;
  v_ids := v_ids || v_id;

  if cardinality(v_ids) <> 64 then raise exception 'Caricate % domande invece di 64', cardinality(v_ids); end if;

  -- Prova di attivazione, annullata subito: prima quelle da cui altre dipendono
  begin
    update public.domande set attiva = true where id = any(v_ids) and mostra_se_domanda_id is null;
    update public.domande set attiva = true where id = any(v_ids) and mostra_se_domanda_id is not null;
    raise exception 'prova superata';
  exception when others then
    if sqlerrm <> 'prova superata' then raise; end if;
  end;
end
$carica$;

commit;

select categoria, count(*) as bozze from public.domande where not attiva and eliminato_il is null group by categoria order by categoria;
