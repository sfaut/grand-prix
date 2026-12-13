import * as THREE from 'three'
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js'

export type Vue = 'trois-quarts' | 'arriere' | 'cote' | 'dessus' | 'face'

const VUES: Record<Vue, [number, number, number]> = {
  'trois-quarts': [4.6, 2.4, 5.6],
  arriere: [-4.4, 2.3, -5.8],
  cote: [7.5, 0.6, 0],
  dessus: [0.02, 8.5, 0],
  face: [0, 0.7, 7.5],
}

/** Scène 3D : voiture, sol, caméra orbitale, vue éclatée, sélection de pièce. */
export class Visionneuse {
  renderer: THREE.WebGLRenderer
  scene = new THREE.Scene()
  camera = new THREE.PerspectiveCamera(35, 1, 0.05, 200)
  controls: OrbitControls
  voiture: THREE.Object3D | null = null
  private bases = new Map<THREE.Object3D, THREE.Vector3>()
  private eclatement = 0
  private cible = 0
  private boite = new THREE.Box3()
  private cadre = new THREE.Box3Helper(this.boite, 0xffb000)
  private grille: THREE.GridHelper
  private anim: { de: THREE.Vector3; a: THREE.Vector3; t: number } | null = null
  private masquees = new Set<string>()
  selection: string | null = null
  onSelection: (nom: string | null) => void = () => {}

