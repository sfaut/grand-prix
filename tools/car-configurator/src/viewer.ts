import * as THREE from 'three'
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js'

export type View = 'three-quarter' | 'rear' | 'side' | 'top' | 'front'

const VIEWS: Record<View, [number, number, number]> = {
  'three-quarter': [4.6, 2.4, 5.6],
  rear: [-4.4, 2.3, -5.8],
  side: [7.5, 0.6, 0],
  top: [0.02, 8.5, 0],
  front: [0, 0.7, 7.5],
}

/** 3D scene: car, ground, orbit camera, exploded view, part selection. */
export class Viewer {
  renderer: THREE.WebGLRenderer
  scene = new THREE.Scene()
  camera = new THREE.PerspectiveCamera(35, 1, 0.05, 200)
  controls: OrbitControls
  car: THREE.Object3D | null = null
  private basePositions = new Map<THREE.Object3D, THREE.Vector3>()
  private explosion = 0
  private target = 0
  private box = new THREE.Box3()
  private frame = new THREE.Box3Helper(this.box, 0xffb000)
  private grid: THREE.GridHelper
  private anim: { from: THREE.Vector3; to: THREE.Vector3; t: number } | null = null
  private hidden = new Set<string>()
  selection: string | null = null
  onSelect: (name: string | null) => void = () => {}

