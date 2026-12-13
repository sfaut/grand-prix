// Access to the published page's capabilities (database, downloads),
// with a local fallback when the page runs outside claude.ai (npm run dev, opened file).

interface Claude { use(name: string): Promise<any> }
const claude = (): Claude | undefined => (window as any).claude

async function capability(name: string, timeout = 8000): Promise<any> {
  const c = claude()
  if (!c?.use) return null
  return Promise.race([c.use(name).catch(() => null), new Promise((resolve) => setTimeout(() => resolve(null), timeout))])
}

export interface StoredRecord<T> { id: string; name: string; updatedAt: string; data: T }

const LOCAL_KEY = 'gp-configurator:'

/** Collections: "cars" (car models) and "palettes". */
export class RecordStore {
  mode: 'shared' | 'local' = 'local'
  private db: any = null

  async init() {
    this.db = await capability('db')
    this.mode = this.db ? 'shared' : 'local'
    return this.mode
  }

  private readLocal<T>(col: string): StoredRecord<T>[] {
    try { return JSON.parse(localStorage.getItem(LOCAL_KEY + col) || '[]') } catch { return [] }
  }
  private writeLocal<T>(col: string, l: StoredRecord<T>[]) {
    try { localStorage.setItem(LOCAL_KEY + col, JSON.stringify(l)) } catch { /* storage unavailable */ }
  }

  async list<T>(col: string): Promise<StoredRecord<T>[]> {
    if (this.db) {
      const snap = await this.db.collection(col).get()
      return snap.docs.filter((d: any) => d.exists).map((d: any) => {
        const v = d.data()
        return { id: d.id, name: String(v.name ?? d.id), updatedAt: String(v.updatedAt ?? ''), data: v.data as T }
      }).sort((a: any, b: any) => b.updatedAt.localeCompare(a.updatedAt))
    }
    return this.readLocal<T>(col)
  }

  async save<T>(col: string, e: StoredRecord<T>) {
    if (this.db) return this.db.doc(`${col}/${e.id}`).set({ name: e.name, updatedAt: e.updatedAt, data: e.data })
    const l = this.readLocal<T>(col).filter((x) => x.id !== e.id)
    this.writeLocal(col, [e, ...l])
  }

  async remove(col: string, id: string) {
    if (this.db) return this.db.doc(`${col}/${id}`).delete()
    this.writeLocal(col, this.readLocal(col).filter((x) => x.id !== id))
  }
}

/** Offers a file for download. Returns a status message. */
export async function download(name: string, data: Blob | string): Promise<string> {
  const dl = await capability('downloads', 3000)
  if (dl) {
    try { await dl.save({ filename: name, data }); return `${name} saved.` } catch (e: any) {
      if (e?.code === 'declined') return 'Download cancelled.'
      if (e?.code !== 'unavailable' && e?.code !== 'not_granted') return `Download failed (${e?.code ?? 'error'}).`
    }
  }
  if (claude()) return 'Downloads are not available here: use "Copy JSON".'
  const url = URL.createObjectURL(typeof data === 'string' ? new Blob([data]) : data)
  const a = Object.assign(document.createElement('a'), { href: url, download: name })
  a.click()
  setTimeout(() => URL.revokeObjectURL(url), 2000)
  return `${name} downloaded.`
}

export const newId = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 6)
