import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { GameState, type CameraPreset } from '../core/GameState';
import { InputRouter } from '../core/InputRouter';
import { SettingsManager, type BlackoutSettings } from '../core/SettingsManager';
import { createProceduralTextures, type ProceduralTextureSet } from './textures';

interface CameraGoal {
  position: THREE.Vector3;
  target: THREE.Vector3;
}

const CAMERA_PRESETS: Record<CameraPreset, CameraGoal> = {
  overview: {
    position: new THREE.Vector3(7.2, 4.4, 8.6),
    target: new THREE.Vector3(0, 1.35, -1.8),
  },
  rig: {
    position: new THREE.Vector3(3.1, 2.05, 3.6),
    target: new THREE.Vector3(0, 1.55, 0),
  },
  grid: {
    position: new THREE.Vector3(0.1, 13.5, 11.2),
    target: new THREE.Vector3(0, 0, -4.5),
  },
  sightline: {
    position: new THREE.Vector3(0, 1.75, 4.4),
    target: new THREE.Vector3(0, 1.45, -18),
  },
};

function detectSoftwareGl(): { isSoftwareGl: boolean; gpuRenderer: string } {
  try {
    const probeCanvas = document.createElement('canvas');
    const gl = probeCanvas.getContext('webgl2') || probeCanvas.getContext('webgl');
    if (!gl) {
      return { isSoftwareGl: true, gpuRenderer: 'No WebGL Context' };
    }
    const ext = gl.getExtension('WEBGL_debug_renderer_info');
    const param = ext ? ext.UNMASKED_RENDERER_WEBGL : gl.RENDERER;
    const gpu = String(gl.getParameter(param) || 'Unknown WebGL Renderer');
    gl.getExtension('WEBGL_lose_context')?.loseContext();
    const isSoftwareGl = /SwiftShader|llvmpipe|softpipe|Software|Basic Render/i.test(gpu);
    return { isSoftwareGl, gpuRenderer: gpu };
  } catch {
    return { isSoftwareGl: true, gpuRenderer: 'WebGL Probe Fallback' };
  }
}

const _camGoalPos = new THREE.Vector3();
const _camGoalTarget = new THREE.Vector3();

export class BootSceneController {
  private container: HTMLElement;
  private renderer: THREE.WebGLRenderer;
  private scene: THREE.Scene;
  private camera: THREE.PerspectiveCamera;
  private controls: OrbitControls;
  private textures: ProceduralTextureSet;
  private pmremGenerator: THREE.PMREMGenerator;
  private envRenderTarget: THREE.WebGLRenderTarget;

  private keyLight!: THREE.DirectionalLight;
  private hemiLight!: THREE.HemisphereLight;
  private rimLight!: THREE.DirectionalLight;
  private fog!: THREE.FogExp2;

  private rigYawGroup!: THREE.Group;
  private rigPitchGroup!: THREE.Group;
  private reticleRing!: THREE.Mesh;
  private gridOverlay!: THREE.GridHelper;
  private axesHelper!: THREE.AxesHelper;
  private boundsGroup!: THREE.Group;
  private stripMaterials: THREE.MeshStandardMaterial[] = [];

  private isSoftwareGl: boolean;
  private gpuRenderer: string;
  private frameId = 0;
  private disposed = false;
  private contextLost = false;
  private activeTransition: CameraGoal | null = null;

  private rigYaw = 0;
  private rigPitch = 0;
  private targetRigYaw = 0;
  private targetRigPitch = 0;
  private lastTime = performance.now();
  private diagAccumTime = 0;
  private diagFrameCount = 0;
  private diagFrameTimeSum = 0;

  private unsubscribeSettings: () => void;
  private onContextLostBound: (e: Event) => void;
  private onContextRestoredBound: () => void;
  private onResizeBound: () => void;

