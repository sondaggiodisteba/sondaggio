import { useState } from 'react'
import AvvisoDocenteEsistente from '../../../components/AvvisoDocenteEsistente'
import AvvisoVoce from '../../../components/AvvisoVoce'
import PulsanteElimina from '../../../components/PulsanteElimina'
import {
  ANELLO_APERTO,
  Avviso,
  Azioni,
  Campo,
  Input,
  Pulsante,
  StatoPill,
  TestataSezione,
  useAlApertura,
} from '../../../components/ui'
import type { Tables } from '../../../lib/database.types'
import { messaggioErrore } from '../../../lib/errori'
import { chiaveNome, trovaUguale } from '../../../lib/nomi'
import { supabase } from '../../../lib/supabase'
import { useAvvisoVoce } from '../../../lib/useAvvisoVoce'
import { useElenco } from '../../../lib/useElenco'

type Docente = Tables<'docenti'> & { insegnamenti: { materie: { eliminato_il: string | null } | null }[] }

// In quante materie insegna, senza contare quelle eliminate
const quanteMaterie = (d: Docente) => d.insegnamenti.filter((i) => !i.materie?.eliminato_il).length

export default function Docenti() {
  const { righe, errore, ricarica } = useElenco<Docente>(
    () =>
      supabase
        .from('docenti')
        .select('*, insegnamenti(materie(eliminato_il))')
        .is('eliminato_il', null)
        .order('cognome')
        .order('nome'),
    'docenti',
  )
  const [modifica, setModifica] = useState<Docente | 'nuovo' | null>(null)
  const [cerca, setCerca] = useState('')
  const { segnala, togli, testoDi } = useAvvisoVoce()

  async function cambiaStato(d: Docente) {
    const n = quanteMaterie(d)
    if (d.attivo && n > 0) {
      const ok = window.confirm(
        `Il docente è collegato a ${n} materie. Disattivandolo non comparirà più agli studenti. Continuare?`,
      )
      if (!ok) return
    }
    const { error } = await supabase.from('docenti').update({ attivo: !d.attivo }).eq('id', d.id)
    segnala(d.id, error ? messaggioErrore(error) : null)
    ricarica()
  }

  const filtrati = (righe ?? []).filter((d) =>
    `${d.cognome} ${d.nome}`.toLowerCase().includes(cerca.trim().toLowerCase()),
  )

  return (
    <div className="space-y-4">
      <TestataSezione
        titolo="Docenti"
        aiuto="L'anagrafica dei docenti. Per assegnarli a una materia vai in «Materie»."
      >
        <Pulsante variante="primario" onClick={() => setModifica('nuovo')}>
          Nuovo docente
        </Pulsante>
      </TestataSezione>

      {errore && <Avviso>{errore}</Avviso>}

      {modifica && (
        <FormDocente
          docente={modifica === 'nuovo' ? null : modifica}
          onAnnulla={() => setModifica(null)}
          onSalvato={() => {
            setModifica(null)
            togli()
            ricarica()
          }}
        />
      )}

      <Input
        placeholder="Cerca per nome o cognome"
        value={cerca}
        onChange={(e) => setCerca(e.target.value)}
      />

      {righe === null ? (
        <p className="text-slate-500">Caricamento…</p>
      ) : filtrati.length === 0 ? (
        <Avviso tipo="info">
          {righe.length === 0 ? 'Nessun docente inserito.' : 'Nessun docente corrisponde alla ricerca.'}
        </Avviso>
      ) : (
        <ul className="divide-y divide-slate-200 rounded-xl border border-slate-200 bg-white">
          {filtrati.map((d) => (
            <li key={d.id} className="flex flex-wrap items-center gap-3 p-4">
              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2.5">
                  <p
                    className={`text-[17px] font-bold ${d.attivo ? '' : 'text-slate-400 line-through'}`}
                  >
                    {d.cognome} {d.nome}
                  </p>
                  <StatoPill attivo={d.attivo} />
                </div>
                <p className="text-sm text-slate-500">{quanteMaterie(d)}{' '}
                  {quanteMaterie(d) === 1 ? 'materia' : 'materie'}
                </p>
              </div>
              <Azioni>
                <Pulsante onClick={() => setModifica(d)}>Modifica</Pulsante>
                <Pulsante variante={d.attivo ? 'pericolo' : 'secondario'} onClick={() => cambiaStato(d)}>
                  {d.attivo ? 'Disattiva' : 'Riattiva'}
                </Pulsante>
                <PulsanteElimina
                  tipo="docente"
                  id={d.id}
                  nome={`${d.cognome} ${d.nome}`}
                  onEliminata={ricarica}
                  onMessaggio={(testo) => segnala(d.id, testo)}
                />
              </Azioni>
              <AvvisoVoce testo={testoDi(d.id)} />
            </li>
          ))}
        </ul>
      )}
    </div>
  )
}

