// Accès aux capacités de la page publiée (base de données, téléchargements),
// avec repli local quand la page tourne hors de claude.ai (npm run dev, fichier ouvert).

interface Claude { use(nom: string): Promise<any> }
const claude = (): Claude | undefined => (window as any).claude

async function capacite(nom: string, delai = 8000): Promise<any> {
  const c = claude()
  if (!c?.use) return null
  return Promise.race([c.use(nom).catch(() => null), new Promise((ok) => setTimeout(() => ok(null), delai))])
}

export interface Enregistrement<T> { id: string; name: string; updatedAt: string; data: T }

const CLE_LOCALE = 'gp-configurateur:'

/** Collections : "cars" (modèles) et "palettes". */
export class Stockage {
  mode: 'partage' | 'local' = 'local'
  private db: any = null

  async init() {
    this.db = await capacite('db')
    this.mode = this.db ? 'partage' : 'local'
    return this.mode
  }

  private lireLocal<T>(col: string): Enregistrement<T>[] {
    try { return JSON.parse(localStorage.getItem(CLE_LOCALE + col) || '[]') } catch { return [] }
  }
  private ecrireLocal<T>(col: string, l: Enregistrement<T>[]) {
    try { localStorage.setItem(CLE_LOCALE + col, JSON.stringify(l)) } catch { /* stockage indisponible */ }
  }

  async lister<T>(col: string): Promise<Enregistrement<T>[]> {
    if (this.db) {
      const snap = await this.db.collection(col).get()
      return snap.docs.filter((d: any) => d.exists).map((d: any) => {
        const v = d.data()
        return { id: d.id, name: String(v.name ?? d.id), updatedAt: String(v.updatedAt ?? ''), data: v.data as T }
      }).sort((a: any, b: any) => b.updatedAt.localeCompare(a.updatedAt))
    }
    return this.lireLocal<T>(col)
  }

  async enregistrer<T>(col: string, e: Enregistrement<T>) {
    if (this.db) return this.db.doc(`${col}/${e.id}`).set({ name: e.name, updatedAt: e.updatedAt, data: e.data })
    const l = this.lireLocal<T>(col).filter((x) => x.id !== e.id)
    this.ecrireLocal(col, [e, ...l])
  }

  async supprimer(col: string, id: string) {
    if (this.db) return this.db.doc(`${col}/${id}`).delete()
    this.ecrireLocal(col, this.lireLocal(col).filter((x) => x.id !== id))
  }
}

/** Propose un fichier au téléchargement. Renvoie un message d'état. */
export async function telecharger(nom: string, data: Blob | string): Promise<string> {
  const dl = await capacite('downloads', 3000)
  if (dl) {
    try { await dl.save({ filename: nom, data }); return `${nom} enregistré.` } catch (e: any) {
      if (e?.code === 'declined') return 'Téléchargement annulé.'
      if (e?.code !== 'unavailable' && e?.code !== 'not_granted') return `Téléchargement impossible (${e?.code ?? 'erreur'}).`
    }
  }
  if (claude()) return 'Le téléchargement n\'est pas disponible ici : utilisez « Copier le JSON ».'
  const url = URL.createObjectURL(typeof data === 'string' ? new Blob([data]) : data)
  const a = Object.assign(document.createElement('a'), { href: url, download: nom })
  a.click()
  setTimeout(() => URL.revokeObjectURL(url), 2000)
  return `${nom} téléchargé.`
}

export const identifiant = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 6)