  constructor(container: HTMLElement, onContextChange?: (lost: boolean) => void) {
    this.container = container;
    const probe = detectSoftwareGl();
    this.isSoftwareGl = probe.isSoftwareGl;
    this.gpuRenderer = probe.gpuRenderer;

    const initialSettings = SettingsManager.get();

    this.renderer = new THREE.WebGLRenderer({
      antialias: !this.isSoftwareGl,
      powerPreference: 'high-performance',
    });
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = initialSettings.exposure;

    const pixelRatioCap = this.isSoftwareGl ? 1 : initialSettings.targetPixelRatio;
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, pixelRatioCap));
    this.renderer.setSize(container.clientWidth || window.innerWidth, container.clientHeight || window.innerHeight);

    this.renderer.shadowMap.enabled = !this.isSoftwareGl && initialSettings.shadowQuality !== 'off';
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;

    container.appendChild(this.renderer.domElement);

    this.onContextLostBound = (e: Event) => {
      e.preventDefault();
      this.contextLost = true;
      onContextChange?.(true);
    };
    this.onContextRestoredBound = () => {
      this.contextLost = false;
      onContextChange?.(false);
    };
    this.renderer.domElement.addEventListener('webglcontextlost', this.onContextLostBound);
    this.renderer.domElement.addEventListener('webglcontextrestored', this.onContextRestoredBound);

    this.scene = new THREE.Scene();
    this.scene.background = new THREE.Color('#0e1218');
    this.fog = new THREE.FogExp2('#0e1218', initialSettings.fogDensity);
    this.scene.fog = this.fog;

    this.pmremGenerator = new THREE.PMREMGenerator(this.renderer);
    this.envRenderTarget = this.pmremGenerator.fromScene(new RoomEnvironment(), 0.04);
    this.scene.environment = this.envRenderTarget.texture;
    this.pmremGenerator.dispose();

    const maxAnisotropy = this.renderer.capabilities.getMaxAnisotropy();
    this.textures = createProceduralTextures(maxAnisotropy);

    const aspect = (container.clientWidth || window.innerWidth) / Math.max(1, container.clientHeight || window.innerHeight);
    this.camera = new THREE.PerspectiveCamera(initialSettings.fov, aspect, 0.1, 140);
    this.camera.position.copy(CAMERA_PRESETS.overview.position);

    this.controls = new OrbitControls(this.camera, this.renderer.domElement);
    this.controls.target.copy(CAMERA_PRESETS.overview.target);
    this.controls.enableDamping = !this.isSoftwareGl;
    this.controls.dampingFactor = 0.06;
    this.controls.minDistance = 2.4;
    this.controls.maxDistance = 30;
    this.controls.maxPolarAngle = Math.PI * 0.485;
    this.controls.update();

    this.controls.addEventListener('start', () => {
      this.activeTransition = null;
    });

    this.buildLighting(initialSettings);
    this.buildEnvironment();
    this.buildCalibrationRig();
    this.buildDistancePylons();
    this.buildMaterialSpheres();
    this.buildHelpers(initialSettings);

    if (!this.isSoftwareGl) {
      this.renderer.compile(this.scene, this.camera);
    }

    this.unsubscribeSettings = SettingsManager.subscribe((next) => {
      this.applySettings(next);
    });

    this.onResizeBound = () => this.handleResize();
    window.addEventListener('resize', this.onResizeBound);

    GameState.markReady(initialSettings.rendererProfile, this.isSoftwareGl);
    this.pushDiagnostics(0, 0);

    this.lastTime = performance.now();
    this.tick();
  }

  private buildLighting(settings: BlackoutSettings): void {
    this.hemiLight = new THREE.HemisphereLight('#92b2d9', '#1e222b', 0.85);
    this.hemiLight.position.set(0, 18, 0);
    this.scene.add(this.hemiLight);

    this.keyLight = new THREE.DirectionalLight('#ffecd0', 2.4);
    this.keyLight.position.set(9, 14, 10);
    this.keyLight.castShadow = !this.isSoftwareGl && settings.shadowQuality !== 'off';
    const mapSize = settings.shadowQuality === 'high' ? 2048 : 1024;
    this.keyLight.shadow.mapSize.set(mapSize, mapSize);
    this.keyLight.shadow.camera.near = 2;
    this.keyLight.shadow.camera.far = 48;
    const d = 16;
    this.keyLight.shadow.camera.left = -d;
    this.keyLight.shadow.camera.right = d;
    this.keyLight.shadow.camera.top = d;
    this.keyLight.shadow.camera.bottom = -d;
    this.keyLight.shadow.bias = -0.0004;
    this.keyLight.shadow.normalBias = 0.025;
    this.scene.add(this.keyLight);

    this.rimLight = new THREE.DirectionalLight('#7ea8e6', 1.15);
    this.rimLight.position.set(-10, 7, -14);
    this.scene.add(this.rimLight);

    this.applyLightingMode(settings.lightingMode);
  }

  private applyLightingMode(mode: BlackoutSettings['lightingMode']): void {
    if (mode === 'lowlight') {
      this.scene.background = new THREE.Color('#090b10');
      this.fog.color.set('#090b10');
      this.hemiLight.intensity = 0.42;
      this.keyLight.intensity = 1.15;
      this.rimLight.intensity = 1.45;
      this.stripMaterials.forEach((m) => {
        m.emissiveIntensity = 0.85;
      });
    } else {
      this.scene.background = new THREE.Color('#10141c');
      this.fog.color.set('#10141c');
      this.hemiLight.intensity = 0.85;
      this.keyLight.intensity = 2.4;
      this.rimLight.intensity = 1.15;
      this.stripMaterials.forEach((m) => {
        m.emissiveIntensity = 1.6;
      });
    }
  }

  private buildEnvironment(): void {
    const floorMat = new THREE.MeshStandardMaterial({
      map: this.textures.floorColor,
      roughnessMap: this.textures.floorRoughness,
      roughness: 0.9,
      metalness: 0.08,
    });
    const floor = new THREE.Mesh(new THREE.PlaneGeometry(80, 80), floorMat);
    floor.rotation.x = -Math.PI / 2;
    floor.receiveShadow = true;
    this.scene.add(floor);

    const laneMat = new THREE.MeshStandardMaterial({
      color: '#202632',
      roughness: 0.84,
      metalness: 0.14,
      polygonOffset: true,
      polygonOffsetFactor: -1,
      polygonOffsetUnits: -1,
    });
    const lane = new THREE.Mesh(new THREE.BoxGeometry(3.4, 0.025, 26), laneMat);
    lane.position.set(0, 0.0125, -10.5);
    lane.receiveShadow = true;
    this.scene.add(lane);

    const stripeMat = new THREE.MeshStandardMaterial({
      color: '#d98a0a',
      emissive: '#f59e0b',
      emissiveIntensity: 0.35,
      roughness: 0.4,
      metalness: 0.2,
    });
    const stripe = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.032, 23), stripeMat);
    stripe.position.set(0, 0.016, -10.5);
    this.scene.add(stripe);

    const steelMat = new THREE.MeshStandardMaterial({
      map: this.textures.metalColor,
      color: '#343c4c',
      roughness: 0.48,
      metalness: 0.72,
    });
    const plinthMat = new THREE.MeshStandardMaterial({
      color: '#252b36',
      roughness: 0.88,
      metalness: 0.1,
    });
    const lightStripMat = new THREE.MeshStandardMaterial({
      color: '#f1f5f9',
      emissive: '#dbeafe',
      emissiveIntensity: 1.6,
      roughness: 0.2,
      metalness: 0.0,
    });
    this.stripMaterials.push(lightStripMat);

    const archZs = [5.5, -3.5, -12.5, -21.5];
    archZs.forEach((z) => {
      const arch = new THREE.Group();
      arch.position.set(0, 0, z);

      [-7.2, 7.2].forEach((x) => {
        const plinth = new THREE.Mesh(new THREE.BoxGeometry(0.82, 0.55, 0.82), plinthMat);
        plinth.position.set(x, 0.275, 0);
        plinth.castShadow = true;
        plinth.receiveShadow = true;
        arch.add(plinth);

        const col = new THREE.Mesh(new THREE.BoxGeometry(0.42, 6.2, 0.42), steelMat);
        col.position.set(x, 0.55 + 3.1, 0);
        col.castShadow = true;
        col.receiveShadow = true;
        arch.add(col);

        const gusset = new THREE.Mesh(new THREE.BoxGeometry(0.6, 0.35, 0.48), steelMat);
        gusset.position.set(x + (x < 0 ? 0.32 : -0.32), 6.25, 0);
        gusset.rotation.z = x < 0 ? Math.PI / 6 : -Math.PI / 6;
        arch.add(gusset);
      });

      const beam = new THREE.Mesh(new THREE.BoxGeometry(15.0, 0.48, 0.48), steelMat);
      beam.position.set(0, 6.65, 0);
      beam.castShadow = true;
      arch.add(beam);

      const strip = new THREE.Mesh(new THREE.BoxGeometry(5.6, 0.06, 0.16), lightStripMat);
      strip.position.set(0, 6.38, 0);
      arch.add(strip);

      this.scene.add(arch);
    });

    const bulkhead = new THREE.Group();
    bulkhead.position.set(0, 0, -24.5);

    const wallPanelMat = new THREE.MeshStandardMaterial({
      color: '#1b212b',
      roughness: 0.78,
      metalness: 0.24,
    });
    const backWall = new THREE.Mesh(new THREE.BoxGeometry(16.5, 6.9, 0.6), wallPanelMat);
    backWall.position.set(0, 3.45, 0);
    backWall.receiveShadow = true;
    bulkhead.add(backWall);

    const targetFrame = new THREE.Mesh(new THREE.RingGeometry(1.15, 1.32, 48), stripeMat);
    targetFrame.position.set(0, 2.2, 0.32);
    bulkhead.add(targetFrame);

    const targetInner = new THREE.Mesh(new THREE.RingGeometry(0.45, 0.56, 36), stripeMat);
    targetInner.position.set(0, 2.2, 0.32);
    bulkhead.add(targetInner);

    this.scene.add(bulkhead);
  }

  private buildCalibrationRig(): void {
    const rigRoot = new THREE.Group();
    rigRoot.position.set(0, 0, 0);

    const shadowMat = new THREE.MeshBasicMaterial({
      map: this.textures.contactShadow,
      transparent: true,
      depthWrite: false,
      opacity: 0.6,
    });
    const shadowPlane = new THREE.Mesh(new THREE.PlaneGeometry(4.4, 4.4), shadowMat);
    shadowPlane.rotation.x = -Math.PI / 2;
    shadowPlane.position.y = 0.03;
    rigRoot.add(shadowPlane);

    const mattePlinthMat = new THREE.MeshStandardMaterial({
      color: '#1d222c',
      roughness: 0.85,
      metalness: 0.16,
    });
    const brushedSteelMat = new THREE.MeshStandardMaterial({
      color: '#95a3b8',
      roughness: 0.26,
      metalness: 0.9,
    });
    const darkAnodizedMat = new THREE.MeshStandardMaterial({
      color: '#2c3545',
      roughness: 0.36,
      metalness: 0.78,
    });
    const amberAccentMat = new THREE.MeshStandardMaterial({
      color: '#f59e0b',
      emissive: '#f59e0b',
      emissiveIntensity: 0.95,
      roughness: 0.25,
      metalness: 0.2,
    });
    const lensGlassMat = new THREE.MeshPhysicalMaterial({
      color: '#93c5fd',
      roughness: 0.08,
      metalness: 0.15,
      clearcoat: 1.0,
      clearcoatRoughness: 0.05,
      reflectivity: 0.95,
    });

    const lowerBase = new THREE.Mesh(new THREE.CylinderGeometry(1.55, 1.72, 0.24, 8), mattePlinthMat);
    lowerBase.position.y = 0.12;
    lowerBase.castShadow = true;
    lowerBase.receiveShadow = true;
    rigRoot.add(lowerBase);

    const upperBase = new THREE.Mesh(new THREE.CylinderGeometry(1.18, 1.32, 0.18, 16), darkAnodizedMat);
    upperBase.position.y = 0.33;
    upperBase.castShadow = true;
    upperBase.receiveShadow = true;
    rigRoot.add(upperBase);

    const bearingRing = new THREE.Mesh(new THREE.TorusGeometry(0.95, 0.06, 16, 48), brushedSteelMat);
    bearingRing.rotation.x = Math.PI / 2;
    bearingRing.position.y = 0.44;
    bearingRing.castShadow = true;
    rigRoot.add(bearingRing);

    for (let i = 0; i < 4; i++) {
      const angle = (i * Math.PI) / 2 + Math.PI / 4;
      const bollard = new THREE.Mesh(new THREE.CylinderGeometry(0.055, 0.065, 0.42, 12), brushedSteelMat);
      bollard.position.set(Math.cos(angle) * 1.4, 0.21 + 0.18, Math.sin(angle) * 1.4);
      bollard.castShadow = true;
      rigRoot.add(bollard);

      const cap = new THREE.Mesh(new THREE.CylinderGeometry(0.056, 0.056, 0.04, 12), amberAccentMat);
      cap.position.set(Math.cos(angle) * 1.4, 0.61, Math.sin(angle) * 1.4);
      rigRoot.add(cap);
    }

    this.rigYawGroup = new THREE.Group();
    this.rigYawGroup.position.y = 0.46;
    rigRoot.add(this.rigYawGroup);

    const turntableHub = new THREE.Mesh(new THREE.CylinderGeometry(0.76, 0.84, 0.26, 24), darkAnodizedMat);
    turntableHub.position.y = 0.13;
    turntableHub.castShadow = true;
    this.rigYawGroup.add(turntableHub);

    [-0.56, 0.56].forEach((x) => {
      const arm = new THREE.Mesh(new THREE.BoxGeometry(0.16, 1.15, 0.38), darkAnodizedMat);
      arm.position.set(x, 0.72, 0);
      arm.castShadow = true;
      this.rigYawGroup.add(arm);

      const trunnion = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.16, 0.22, 20), brushedSteelMat);
      trunnion.rotation.z = Math.PI / 2;
      trunnion.position.set(x, 1.15, 0);
      trunnion.castShadow = true;
      this.rigYawGroup.add(trunnion);
    });

    this.rigPitchGroup = new THREE.Group();
    this.rigPitchGroup.position.set(0, 1.15, 0);
    this.rigYawGroup.add(this.rigPitchGroup);

    const housing = new THREE.Mesh(new THREE.BoxGeometry(0.84, 0.46, 1.1), darkAnodizedMat);
    housing.castShadow = true;
    this.rigPitchGroup.add(housing);

    const topRail = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.08, 0.92), brushedSteelMat);
    topRail.position.set(0, 0.27, 0);
    topRail.castShadow = true;
    this.rigPitchGroup.add(topRail);

    const barrelOuter = new THREE.Mesh(new THREE.CylinderGeometry(0.19, 0.22, 0.52, 24), brushedSteelMat);
    barrelOuter.rotation.x = Math.PI / 2;
    barrelOuter.position.set(0, 0, -0.74);
    barrelOuter.castShadow = true;
    this.rigPitchGroup.add(barrelOuter);

    const lens = new THREE.Mesh(new THREE.CylinderGeometry(0.135, 0.135, 0.05, 24), lensGlassMat);
    lens.rotation.x = Math.PI / 2;
    lens.position.set(0, 0, -0.99);
    this.rigPitchGroup.add(lens);

    this.reticleRing = new THREE.Mesh(new THREE.TorusGeometry(0.175, 0.018, 12, 36), amberAccentMat);
    this.reticleRing.position.set(0, 0, -1.0);
    this.rigPitchGroup.add(this.reticleRing);

    const counterweight = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.16, 0.24, 20), brushedSteelMat);
    counterweight.rotation.x = Math.PI / 2;
    counterweight.position.set(0, -0.04, 0.65);
    counterweight.castShadow = true;
    this.rigPitchGroup.add(counterweight);

    const sideBeacon = new THREE.Mesh(new THREE.BoxGeometry(0.87, 0.05, 0.42), amberAccentMat);
    sideBeacon.position.set(0, 0.08, -0.1);
    this.rigPitchGroup.add(sideBeacon);

    this.scene.add(rigRoot);
  }

  private buildDistancePylons(): void {
    const markers = [
      { label: '05M', z: -5, x: -2.45 },
      { label: '10M', z: -10, x: 2.45 },
      { label: '15M', z: -15, x: -2.45 },
      { label: '20M', z: -20, x: 2.45 },
    ];

    const baseMat = new THREE.MeshStandardMaterial({
      color: '#1e2430',
      roughness: 0.86,
      metalness: 0.14,
    });
    const postMat = new THREE.MeshStandardMaterial({
      color: '#6e7c91',
      roughness: 0.34,
      metalness: 0.82,
    });
    const capMat = new THREE.MeshStandardMaterial({
      color: '#f59e0b',
      emissive: '#f59e0b',
      emissiveIntensity: 0.7,
      roughness: 0.3,
      metalness: 0.2,
    });

    markers.forEach(({ label, z, x }) => {
      const pylon = new THREE.Group();
      pylon.position.set(x, 0, z);

      const foot = new THREE.Mesh(new THREE.BoxGeometry(0.54, 0.14, 0.54), baseMat);
      foot.position.y = 0.07;
      foot.castShadow = true;
      foot.receiveShadow = true;
      pylon.add(foot);

      const post = new THREE.Mesh(new THREE.CylinderGeometry(0.055, 0.065, 1.55, 12), postMat);
      post.position.y = 0.14 + 0.775;
      post.castShadow = true;
      pylon.add(post);

      const plateTex = this.textures.distancePlates.get(label);
      const plateMat = new THREE.MeshStandardMaterial({
        map: plateTex,
        roughness: 0.45,
        metalness: 0.2,
      });
      const plateFrame = new THREE.Mesh(new THREE.BoxGeometry(0.76, 0.4, 0.07), baseMat);
      plateFrame.position.y = 1.48;
      plateFrame.castShadow = true;
      pylon.add(plateFrame);

      const plateFace = new THREE.Mesh(new THREE.PlaneGeometry(0.7, 0.35), plateMat);
      plateFace.position.set(0, 1.48, 0.038);
      pylon.add(plateFace);

      const cap = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.06, 0.18), capMat);
      cap.position.y = 1.72;
      pylon.add(cap);

      this.scene.add(pylon);
    });
  }

  private buildMaterialSpheres(): void {
    const pedestalMat = new THREE.MeshStandardMaterial({
      color: '#222834',
      roughness: 0.85,
      metalness: 0.12,
    });
    const collarMat = new THREE.MeshStandardMaterial({
      color: '#7c8ba1',
      roughness: 0.28,
      metalness: 0.88,
    });

    const samples = [
      {
        x: -3.9,
        z: 0.5,
        mat: new THREE.MeshStandardMaterial({
          color: '#cbd5e1',
          roughness: 0.14,
          metalness: 0.96,
        }),
      },
      {
        x: 3.9,
        z: 0.5,
        mat: new THREE.MeshStandardMaterial({
          color: '#3c4556',
          roughness: 0.88,
          metalness: 0.08,
        }),
      },
    ];

    samples.forEach(({ x, z, mat }) => {
      const stand = new THREE.Group();
      stand.position.set(x, 0, z);

      const base = new THREE.Mesh(new THREE.CylinderGeometry(0.36, 0.44, 0.92, 16), pedestalMat);
      base.position.y = 0.46;
      base.castShadow = true;
      base.receiveShadow = true;
      stand.add(base);

      const collar = new THREE.Mesh(new THREE.TorusGeometry(0.32, 0.03, 12, 32), collarMat);
      collar.rotation.x = Math.PI / 2;
      collar.position.y = 0.94;
      stand.add(collar);

      const sphere = new THREE.Mesh(new THREE.SphereGeometry(0.34, 32, 24), mat);
      sphere.position.y = 1.3;
      sphere.castShadow = true;
      stand.add(sphere);

      this.scene.add(stand);
    });
  }

  private buildHelpers(settings: BlackoutSettings): void {
    this.gridOverlay = new THREE.GridHelper(32, 32, '#f59e0b', '#2f3a4d');
    this.gridOverlay.position.y = 0.032;
    this.gridOverlay.visible = settings.showFloorGrid;
    const gridMats = Array.isArray(this.gridOverlay.material)
      ? this.gridOverlay.material
      : [this.gridOverlay.material];
    gridMats.forEach((m) => {
      m.transparent = true;
      m.opacity = 0.32;
    });
    this.scene.add(this.gridOverlay);

    this.axesHelper = new THREE.AxesHelper(2.4);
    this.axesHelper.position.set(0, 0.04, 0);
    this.axesHelper.visible = settings.showAxes;
    this.scene.add(this.axesHelper);

    this.boundsGroup = new THREE.Group();
    const boxEdges = new THREE.EdgesGeometry(new THREE.BoxGeometry(14.0, 6.2, 28.0));
    const lineMat = new THREE.LineBasicMaterial({
      color: '#f59e0b',
      transparent: true,
      opacity: 0.22,
    });
    const boundsWire = new THREE.LineSegments(boxEdges, lineMat);
    boundsWire.position.set(0, 3.1, -9.5);
    this.boundsGroup.add(boundsWire);
    this.boundsGroup.visible = settings.showBounds;
    this.scene.add(this.boundsGroup);
  }

  public setCameraPreset(preset: CameraPreset): void {
    const goal = CAMERA_PRESETS[preset];
    this.activeTransition = {
      position: goal.position.clone(),
      target: goal.target.clone(),
    };
    GameState.setCameraPreset(preset);
  }

  private applySettings(settings: BlackoutSettings): void {
    this.camera.fov = settings.fov;
    this.camera.updateProjectionMatrix();

    this.renderer.toneMappingExposure = settings.exposure;
    this.fog.density = settings.fogDensity;

    const pixelRatioCap = this.isSoftwareGl ? 1 : settings.targetPixelRatio;
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, pixelRatioCap));

    const shadowsOn = !this.isSoftwareGl && settings.shadowQuality !== 'off';
    this.renderer.shadowMap.enabled = shadowsOn;
    this.keyLight.castShadow = shadowsOn;
    const mapSize = settings.shadowQuality === 'high' ? 2048 : 1024;
    if (this.keyLight.shadow.mapSize.x !== mapSize) {
      this.keyLight.shadow.mapSize.set(mapSize, mapSize);
      this.keyLight.shadow.map?.dispose();
      this.keyLight.shadow.map = null;
    }

    this.gridOverlay.visible = settings.showFloorGrid;
    this.axesHelper.visible = settings.showAxes;
    this.boundsGroup.visible = settings.showBounds;
    this.applyLightingMode(settings.lightingMode);
  }

  private handleResize(): void {
    if (this.disposed) return;
    const w = this.container.clientWidth || window.innerWidth;
    const h = Math.max(1, this.container.clientHeight || window.innerHeight);
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h);
  }

  private pushDiagnostics(fps: number, frameTimeMs: number): void {
    GameState.updateDiagnostics({
      fps,
      frameTimeMs,
      drawCalls: this.renderer.info.render.calls,
      triangles: this.renderer.info.render.triangles,
      geometries: this.renderer.info.memory.geometries,
      textures: this.renderer.info.memory.textures,
      pixelRatio: this.renderer.getPixelRatio(),
      viewportWidth: this.container.clientWidth || window.innerWidth,
      viewportHeight: this.container.clientHeight || window.innerHeight,
      gpuRenderer: this.gpuRenderer,
      isSoftwareGl: this.isSoftwareGl,
    });
  }

  private afterDraw(cb: () => void): void {
    const gl = this.renderer.getContext() as WebGL2RenderingContext;
    if (gl && typeof gl.fenceSync === 'function') {
      const sync = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0);
      gl.flush();
      const poll = () => {
        if (this.disposed) {
          if (sync) gl.deleteSync(sync);
          return;
        }
        const status = sync ? gl.getSyncParameter(sync, gl.SYNC_STATUS) : gl.SIGNALED;
        if (status === gl.UNSIGNALED) {
          this.frameId = window.setTimeout(poll, 5);
        } else {
          if (sync) gl.deleteSync(sync);
          this.frameId = window.setTimeout(cb, 80);
        }
      };
      this.frameId = window.setTimeout(poll, 5);
    } else {
      this.frameId = window.setTimeout(cb, 80);
    }
  }

  private tick = (): void => {
    if (this.disposed) return;

    const now = performance.now();
    const dt = Math.min(0.1, Math.max(0.001, (now - this.lastTime) / 1000));
    const frameMs = now - this.lastTime;
    this.lastTime = now;

    if (!this.contextLost) {
      if (this.activeTransition) {
        _camGoalPos.copy(this.activeTransition.position);
        _camGoalTarget.copy(this.activeTransition.target);
        this.camera.position.x = THREE.MathUtils.damp(this.camera.position.x, _camGoalPos.x, 6, dt);
        this.camera.position.y = THREE.MathUtils.damp(this.camera.position.y, _camGoalPos.y, 6, dt);
        this.camera.position.z = THREE.MathUtils.damp(this.camera.position.z, _camGoalPos.z, 6, dt);
        this.controls.target.x = THREE.MathUtils.damp(this.controls.target.x, _camGoalTarget.x, 6, dt);
        this.controls.target.y = THREE.MathUtils.damp(this.controls.target.y, _camGoalTarget.y, 6, dt);
        this.controls.target.z = THREE.MathUtils.damp(this.controls.target.z, _camGoalTarget.z, 6, dt);

        if (
          this.camera.position.distanceToSquared(_camGoalPos) < 0.0008 &&
          this.controls.target.distanceToSquared(_camGoalTarget) < 0.0008
        ) {
          this.activeTransition = null;
        }
      }

      const input = InputRouter.getSnapshot();
      const settings = SettingsManager.get();
      const inv = settings.invertY ? -1 : 1;
      const steerX = input.look.x !== 0 ? input.look.x : input.move.x;
      const steerY = input.look.y !== 0 ? input.look.y : input.move.y;

      if (Math.abs(steerX) > 0.02 || Math.abs(steerY) > 0.02) {
        this.targetRigYaw = THREE.MathUtils.clamp(
          this.targetRigYaw - steerX * settings.sensitivity * dt * 1.4,
          -1.2,
          1.2,
        );
        this.targetRigPitch = THREE.MathUtils.clamp(
          this.targetRigPitch + steerY * inv * settings.sensitivity * dt * 0.9,
          -0.42,
          0.52,
        );
      } else {
        this.targetRigYaw = THREE.MathUtils.damp(this.targetRigYaw, 0, 0.45, dt);
        this.targetRigPitch = THREE.MathUtils.damp(this.targetRigPitch, 0, 0.45, dt);
      }

      this.rigYaw = THREE.MathUtils.damp(this.rigYaw, this.targetRigYaw, 10, dt);
      this.rigPitch = THREE.MathUtils.damp(this.rigPitch, this.targetRigPitch, 10, dt);
      this.rigYawGroup.rotation.y = this.rigYaw;
      this.rigPitchGroup.rotation.x = this.rigPitch;

      const mat = this.reticleRing.material as THREE.MeshStandardMaterial;
      mat.emissiveIntensity = input.actions.fire ? 3.2 : input.actions.aim ? 2.1 : 0.95;

      this.controls.update();
      this.renderer.render(this.scene, this.camera);

      this.diagAccumTime += dt;
      this.diagFrameCount += 1;
      this.diagFrameTimeSum += frameMs;
      if (this.diagAccumTime >= 0.35) {
        const avgFps = Math.round(this.diagFrameCount / this.diagAccumTime);
        const avgMs = Number((this.diagFrameTimeSum / this.diagFrameCount).toFixed(1));
        this.pushDiagnostics(avgFps, avgMs);
        this.diagAccumTime = 0;
        this.diagFrameCount = 0;
        this.diagFrameTimeSum = 0;
      }
    }

    if (this.isSoftwareGl) {
      this.afterDraw(this.tick);
    } else {
      this.frameId = requestAnimationFrame(this.tick);
    }
  };

  public dispose(): void {
    this.disposed = true;
    cancelAnimationFrame(this.frameId);
    clearTimeout(this.frameId);
    this.unsubscribeSettings();
    window.removeEventListener('resize', this.onResizeBound);
    this.renderer.domElement.removeEventListener('webglcontextlost', this.onContextLostBound);
    this.renderer.domElement.removeEventListener('webglcontextrestored', this.onContextRestoredBound);

    this.controls.dispose();
    this.textures.dispose();
    this.envRenderTarget.dispose();

    this.scene.traverse((obj) => {
      if (obj instanceof THREE.Mesh || obj instanceof THREE.LineSegments || obj instanceof THREE.GridHelper) {
        obj.geometry.dispose();
        if (Array.isArray(obj.material)) {
          obj.material.forEach((m) => m.dispose());
        } else {
          obj.material.dispose();
        }
      }
    });

    this.renderer.dispose();
    if (this.renderer.domElement.parentElement === this.container) {
      this.container.removeChild(this.renderer.domElement);
    }
  }
}