  constructor(private host: HTMLElement) {
    this.renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true })
    this.renderer.setPixelRatio(Math.min(devicePixelRatio, 2))
    this.renderer.shadowMap.enabled = true
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap
    host.appendChild(this.renderer.domElement)

    this.scene.add(new THREE.HemisphereLight(0xdfe8f2, 0x4a4640, 1.4))
    const sun = new THREE.DirectionalLight(0xffffff, 2.6)
    sun.position.set(4, 7, 3)
    sun.castShadow = true
    sun.shadow.mapSize.set(2048, 2048)
    Object.assign(sun.shadow.camera, { left: -4, right: 4, top: 4, bottom: -4, near: 1, far: 20 })
    sun.shadow.bias = -0.0004
    this.scene.add(sun)

    const ground = new THREE.Mesh(new THREE.PlaneGeometry(60, 60), new THREE.MeshStandardMaterial({ color: 0xa9adb3, roughness: 1 }))
    ground.rotation.x = -Math.PI / 2
    ground.receiveShadow = true
    ground.name = '__ground'
    this.scene.add(ground)
    // 0.5 m grid to judge proportions.
    this.grid = new THREE.GridHelper(12, 24, 0x5d6066, 0x73767c)
    this.grid.position.y = 0.002
    this.scene.add(this.grid)
    this.frame.visible = false
    this.scene.add(this.frame)

    this.controls = new OrbitControls(this.camera, this.renderer.domElement)
    this.controls.enableDamping = true
    this.controls.target.set(0, 0.35, 0)
    this.controls.maxPolarAngle = Math.PI / 2 - 0.02
    this.controls.minDistance = 1.2
    this.controls.maxDistance = 25

    this.listenToClicks()
    new ResizeObserver(() => this.resize()).observe(host)
    this.resize()
    this.camera.position.copy(new THREE.Vector3(...VIEWS['three-quarter']).normalize().multiplyScalar(this.distance()))
    this.renderer.setAnimationLoop(() => this.frameTick())
  }

  setBackground(color: string) { this.scene.background = new THREE.Color(color) }

  setGrid(v: boolean) { this.grid.visible = v }

  setCar(v: THREE.Object3D) {
    if (this.car) {
      this.scene.remove(this.car)
      this.car.traverse((o) => { if (o instanceof THREE.Mesh) o.geometry.dispose() })
    }
    this.car = v
    this.basePositions.clear()
    v.traverse((o) => {
      this.basePositions.set(o, o.position.clone())
      if (o instanceof THREE.Mesh) { o.castShadow = true; o.receiveShadow = true }
      if (this.hidden.has(o.name)) o.visible = false
    })
    this.scene.add(v)
    this.applyExplosion()
    if (this.selection && !v.getObjectByName(this.selection)) this.select(null)
    else this.select(this.selection)
  }

  /** 0 = assembled, 1 = exploded. Animated. */
  setExplosion(f: number) { this.target = f }

  private applyExplosion() {
    const f = this.explosion
    for (const [o, base] of this.basePositions) {
      if (!o.parent || o === this.car || o.parent === this.car) continue
      const l = base.length()
      const dir = l > 1e-4 ? base.clone().divideScalar(l) : new THREE.Vector3(0, 1, 0)
      const gap = Math.min(Math.max(l, 0.2), 0.45)
      o.position.copy(base).addScaledVector(dir, gap * f)
      if (o.userData.part === 'wheel' || o.userData.part === 'upright') o.position.x += Math.sign(base.x || o.parent.position.x) * 0.25 * f
    }
  }

  /** Distance that frames the whole car for the view's aspect ratio. */
  private distance() {
    const t = Math.tan(THREE.MathUtils.degToRad(this.camera.fov / 2))
    return Math.max(3.3 / (t * this.camera.aspect), 1.7 / t) * 1.05
  }

  view(v: View) {
    const to = new THREE.Vector3(...VIEWS[v]).normalize().multiplyScalar(this.distance()).add(new THREE.Vector3(0, 0.35, 0))
    this.anim = { from: this.camera.position.clone(), to, t: 0 }
    this.controls.target.set(0, 0.35, 0)
  }

  hide(name: string, hidden: boolean) {
    if (hidden) this.hidden.add(name); else this.hidden.delete(name)
    const o = this.car?.getObjectByName(name)
    if (o) o.visible = !hidden
  }

  showAll() {
    this.hidden.clear()
    this.car?.traverse((o) => { o.visible = true })
  }

  get hiddenParts() { return [...this.hidden] }

  select(name: string | null) {
    this.selection = name
    const o = name ? this.car?.getObjectByName(name) : null
    if (o) { this.fit(o); this.frame.visible = true } else this.frame.visible = false
    this.onSelect(o ? name : null)
  }

  /** Frames the part alone, without the parts it carries. */
  private fit(o: THREE.Object3D) {
    o.updateWorldMatrix(true, false)
    if (o instanceof THREE.Mesh) {
      o.geometry.computeBoundingBox()
      this.box.copy(o.geometry.boundingBox!).applyMatrix4(o.matrixWorld)
    } else this.box.setFromObject(o)
  }

  capture(): string { this.renderer.render(this.scene, this.camera); return this.renderer.domElement.toDataURL('image/png') }

  private listenToClicks() {
    const el = this.renderer.domElement
    let start: [number, number] | null = null
    el.addEventListener('pointerdown', (e) => { start = [e.clientX, e.clientY] })
    el.addEventListener('pointerup', (e) => {
      if (!start || Math.hypot(e.clientX - start[0], e.clientY - start[1]) > 5 || !this.car) return
      const r = el.getBoundingClientRect()
      const ndc = new THREE.Vector2(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1)
      const ray = new THREE.Raycaster()
      ray.setFromCamera(ndc, this.camera)
      const hit = ray.intersectObject(this.car, true).find((h) => h.object.visible)
      this.select(hit ? hit.object.name : null)
    })
  }

  private resize() {
    const w = this.host.clientWidth, h = this.host.clientHeight
    if (!w || !h) return
    this.renderer.setSize(w, h, false)
    this.camera.aspect = w / h
    this.camera.updateProjectionMatrix()
  }

  private frameTick() {
    if (Math.abs(this.target - this.explosion) > 1e-3) {
      this.explosion += (this.target - this.explosion) * 0.15
      this.applyExplosion()
      const sel = this.selection ? this.car?.getObjectByName(this.selection) : null
      if (sel && this.frame.visible) this.fit(sel)
    }
    if (this.anim) {
      this.anim.t = Math.min(1, this.anim.t + 0.05)
      const t = 1 - (1 - this.anim.t) ** 3
      this.camera.position.lerpVectors(this.anim.from, this.anim.to, t)
      if (this.anim.t >= 1) this.anim = null
    }
    this.controls.update()
    this.renderer.render(this.scene, this.camera)
  }
}
