// Accesso con Google nella stessa pagina: si va su Google e si torna al sondaggio, senza finestre a parte
// (su iPhone la finestra di Google restava bianca). Il browser riceve una prova d'identità (id_token) che
// resta solo in memoria e viene mandata alla funzione di verifica: non finisce nel database.

export const GOOGLE_CLIENT_ID = import.meta.env.VITE_GOOGLE_CLIENT_ID as string | undefined
export const DOMINIO_STUDENTI = 'studenti.unisalento.it'

// Quello che serve ricordare mentre si è su Google
const CHIAVE_ATTESA = 'sondaggio-accesso'
type Attesa = { stato: string; nonce: string; pagina: string }

const NON_RIUSCITO = "L'accesso non è andato a buon fine. Riprova."

// L'indirizzo a cui Google rimanda. Va elencato in Google Cloud tra gli «URI di reindirizzamento autorizzati».
function indirizzoRitorno() {
  return window.location.origin + window.location.pathname.replace(/index\.html$/, '')
}

function casuale() {
  return Array.from(crypto.getRandomValues(new Uint8Array(16)), (b) => b.toString(16).padStart(2, '0')).join('')
}

// Porta la pagina su Google. Restituisce un messaggio se non si può partire.
export function vaiSuGoogle(clientId: string): string | null {
  const attesa: Attesa = { stato: casuale(), nonce: casuale(), pagina: window.location.hash }
  try {
    sessionStorage.setItem(CHIAVE_ATTESA, JSON.stringify(attesa))
  } catch {
    return 'Il browser non permette di fare l’accesso. Prova fuori dalla navigazione privata.'
  }
  const parametri = new URLSearchParams({
    client_id: clientId,
    redirect_uri: indirizzoRitorno(),
    response_type: 'id_token',
    scope: 'openid email',
    state: attesa.stato,
    nonce: attesa.nonce,
    // Propone direttamente gli account dell'università
    hd: DOMINIO_STUDENTI,
    prompt: 'select_account',
  })
  window.location.assign(`https://accounts.google.com/o/oauth2/v2/auth?${parametri}`)
  return null
}

function leggiCorpo(token: string): Record<string, unknown> | null {
  try {
    const corpo = token.split('.')[1]
    const byte = Uint8Array.from(atob(corpo.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0))
    return JSON.parse(new TextDecoder().decode(byte))
  } catch {
    return null
  }
}

// Legge email e scadenza dalla prova di Google, solo per mostrarle allo studente e per sapere quando scade.
// La verifica vera (firma, destinatario, dominio) la fa il server.
export function leggiToken(token: string): { email: string; scadenza: number } | null {
  const dati = leggiCorpo(token)
  if (!dati || typeof dati.email !== 'string' || typeof dati.exp !== 'number') return null
  return { email: dati.email.toLowerCase(), scadenza: dati.exp * 1000 }
}

// Al ritorno da Google la risposta è scritta dopo il # dell'indirizzo. La si legge una volta, la si toglie
// subito dall'indirizzo e si rimette la pagina in cui si era.
function raccogliRitorno(): { idToken?: string; problema?: string } {
  const risposta = new URLSearchParams(window.location.hash.slice(1))
  const idToken = risposta.get('id_token')
  const errore = risposta.get('error')
  if (!risposta.get('state') || (!idToken && !errore)) return {}

  let attesa: Attesa | null = null
  try {
    attesa = JSON.parse(sessionStorage.getItem(CHIAVE_ATTESA) ?? 'null')
    sessionStorage.removeItem(CHIAVE_ATTESA)
  } catch {
    attesa = null
  }
  const pagina = attesa?.pagina.startsWith('#/') ? attesa.pagina : '#/'
  window.history.replaceState(null, '', window.location.pathname + window.location.search + pagina)

  // La risposta vale solo se è quella di un accesso partito da qui
  if (!attesa || attesa.stato !== risposta.get('state')) return { problema: NON_RIUSCITO }
  // Chi chiude la scelta dell'account non ha bisogno di un avviso
  if (errore) return errore === 'access_denied' ? {} : { problema: NON_RIUSCITO }
  if (!idToken || leggiCorpo(idToken)?.nonce !== attesa.nonce) return { problema: NON_RIUSCITO }
  return { idToken }
}

// Va letto prima che l'applicazione guardi l'indirizzo, quindi appena si carica questo file
export const RITORNO = raccogliRitorno()