  constructor(private hote: HTMLElement) {
    this.renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true })
    this.renderer.setPixelRatio(Math.min(devicePixelRatio, 2))
    this.renderer.shadowMap.enabled = true
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap
    hote.appendChild(this.renderer.domElement)

    this.scene.add(new THREE.HemisphereLight(0xdfe8f2, 0x4a4640, 1.4))
    const soleil = new THREE.DirectionalLight(0xffffff, 2.6)
    soleil.position.set(4, 7, 3)
    soleil.castShadow = true
    soleil.shadow.mapSize.set(2048, 2048)
    Object.assign(soleil.shadow.camera, { left: -4, right: 4, top: 4, bottom: -4, near: 1, far: 20 })
    soleil.shadow.bias = -0.0004
    this.scene.add(soleil)

    const sol = new THREE.Mesh(new THREE.PlaneGeometry(60, 60), new THREE.MeshStandardMaterial({ color: 0xa9adb3, roughness: 1 }))
    sol.rotation.x = -Math.PI / 2
    sol.receiveShadow = true
    sol.name = '__sol'
    this.scene.add(sol)
    // Quadrillage au pas de 0,5 m pour juger les proportions.
    this.grille = new THREE.GridHelper(12, 24, 0x5d6066, 0x73767c)
    this.grille.position.y = 0.002
    this.scene.add(this.grille)
    this.cadre.visible = false
    this.scene.add(this.cadre)

    this.controls = new OrbitControls(this.camera, this.renderer.domElement)
    this.controls.enableDamping = true
    this.controls.target.set(0, 0.35, 0)
    this.controls.maxPolarAngle = Math.PI / 2 - 0.02
    this.controls.minDistance = 1.2
    this.controls.maxDistance = 25

    this.ecouterClics()
    new ResizeObserver(() => this.redimensionner()).observe(hote)
    this.redimensionner()
    this.camera.position.copy(new THREE.Vector3(...VUES['trois-quarts']).normalize().multiplyScalar(this.distance()))
    this.renderer.setAnimationLoop(() => this.image())
  }

  setFond(couleur: string) { this.scene.background = new THREE.Color(couleur) }

  setGrille(v: boolean) { this.grille.visible = v }

  setVoiture(v: THREE.Object3D) {
    if (this.voiture) {
      this.scene.remove(this.voiture)
      this.voiture.traverse((o) => { if (o instanceof THREE.Mesh) o.geometry.dispose() })
    }
    this.voiture = v
    this.bases.clear()
    v.traverse((o) => {
      this.bases.set(o, o.position.clone())
      if (o instanceof THREE.Mesh) { o.castShadow = true; o.receiveShadow = true }
      if (this.masquees.has(o.name)) o.visible = false
    })
    this.scene.add(v)
    this.appliquerEclatement()
    if (this.selection && !v.getObjectByName(this.selection)) this.selectionner(null)
    else this.selectionner(this.selection)
  }

  /** 0 = monté, 1 = éclaté. Animé. */
  setEclatement(f: number) { this.cible = f }

  private appliquerEclatement() {
    const f = this.eclatement
    for (const [o, base] of this.bases) {
      if (!o.parent || o === this.voiture || o.parent === this.voiture) continue
      const l = base.length()
      const dir = l > 1e-4 ? base.clone().divideScalar(l) : new THREE.Vector3(0, 1, 0)
      const ecart = Math.min(Math.max(l, 0.2), 0.45)
      o.position.copy(base).addScaledVector(dir, ecart * f)
      if (o.userData.part === 'wheel' || o.userData.part === 'upright') o.position.x += Math.sign(base.x || o.parent.position.x) * 0.25 * f
    }
  }

  /** Distance qui cadre toute la voiture selon le format de la vue. */
  private distance() {
    const t = Math.tan(THREE.MathUtils.degToRad(this.camera.fov / 2))
    return Math.max(3.3 / (t * this.camera.aspect), 1.7 / t) * 1.05
  }

  vue(v: Vue) {
    const a = new THREE.Vector3(...VUES[v]).normalize().multiplyScalar(this.distance()).add(new THREE.Vector3(0, 0.35, 0))
    this.anim = { de: this.camera.position.clone(), a, t: 0 }
    this.controls.target.set(0, 0.35, 0)
  }

  masquer(nom: string, cache: boolean) {
    if (cache) this.masquees.add(nom); else this.masquees.delete(nom)
    const o = this.voiture?.getObjectByName(nom)
    if (o) o.visible = !cache
  }

  toutAfficher() {
    this.masquees.clear()
    this.voiture?.traverse((o) => { o.visible = true })
  }

  get piecesMasquees() { return [...this.masquees] }

  selectionner(nom: string | null) {
    this.selection = nom
    const o = nom ? this.voiture?.getObjectByName(nom) : null
    if (o) { this.encadrer(o); this.cadre.visible = true } else this.cadre.visible = false
    this.onSelection(o ? nom : null)
  }

  /** Encadre la pièce seule, sans les pièces qu'elle porte. */
  private encadrer(o: THREE.Object3D) {
    o.updateWorldMatrix(true, false)
    if (o instanceof THREE.Mesh) {
      o.geometry.computeBoundingBox()
      this.boite.copy(o.geometry.boundingBox!).applyMatrix4(o.matrixWorld)
    } else this.boite.setFromObject(o)
  }

  capture(): string { this.renderer.render(this.scene, this.camera); return this.renderer.domElement.toDataURL('image/png') }

  private ecouterClics() {
    const el = this.renderer.domElement
    let depart: [number, number] | null = null
    el.addEventListener('pointerdown', (e) => { depart = [e.clientX, e.clientY] })
    el.addEventListener('pointerup', (e) => {
      if (!depart || Math.hypot(e.clientX - depart[0], e.clientY - depart[1]) > 5 || !this.voiture) return
      const r = el.getBoundingClientRect()
      const ndc = new THREE.Vector2(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1)
      const ray = new THREE.Raycaster()
      ray.setFromCamera(ndc, this.camera)
      const hit = ray.intersectObject(this.voiture, true).find((h) => h.object.visible)
      this.selectionner(hit ? hit.object.name : null)
    })
  }

  private redimensionner() {
    const w = this.hote.clientWidth, h = this.hote.clientHeight
    if (!w || !h) return
    this.renderer.setSize(w, h, false)
    this.camera.aspect = w / h
    this.camera.updateProjectionMatrix()
  }

  private image() {
    if (Math.abs(this.cible - this.eclatement) > 1e-3) {
      this.eclatement += (this.cible - this.eclatement) * 0.15
      this.appliquerEclatement()
      const sel = this.selection ? this.voiture?.getObjectByName(this.selection) : null
      if (sel && this.cadre.visible) this.encadrer(sel)
    }
    if (this.anim) {
      this.anim.t = Math.min(1, this.anim.t + 0.05)
      const t = 1 - (1 - this.anim.t) ** 3
      this.camera.position.lerpVectors(this.anim.de, this.anim.a, t)
      if (this.anim.t >= 1) this.anim = null
    }
    this.controls.update()
    this.renderer.render(this.scene, this.camera)
  }
}
