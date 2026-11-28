import { Outlet, useLocation } from 'react-router-dom'
import BozzaProvider from '../components/BozzaProvider'
import { Passi } from '../components/studente'
import { StudenteProvider } from '../lib/studente'

// Il passo del percorso in cui ci si trova (0 = benvenuto e conferma, dove l'indicatore non serve)
function passoDi(percorso: string) {
  if (percorso.startsWith('/corso') || percorso.startsWith('/anno')) return 1
  if (percorso.startsWith('/materie')) return 2
  if (percorso.startsWith('/compila') || percorso.startsWith('/extra')) return 3
  if (percorso.startsWith('/riepilogo')) return 4
  return 0
}

export default function StudenteLayout() {
  const { pathname } = useLocation()
  const passo = passoDi(pathname)

  return (
    <StudenteProvider>
      <BozzaProvider>
        <div className="flex min-h-screen flex-col bg-carta">
          <header className="border-b-4 border-udu-giallo bg-udu text-white">
            <div className="mx-auto max-w-xl space-y-3 px-4 py-3">
              <div className="flex items-center gap-3">
                <img
                  src={`${import.meta.env.BASE_URL}udu-lecce-disteba.png`}
                  alt="Udu Lecce DiSTeBA"
                  className="size-11 flex-none rounded-full ring-2 ring-white"
                />
                <div>
                  <p className="text-[13px] leading-tight font-medium text-white/85">
                    DiSTeBA
                  </p>
                  <p className="text-lg leading-tight font-extrabold">Sondaggio studenti</p>
                </div>
              </div>
              {passo > 0 && <Passi corrente={passo} />}
            </div>
          </header>
          <main className="mx-auto w-full max-w-xl flex-1 px-4 pt-6 pb-0">
            <Outlet />
          </main>
          <footer className="mx-auto w-full max-w-xl px-4 py-6 text-center text-xs text-slate-500">
            <a href={`${import.meta.env.BASE_URL}privacy.html`} className="underline">
              Informativa sulla privacy
            </a>
            {/* Si apre in un'altra scheda: chi sta compilando non perde la pagina */}
            <p className="mt-4">
              <a
                href="https://xtomeku.github.io/quickcheck/"
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-2.5 rounded-2xl border border-slate-200 bg-white py-2 pr-4 pl-2 text-left leading-snug hover:border-slate-300 hover:text-grafite"
              >
                <img
                  src={`${import.meta.env.BASE_URL}quickcheck.png`}
                  alt=""
                  className="size-8 flex-none rounded-lg"
                />
                <span>
                  <span className="block">
                    In collaborazione con <strong className="text-[13px] font-extrabold text-grafite">QuickCheck</strong>
                  </span>
                  <span className="block text-[11px]">L’app per gli studenti dell’UniSalento</span>
                </span>
              </a>
            </p>
          </footer>
        </div>
      </BozzaProvider>
    </StudenteProvider>
  )
}
