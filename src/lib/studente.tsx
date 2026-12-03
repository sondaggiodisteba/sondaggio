import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from 'react'
import { DOMINIO_STUDENTI, leggiToken, RITORNO } from './google'

type Accesso = { idToken: string; email: string; scadenza: number }

type Contesto = {
  accesso: Accesso | null
  // Perché l'ultimo accesso non è andato bene, altrimenti null
  problema: string | null
  esci: () => void
}

const StudenteContext = createContext<Contesto | null>(null)

// Controlla quello che Google ha rimandato al ritorno nella pagina
function accessoIniziale(): { accesso: Accesso | null; problema: string | null } {
  // Solo in sviluppo: aprendo l'indirizzo con ?anteprima si salta l'accesso, per vedere le schermate.
  // In produzione questa condizione è sempre falsa e il codice viene tolto dalla versione pubblicata.
  if (import.meta.env.DEV && window.location.search.includes('anteprima')) {
    return {
      accesso: { idToken: 'anteprima', email: 'anteprima@studenti.unisalento.it', scadenza: Date.now() + 36e5 },
      problema: null,
    }
  }
  if (!RITORNO.idToken) return { accesso: null, problema: RITORNO.problema ?? null }
  const dati = leggiToken(RITORNO.idToken)
  if (!dati) return { accesso: null, problema: "L'accesso non è andato a buon fine. Riprova." }
  if (!dati.email.endsWith(`@${DOMINIO_STUDENTI}`)) {
    return { accesso: null, problema: `Serve un account @${DOMINIO_STUDENTI}. Scegli quello dell'università.` }
  }
  return { accesso: { idToken: RITORNO.idToken, ...dati }, problema: null }
}

// L'accesso dello studente sta solo in memoria: ricaricando la pagina si torna a fare l'accesso,
// mentre la bozza delle risposte resta sul dispositivo.
export function StudenteProvider({ children }: { children: ReactNode }) {
  const [stato, setStato] = useState(accessoIniziale)

  const esci = useCallback(() => {
    // Chi esce non deve rientrare da solo con la risposta di Google arrivata all'apertura della pagina
    delete RITORNO.idToken
    delete RITORNO.problema
    setStato({ accesso: null, problema: null })
  }, [])

  const valore = useMemo(() => ({ ...stato, esci }), [stato, esci])
  return <StudenteContext.Provider value={valore}>{children}</StudenteContext.Provider>
}

export function useStudente() {
  const contesto = useContext(StudenteContext)
  if (!contesto) throw new Error('useStudente va usato dentro StudenteProvider')
  return contesto
}

// Vero se l'accesso c'è e non è scaduto (la prova di Google dura circa un'ora)
export function accessoValido(accesso: Accesso | null) {
  return accesso !== null && accesso.scadenza > Date.now()
}