function FormDocente({
  docente,
  onAnnulla,
  onSalvato,
}: {
  docente: Docente | null
  onAnnulla: () => void
  onSalvato: () => void
}) {
  const ref = useAlApertura<HTMLFormElement>()
  const [nome, setNome] = useState(docente?.nome ?? '')
  const [cognome, setCognome] = useState(docente?.cognome ?? '')
  const [errore, setErrore] = useState<string | null>(null)
  const [invio, setInvio] = useState(false)
  // Il nome scritto coincide con un docente già in memoria: si aspetta la scelta di chi compila
  const [simile, setSimile] = useState<{ cognome: string; nome: string; attivo: boolean } | null>(null)

  async function salva(forza: boolean) {
    setInvio(true)
    setErrore(null)
    const valori = { nome: nome.trim(), cognome: cognome.trim() }
    // Un nuovo docente (o un nome cambiato) uguale a uno già presente chiede conferma
    const cambiato = !docente || chiaveNome(docente) !== chiaveNome(valori)
    if (!forza && cambiato) {
      const { data } = await supabase.from('docenti').select('id, nome, cognome, attivo').is('eliminato_il', null)
      const uguale = trovaUguale(
        (data ?? []).filter((d) => d.id !== docente?.id),
        valori,
      )
      if (uguale) {
        setSimile(uguale)
        setInvio(false)
        return
      }
    }
    setSimile(null)
    const { error } = docente
      ? await supabase.from('docenti').update(valori).eq('id', docente.id)
      : await supabase.from('docenti').insert(valori)
    setInvio(false)
    if (error) setErrore(messaggioErrore(error))
    else onSalvato()
  }

  return (
    <form
      ref={ref}
      onSubmit={(e) => {
        e.preventDefault()
        void salva(false)
      }}
      className={`space-y-4 rounded-xl border border-slate-300 bg-white p-4 ${ANELLO_APERTO}`}
    >
      <h3 className="font-semibold">{docente ? 'Modifica docente' : 'Nuovo docente'}</h3>
      <div className="grid grid-cols-2 gap-4">
        <Campo etichetta="Nome">
          <Input
            required
            value={nome}
            onChange={(e) => {
              setNome(e.target.value)
              setSimile(null)
            }}
          />
        </Campo>
        <Campo etichetta="Cognome">
          <Input
            required
            value={cognome}
            onChange={(e) => {
              setCognome(e.target.value)
              setSimile(null)
            }}
          />
        </Campo>
      </div>
      {errore && <Avviso>{errore}</Avviso>}
      {simile && (
        <AvvisoDocenteEsistente
          docente={simile}
          onAggiungiComunque={() => void salva(true)}
          onAnnulla={onAnnulla}
        >
          <p>
            «Annulla» chiude questo modulo senza salvare: puoi poi usare il docente già presente dalla
            materia.
          </p>
        </AvvisoDocenteEsistente>
      )}
      <div className="flex gap-2">
        <Pulsante type="submit" variante="primario" disabled={invio || simile !== null}>
          {invio ? 'Salvataggio…' : 'Salva'}
        </Pulsante>
        <Pulsante variante="testo" onClick={onAnnulla}>
          Annulla
        </Pulsante>
      </div>
    </form>
  )
}
