import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';
import {
  buildVictorianDioramaShell,
  buildVictorianExitDoor,
  ExitDoorRig,
  VictorianShell,
} from './architectureAAA';
import {
  getPhotogrammetryMaterial,
  loadVictorianHdri,
  mountRealProp,
  prewarmVictorianAssets,
} from './assetLibrary';
import { PawSurface, soundEngine } from './audio';
import {
  animateCatRig,
  CatRig,
  createCatRig,
  getCatPostureState,
  setCatCarriedKey,
  setCatEchoMode,
  triggerCatMeowAnimation,
  triggerCatPawSwipeAnimation,
  triggerCatSquashImpulse,
} from './catModel';
import { buildEraStoryPropsRig, EraPropsRig } from './eraProps';
import { buildVictorianExterior, ExteriorRig } from './exteriorWorld';
import {
  buildKitchenRoomRig,
  createKitchenBlueprint,
  getKitchenDynamicPlatforms,
  getKitchenSolidColliders,
  getKitchenStaticPlatforms,
  KITCHEN_PANTRY_POS,
  KitchenRoomRig,
} from './kitchenRoom';
import {
  buildMusicRoomRig,
  createMusicBlueprint,
  getMusicDynamicPlatforms,
  getMusicSolidColliders,
  getMusicStaticPlatforms,
  MUSIC_DOOR_POS,
  MUSIC_KEYBOARD_D,
  MUSIC_KEYBOARD_POS,
  MUSIC_KEYBOARD_TOP_Y,
  MUSIC_KEYBOARD_W,
  MUSIC_PIANO_CENTER,
  MUSIC_RUG_CENTER,
  MUSIC_RUG_HALF_D,
  MUSIC_RUG_HALF_W,
  MUSIC_TURNTABLE_POS,
  MUSIC_TURNTABLE_TOP_Y,
  MusicRoomRig,
} from './musicRoom';
import {
  applyPuzzleInteraction,
  evaluateSpontaneousContact,
  findProximityInteractable,
  ProximityInteractTarget,
  resolveCircleRectCollision,
} from './puzzleLogic';
import {
  BoundVictorianChestRig,
  buildBoundVictorianChestRig,
  buildCenturyVineOvergrowthRig,
  buildLowSideTable,
  buildReactiveTeaSetRig,
  buildTerracottaVinePotRig,
  buildWoodenBoxAndKeyRig,
  CenturyVineOvergrowthRig,
  ReactiveTeaSetRig,
  TerracottaVinePotRig,
  WoodenBoxAndKeyRig,
} from './puzzleProps';
import { createInitialRoomState, createVictorianParlorBlueprint } from './roomGenerator';
import {
  buildStudyRoomRig,
  createStudyBlueprint,
  getStudyLadderPlatforms,
  getStudySaggingPlatforms,
  getStudySolidColliders,
  getStudyStaticPlatforms,
  LADDER_STOP_X,
  STUDY_BAY_TOP_Y,
  STUDY_BOOKCASE_Z,
  STUDY_DESK_POS,
  STUDY_DESK_TOP_Y,
  STUDY_DOOR_POS,
  STUDY_RAIL_Z,
  STUDY_ROPE_POS,
  StudyRoomRig,
} from './studyRoom';
import {
  createCobwebTexture,
  createContactShadowTexture,
  createFadedBurgundyRugTexture,
  createFloorAoTexture,
  createMoonlightPoolTexture,
  createPortraitTexture,
  createSoftGlowTexture,
} from './textures';
import {
  CatActorState,
  CatId,
  FloatingInteractPrompt,
  GameHudSnapshot,
  PuzzleInteractId,
  RoomBlueprint,
  RoomId,
  RoomRuntimeState,
  RunMode,
  TimelineYear,
  WebRTCMessage,
} from './types';
import {
  buildVelvetCurtains,
  buildVictorianWindowBay,
  VictorianGradeShader,
} from './worldArt';

// Reusable math scratchpad (zero GC inside animation loop)
const _camTargetPos = new THREE.Vector3();
const _camLookTarget = new THREE.Vector3();
const _camLookCurrent = new THREE.Vector3();
const _forward = new THREE.Vector3();
const _right = new THREE.Vector3();
const _worldUp = new THREE.Vector3(0, 1, 0);

// Palette constants for smooth 1920 (warm amber) <-> 2022 (cool midnight blue & moonlight) crossfade
const BG_1920 = new THREE.Color(0x160f0b);
const BG_2022 = new THREE.Color(0x040915);
const KEY_1920 = new THREE.Color(0xf6b968);
const KEY_2022 = new THREE.Color(0x74b0ff);
const HEMI_SKY_1920 = new THREE.Color(0xd29758);
const HEMI_SKY_2022 = new THREE.Color(0x31548e);
const HEMI_GND_1920 = new THREE.Color(0x2d1b10);
const HEMI_GND_2022 = new THREE.Color(0x09101f);
const RIM_1920 = new THREE.Color(0xf59e3d);
const RIM_2022 = new THREE.Color(0x88c2ff);
const FLOOR_TINT_1920 = new THREE.Color(0xba9c7e);
const FLOOR_TINT_2022 = new THREE.Color(0x6c809e);
const WALL_TINT_1920 = new THREE.Color(0xa68e78);
const WALL_TINT_2022 = new THREE.Color(0x637694);
const RUG_TINT_1920 = new THREE.Color(0xe6cdc3);
const RUG_TINT_2022 = new THREE.Color(0xb6bcc9);
const RUG_BORDER_1920 = new THREE.Color(0x6e3a40);
const RUG_BORDER_2022 = new THREE.Color(0x524c58);
const DUST_1920 = new THREE.Color(0xffd999);
const DUST_2022 = new THREE.Color(0xb2d8ff);
const EMBER_1920 = new THREE.Color(0x3a1c10);
const ASH_2022 = new THREE.Color(0x575d68);
const AGED_FURNITURE_TINT = new THREE.Color(0x96a6bc);
const WALNUT_1920 = new THREE.Color(0x261710);
const WALNUT_2022 = new THREE.Color(0x222630);
const PILASTER_1920 = new THREE.Color(0x352b24);
const PILASTER_2022 = new THREE.Color(0x2e3542);

// Responsive feline jump constants (snappy arc, never lunar!)
const JUMP_ANTICIPATION_SEC = 0.05; // ~50ms crouch anticipation before takeoff
const COYOTE_TIME_SEC = 0.12; // 120ms coyote time on furniture ledges
const JUMP_BUFFER_SEC = 0.1; // subtle input buffer right before landing
const JUMP_VELOCITY = 7.65;
const GRAVITY_UP = 23.5;
const GRAVITY_UP_CUT = 32.0;
const GRAVITY_DOWN = 37.5; // ~1.6x stronger descent than ascent

interface FurniturePlatform {
  x: number;
  z: number;
  w: number;
  d: number;
  topY: number;
}

interface JumpControlState {
  coyoteTimer: number;
  jumpBufferTimer: number;
  anticipationTimer: number;
  anticipationActive: boolean;
  supportY: number;
}

interface DustPuffParticle {
  sprite: THREE.Sprite;
  vx: number;
  vy: number;
  vz: number;
  age: number;
  maxAge: number;
  baseScale: number;
}

interface AgeableMaterialEntry {
  mat: THREE.MeshStandardMaterial;
  baseColor: THREE.Color;
  baseRoughness: number;
}

function detectSoftwareGl(): boolean {
  try {
    const canvas = document.createElement('canvas');
    const gl = canvas.getContext('webgl2') || canvas.getContext('webgl');
    if (!gl) return true;
    const ext = gl.getExtension('WEBGL_debug_renderer_info');
    const param = ext ? ext.UNMASKED_RENDERER_WEBGL : gl.RENDERER;
    const gpu = String(gl.getParameter(param) || '');
    gl.getExtension('WEBGL_lose_context')?.loseContext();
    return /SwiftShader|llvmpipe|softpipe|Software|Basic Render/i.test(gpu);
  } catch {
    return true;
  }
}

function disposeObjectTree(obj: THREE.Object3D) {
  obj.traverse((child) => {
    if (child.userData?.sharedAsset) return;
    const mesh = child as THREE.Mesh;
    if (mesh.geometry) {
      mesh.geometry.dispose();
    }
    if (mesh.material) {
      const mats = Array.isArray(mesh.material) ? mesh.material : [mesh.material];
      mats.forEach((m) => {
        if (m.userData?.sharedAsset) return;
        const std = m as THREE.MeshStandardMaterial;
        if (std.map && !std.map.userData?.sharedAsset) std.map.dispose();
        if (std.bumpMap && !std.bumpMap.userData?.sharedAsset) std.bumpMap.dispose();
        if (std.normalMap && !std.normalMap.userData?.sharedAsset) std.normalMap.dispose();
        if (std.roughnessMap && !std.roughnessMap.userData?.sharedAsset) std.roughnessMap.dispose();
        if (std.emissiveMap && !std.emissiveMap.userData?.sharedAsset) std.emissiveMap.dispose();
        m.dispose();
      });
    }
  });
}

function buildOrnateCandelabra(glowTex: THREE.CanvasTexture): {
  group: THREE.Group;
  flames: THREE.Object3D[];
} {
  const group = new THREE.Group();
  const flames: THREE.Object3D[] = [];

  const brassMat = new THREE.MeshStandardMaterial({
    color: 0x987238,
    metalness: 0.84,
    roughness: 0.32,
  });
  const darkIronMat = new THREE.MeshStandardMaterial({
    color: 0x221d1a,
    metalness: 0.78,
    roughness: 0.44,
  });
  const waxMat = new THREE.MeshStandardMaterial({
    color: 0xf2e7d3,
    roughness: 0.8,
  });
  const flameMat = new THREE.MeshBasicMaterial({
    color: 0xffe4a0,
  });

  const basePts = [
    new THREE.Vector2(0.0, 0.0),
    new THREE.Vector2(0.22, 0.0),
    new THREE.Vector2(0.2, 0.055),
    new THREE.Vector2(0.12, 0.13),
    new THREE.Vector2(0.06, 0.22),
    new THREE.Vector2(0.04, 0.8),
    new THREE.Vector2(0.07, 0.88),
    new THREE.Vector2(0.038, 0.96),
    new THREE.Vector2(0.034, 1.48),
    new THREE.Vector2(0.085, 1.54),
    new THREE.Vector2(0.0, 1.54),
  ];
  const stand = new THREE.Mesh(new THREE.LatheGeometry(basePts, 16), brassMat);
  stand.castShadow = true;
  group.add(stand);

  [-1, 1].forEach((side) => {
    const curve = new THREE.CatmullRomCurve3([
      new THREE.Vector3(0, 1.32, 0),
      new THREE.Vector3(side * 0.15, 1.26, 0),
      new THREE.Vector3(side * 0.27, 1.4, 0),
      new THREE.Vector3(side * 0.29, 1.5, 0),
    ]);
    const arm = new THREE.Mesh(new THREE.TubeGeometry(curve, 14, 0.017, 8, false), darkIronMat);
    group.add(arm);

    const cup = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.034, 0.042, 12), brassMat);
    cup.position.set(side * 0.29, 1.51, 0);
    group.add(cup);
  });

  const candleSpecs = [
    { x: 0, y: 1.54, h: 0.25 },
    { x: -0.29, y: 1.52, h: 0.2 },
    { x: 0.29, y: 1.52, h: 0.22 },
  ];
  for (const c of candleSpecs) {
    const wax = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.027, c.h, 10), waxMat);
    wax.position.set(c.x, c.y + c.h / 2, 0);
    group.add(wax);

    const flame = new THREE.Mesh(new THREE.SphereGeometry(0.024, 8, 8), flameMat);
    flame.scale.set(0.75, 1.7, 0.75);
    flame.position.set(c.x, c.y + c.h + 0.04, 0);
    group.add(flame);
    flames.push(flame);

    const halo = new THREE.Sprite(
      new THREE.SpriteMaterial({
        map: glowTex,
        color: 0xffa63d,
        transparent: true,
        opacity: 0.44,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      }),
    );
    halo.position.set(c.x, c.y + c.h + 0.045, 0);
    halo.scale.set(0.46, 0.46, 1);
    group.add(halo);
    flames.push(halo);
  }

  return { group, flames };
}

interface DynamicMeshRefs {
  floorMat?: THREE.MeshPhysicalMaterial;
  wallMat?: THREE.MeshPhysicalMaterial;
  rugMat?: THREE.MeshStandardMaterial;
  rugBorderMat?: THREE.MeshStandardMaterial;
  shell?: VictorianShell;
  exitDoor?: ExitDoorRig;
  exterior?: ExteriorRig;
  terracottaVinePot?: TerracottaVinePotRig;
  centuryVineOvergrowth?: CenturyVineOvergrowthRig;
  woodenBoxAndKey?: WoodenBoxAndKeyRig;
  chest?: BoundVictorianChestRig;
  teaSet?: ReactiveTeaSetRig;
  studyRoom?: StudyRoomRig;
  kitchenRoom?: KitchenRoomRig;
  musicRoom?: MusicRoomRig;
  eraProps?: EraPropsRig;
  candleLights: THREE.PointLight[];
  candleFlames: THREE.Object3D[];
  moonLights: THREE.PointLight[];
  moonShaftMats: THREE.MeshBasicMaterial[];
  moonPoolMats: THREE.MeshBasicMaterial[];
  lampLights: THREE.PointLight[];
  cobwebs: THREE.Mesh[];
  agedMaterials: AgeableMaterialEntry[];
  furniturePlatforms: FurniturePlatform[];
  dustPoints?: THREE.Points;
  dustMat?: THREE.PointsMaterial;
}

interface AcousticRingVisual {
  mesh: THREE.Mesh;
  age: number;
  maxAge: number;
  expandTo: number;
  baseOpacity: number;
}

export interface EngineCallbacks {
  onHudUpdate: (snapshot: GameHudSnapshot) => void;
  onFloatingPromptFrame: (prompt: FloatingInteractPrompt | null) => void;
  onTimelineShift?: (year: TimelineYear) => void;
  onRoomCompleted: (roomId: RoomId) => void;
  onSendMessage: (msg: WebRTCMessage) => void;
}

export class NyxSolSceneEngine {
  private container: HTMLElement;
  private callbacks: EngineCallbacks;
  private isSoftwareGl: boolean;
  private renderer: THREE.WebGLRenderer;
  private composer: EffectComposer | null = null;
  private gradePass: ShaderPass | null = null;
  private scene: THREE.Scene;
  private camera: THREE.PerspectiveCamera;
  private maxAnisotropy: number;
  private contactShadowTex: THREE.CanvasTexture;
  private softGlowTex: THREE.CanvasTexture;

  // Lighting rig (smoothly crossfaded between 1920 warm amber & 2022 cool moonlight)
  private keyLight: THREE.DirectionalLight;
  private hemiLight: THREE.HemisphereLight;
  private rimLight: THREE.DirectionalLight;
  private timelineBlend = 0; // 0 = 1920 (Sol, warm amber), 1 = 2022 (Nyx, cool midnight blue)
  private timelineShiftTimer = 0;
  private timelineShiftTo1920 = true;

  // Persistent Victorian Parlor Diorama groups
  private roomGroup: THREE.Group;
  private ringGroup: THREE.Group;

  // Cat rigs & actor states
  private nyxRig: CatRig;
  private solRig: CatRig;
  private nyxState: CatActorState;
  private solState: CatActorState;
  private nyxJump: JumpControlState = {
    coyoteTimer: 0,
    jumpBufferTimer: 0,
    anticipationTimer: 0,
    anticipationActive: false,
    supportY: 0,
  };
  private solJump: JumpControlState = {
    coyoteTimer: 0,
    jumpBufferTimer: 0,
    anticipationTimer: 0,
    anticipationActive: false,
    supportY: 0,
  };
  private nyxTurnRate = 0;
  private solTurnRate = 0;
  private remoteTargetPos = new THREE.Vector3();
  private remoteTargetRotY = 0;
  private hasRemotePose = false;

  // Multi-room & Run state ('room1' = Il Salotto, 'room2' = Lo Studio)
  private inLobby = true;
  private mode: RunMode = 'local';
  private controlledCat: CatId = 'sol';
  private currentRoomId: RoomId = 'room1';
  private builtRoomId: RoomId = 'room1';
  private blueprint: RoomBlueprint;
  private roomState: RoomRuntimeState;
  private refs: DynamicMeshRefs = {
    candleLights: [],
    candleFlames: [],
    moonLights: [],
    moonShaftMats: [],
    moonPoolMats: [],
    lampLights: [],
    cobwebs: [],
    agedMaterials: [],
    furniturePlatforms: [],
  };
  private acousticRings: AcousticRingVisual[] = [];
  private dustPuffs: DustPuffParticle[] = [];

  // Input & loop state
  private keys = new Set<string>();
  private inputLocked = false;
  private roomClearedTriggered = false;
  private doorOpenDelayTimer = -1;
  // Spontaneous physical contact & progressive rope-scratch state (zero [E] key!)
  private activeProximity: ProximityInteractTarget | null = null;
  private activeContactId: PuzzleInteractId | null = null;
  private contactHoldSec = 0;
  private contactCharge = 0;
  private ropeFrayProgress = 0; // Room 2 ladder rope (persists if Sol walks away!)
  private ropeScratching = false;
  private chestRopeFrayProgress = 0; // Room 1 chest rope (persists if Sol walks away!)
  private chestRopeScratching = false;
  private tasselFrayProgress = 0; // Room 4 gold curtain tassel (persists if Sol walks away!)
  private tasselScratching = false;
  private lastPianoKeyIndex = -1;
  private pianoKeyCooldown = 0;
  private turntableBumpCooldown = 0;
  private brokenStringCooldown = 0;
  private ropeScratchStrokeTimer = 0;
  private woodenBoxLanded = false;
  private chestOpenedTimer = 0;
  private chestBlockedCooldown = 0;
  private humanReactionCooldown = 0;
  private solMeowAlertTimer = 0;
  private solMeowAlertTarget = new THREE.Vector3();
  private hudEmitAccum = 0;
  private poseSendAccum = 0;
  private stateSendAccum = 0;
  private stateDirty = false;
  private clock = new THREE.Clock();
  private elapsed = 0;
  private frameId = 0;
  private disposed = false;

  private boundKeyDown: (e: KeyboardEvent) => void;
  private boundKeyUp: (e: KeyboardEvent) => void;
  private boundResize: () => void;
  private boundContextLost: (e: Event) => void;

  constructor(container: HTMLElement, callbacks: EngineCallbacks) {
    this.container = container;
    this.callbacks = callbacks;
    this.isSoftwareGl = detectSoftwareGl();

    const initW = container.clientWidth || window.innerWidth;
    const initH = container.clientHeight || window.innerHeight;

    this.renderer = new THREE.WebGLRenderer({
      antialias: !this.isSoftwareGl,
      powerPreference: 'high-performance',
    });
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.02;
    this.renderer.setPixelRatio(
      this.isSoftwareGl ? 1 : Math.min(window.devicePixelRatio || 1, 2),
    );
    this.renderer.shadowMap.enabled = !this.isSoftwareGl;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    this.renderer.setSize(initW, initH);
    container.appendChild(this.renderer.domElement);

    this.maxAnisotropy = Math.min(8, this.renderer.capabilities.getMaxAnisotropy());

    this.scene = new THREE.Scene();
    this.scene.background = BG_1920.clone();
    this.scene.fog = new THREE.FogExp2(BG_1920.getHex(), 0.018);

    // Subtle procedural studio reflections while Victorian HDRI streams in
    const pmrem = new THREE.PMREMGenerator(this.renderer);
    this.scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.06).texture;
    this.scene.environmentIntensity = 0.45;
    pmrem.dispose();

    // Clean semi-isometric 3/4 diorama lens (34° FOV eliminates wide-angle distortion!)
    this.camera = new THREE.PerspectiveCamera(34, initW / initH, 0.2, 95);
    this.camera.position.set(9.2, 10.6, 12.6);
    _camLookCurrent.set(-0.2, 0.65, -0.35);
    this.camera.lookAt(_camLookCurrent);

    // Clean filmic grading pipeline (no sci-fi bloom glare!)
    if (!this.isSoftwareGl) {
      const composer = new EffectComposer(this.renderer);
      composer.addPass(new RenderPass(this.scene, this.camera));
      composer.addPass(new OutputPass());
      const gradePass = new ShaderPass(VictorianGradeShader);
      composer.addPass(gradePass);
      this.composer = composer;
      this.gradePass = gradePass;
    }

    // Balanced warm/cool 3-point lighting rig (smoothly shifts between 1920 & 2022)
    this.hemiLight = new THREE.HemisphereLight(HEMI_SKY_1920, HEMI_GND_1920, 0.64);
    this.scene.add(this.hemiLight);

    this.keyLight = new THREE.DirectionalLight(KEY_1920, 1.32);
    this.keyLight.position.set(6.5, 13.5, 4.5);
    this.keyLight.castShadow = !this.isSoftwareGl;
    this.keyLight.shadow.mapSize.set(1024, 1024);
    this.keyLight.shadow.camera.near = 1;
    this.keyLight.shadow.camera.far = 36;
    this.keyLight.shadow.camera.left = -10;
    this.keyLight.shadow.camera.right = 10;
    this.keyLight.shadow.camera.top = 10;
    this.keyLight.shadow.camera.bottom = -10;
    this.keyLight.shadow.bias = -0.0004;
    this.keyLight.shadow.normalBias = 0.025;
    this.scene.add(this.keyLight);

    this.rimLight = new THREE.DirectionalLight(RIM_1920, 0.56);
    this.rimLight.position.set(-7.5, 7.5, -7.5);
    this.scene.add(this.rimLight);

    this.contactShadowTex = createContactShadowTexture();
    this.softGlowTex = createSoftGlowTexture();

    this.roomGroup = new THREE.Group();
    this.ringGroup = new THREE.Group();
    this.scene.add(this.roomGroup);
    this.scene.add(this.ringGroup);

    // Sculpted feline rigs (untouched catModel.ts!)
    this.nyxRig = createCatRig('nyx', this.contactShadowTex);
    this.solRig = createCatRig('sol', this.contactShadowTex);
    this.scene.add(this.nyxRig.root);
    this.scene.add(this.solRig.root);

    // Build the single handcrafted Victorian Parlor diorama immediately
    this.blueprint = createVictorianParlorBlueprint();
    this.roomState = createInitialRoomState();
    this.nyxState = this.makeDefaultCat('nyx', -0.95, 1.3, 0.35);
    this.solState = this.makeDefaultCat('sol', 0.95, 1.3, -0.35);

    prewarmVictorianAssets(this.renderer, this.maxAnisotropy);
    this.applyHdriEnvironment();
    this.buildVictorianParlor3D(this.blueprint);

    if (!this.isSoftwareGl) {
      this.renderer.compile(this.scene, this.camera);
    }

    this.boundKeyDown = this.onKeyDown.bind(this);
    this.boundKeyUp = this.onKeyUp.bind(this);
    this.boundResize = this.onResize.bind(this);
    this.boundContextLost = (e: Event) => e.preventDefault();

    window.addEventListener('keydown', this.boundKeyDown);
    window.addEventListener('keyup', this.boundKeyUp);
    window.addEventListener('resize', this.boundResize);
    this.renderer.domElement.addEventListener('webglcontextlost', this.boundContextLost);

    this.clock.start();
    this.tick();
  }

  private makeDefaultCat(id: CatId, x: number, z: number, rotY = 0): CatActorState {
    return {
      id,
      x,
      y: 0,
      z,
      rotY,
      vx: 0,
      vy: 0,
      vz: 0,
      speed: 0,
      grounded: true,
      inVent: false,
      abilityActive: false,
    };
  }

  private applyHdriEnvironment() {
    void loadVictorianHdri(this.renderer)
      .then((hdri) => {
        if (this.disposed) return;
        this.scene.environment = hdri.envMap;
        this.scene.environmentIntensity = 0.56;
      })
      .catch((err) => {
        console.warn('HDRI load fallback:', err);
      });
  }

  private resetPuzzleVisuals() {
    this.refs.terracottaVinePot?.reset();
    this.refs.centuryVineOvergrowth?.reset();
    this.refs.woodenBoxAndKey?.reset();
    this.refs.chest?.reset();
    this.refs.teaSet?.reset();
    this.refs.studyRoom?.reset(this.roomState.ladderStop, this.roomState.ropeCut);
    this.refs.kitchenRoom?.reset();
    this.refs.musicRoom?.reset(
      this.roomState.musicCurtainDropped,
      this.roomState.musicMetronomeWedged,
    );
    this.refs.eraProps?.reset();
    this.doorOpenDelayTimer = -1;
    this.activeProximity = null;
    this.activeContactId = null;
    this.contactHoldSec = 0;
    this.contactCharge = 0;
    this.ropeFrayProgress = this.roomState.ropeCut ? 1 : 0;
    this.ropeScratching = false;
    this.chestRopeFrayProgress = this.roomState.chestRopeCut ? 1 : 0;
    this.chestRopeScratching = false;
    this.tasselFrayProgress = this.roomState.musicCurtainDropped ? 1 : 0;
    this.tasselScratching = false;
    this.lastPianoKeyIndex = -1;
    this.pianoKeyCooldown = 0;
    this.turntableBumpCooldown = 0;
    this.brokenStringCooldown = 0;
    this.ropeScratchStrokeTimer = 0;
    this.woodenBoxLanded = this.roomState.woodenBoxDropped;
    this.chestOpenedTimer = this.roomState.chestOpened ? 1 : 0;
    this.chestBlockedCooldown = 0;
    this.humanReactionCooldown = 0;
    this.solMeowAlertTimer = 0;
    setCatCarriedKey(this.nyxRig, 'none');
    setCatCarriedKey(this.solRig, 'none');
  }

  private ensureRoomBuilt(roomId: RoomId) {
    if (this.builtRoomId === roomId) return;
    this.builtRoomId = roomId;
    if (roomId === 'room2') {
      this.blueprint = createStudyBlueprint();
      this.buildStudyRoom3D(this.blueprint);
    } else if (roomId === 'room3') {
      this.blueprint = createKitchenBlueprint();
      this.buildKitchenRoom3D(this.blueprint);
    } else if (roomId === 'room4') {
      this.blueprint = createMusicBlueprint();
      this.buildMusicRoom3D(this.blueprint);
    } else {
      this.blueprint = createVictorianParlorBlueprint();
      this.buildVictorianParlor3D(this.blueprint);
    }
  }

  public showLobby() {
    this.inLobby = true;
    this.inputLocked = false;
    this.keys.clear();
    this.clearAcousticRings();
    this.controlledCat = 'sol';
    this.currentRoomId = 'room1';
    this.ensureRoomBuilt('room1');
    this.roomState = createInitialRoomState('room1');
    this.roomClearedTriggered = false;
    this.resetPuzzleVisuals();
    setCatEchoMode(this.nyxRig, false);
    setCatEchoMode(this.solRig, false);
    this.nyxState = this.makeDefaultCat('nyx', -0.95, 1.3, 0.35);
    this.solState = this.makeDefaultCat('sol', 0.95, 1.3, -0.35);
    this.resetJumpState(this.nyxJump);
    this.resetJumpState(this.solJump);
    this.callbacks.onFloatingPromptFrame(null);
    soundEngine.setLobbyState(true);
  }

  public startRoom(
    roomId: RoomId,
    mode: RunMode,
    controlledCat: CatId,
    incomingState?: RoomRuntimeState,
  ) {
    this.inLobby = false;
    this.mode = mode;
    this.controlledCat = controlledCat;
    this.currentRoomId = roomId;
    this.ensureRoomBuilt(roomId);
    this.roomState = incomingState
      ? { ...createInitialRoomState(roomId), ...JSON.parse(JSON.stringify(incomingState)), roomId }
      : createInitialRoomState(roomId);
    this.roomClearedTriggered = false;
    this.hasRemotePose = false;
    this.keys.clear();
    this.clearAcousticRings();
    this.resetPuzzleVisuals();

    this.solState = this.makeDefaultCat(
      'sol',
      this.blueprint.spawnSol.x,
      this.blueprint.spawnSol.z,
      Math.PI,
    );
    this.nyxState = this.makeDefaultCat(
      'nyx',
      this.blueprint.spawnNyx.x,
      this.blueprint.spawnNyx.z,
      Math.PI,
    );
    this.resetJumpState(this.solJump);
    this.resetJumpState(this.nyxJump);
    this.solRig.root.position.set(this.solState.x, 0, this.solState.z);
    this.nyxRig.root.position.set(this.nyxState.x, 0, this.nyxState.z);

    this.timelineBlend = controlledCat === 'sol' ? 0 : 1;
    this.timelineShiftTimer = 0;
    soundEngine.unlock();
    soundEngine.setRoomContext(roomId, this.getActiveYear());
    soundEngine.setStudyClockRestored(!!this.roomState.counterweightFreed);
    this.emitHud();
  }

  public startParlor(
    mode: RunMode,
    controlledCat: CatId,
    incomingState?: RoomRuntimeState,
  ) {
    this.startRoom('room1', mode, controlledCat, incomingState);
  }

  private resetJumpState(js: JumpControlState) {
    js.coyoteTimer = 0;
    js.jumpBufferTimer = 0;
    js.anticipationTimer = 0;
    js.anticipationActive = false;
    js.supportY = 0;
  }

  public setInputLocked(locked: boolean) {
    this.inputLocked = locked;
    if (locked) {
      this.keys.clear();
    }
  }

  public getRoomStateSnapshot(): RoomRuntimeState {
    return JSON.parse(JSON.stringify(this.roomState));
  }

  public getActiveYear(): TimelineYear {
    return this.controlledCat === 'sol' ? '1956' : '2056';
  }

  public switchLocalCat() {
    if (this.mode !== 'local' || this.inLobby || this.inputLocked) return;
    const prevJump = this.controlledCat === 'sol' ? this.solJump : this.nyxJump;
    prevJump.anticipationActive = false;
    prevJump.jumpBufferTimer = 0;
    this.controlledCat = this.controlledCat === 'sol' ? 'nyx' : 'sol';
    const year = this.getActiveYear();
    this.timelineShiftTo1920 = year === '1956';
    this.timelineShiftTimer = 0.3;
    this.callbacks.onTimelineShift?.(year);
    soundEngine.playTimelineShift(year);
    soundEngine.setTimelineAmbience(year);
    this.emitHud();
  }

  private trigger1956HumanReaction() {
    if (this.inLobby || this.controlledCat !== 'sol' || this.timelineBlend >= 0.5) return;
    if (this.humanReactionCooldown > 0) return;
    this.humanReactionCooldown = 4.8;
    this.refs.eraProps?.triggerHumanAttention();
    soundEngine.playHumanDomesticReaction();
  }

  public triggerMeow() {
    if (this.inLobby || this.inputLocked) return;
    const cat = this.getActiveCatState();
    this.performMeowFeedback(cat.id, cat.x, cat.y, cat.z);
    if (this.mode !== 'local') {
      this.callbacks.onSendMessage({
        type: 'cat:meow',
        catId: cat.id,
        x: cat.x,
        z: cat.z,
      });
    }
  }

  private performMeowFeedback(catId: CatId, x: number, y: number, z: number) {
    soundEngine.playMeow(catId);
    triggerCatMeowAnimation(catId === 'nyx' ? this.nyxRig : this.solRig);
    // Luminous cross-era echo ring visible in BOTH 1956 & 2056
    this.spawnMeowEchoRing(catId, x, y, z);
    // Only Sol perceives Nyx's meow across the century (humans in 1956 remain oblivious!)
    if (catId === 'nyx') {
      this.solMeowAlertTimer = 2.6;
      this.solMeowAlertTarget.set(x, y, z);
    }
  }

  private commitSpontaneousInteraction(cat: CatActorState, targetId: PuzzleInteractId) {
    const rig = cat.id === 'nyx' ? this.nyxRig : this.solRig;

    // Room 1 physical feedback when Nyx tries the brass key while the chest is still tied with hemp rope!
    if (targetId === 'chest_unlock' && !this.roomState.chestRopeCut) {
      if (this.chestBlockedCooldown <= 0) {
        this.chestBlockedCooldown = 1.15;
        triggerCatPawSwipeAnimation(rig);
        triggerCatSquashImpulse(rig, 0.92, -1.2);
        this.refs.chest?.triggerBlockedRattle();
        soundEngine.playChestBlockedRattle();
      }
      return;
    }

    // Appropriate spontaneous feline micro-animation (paw swipe, pickup dip, recoil)
    if (
      targetId === 'brass_key_pickup' ||
      targetId === 'door_key_pickup' ||
      targetId === 'study_notebook' ||
      targetId === 'kitchen_key_pickup' ||
      targetId === 'music_key_pickup'
    ) {
      triggerCatSquashImpulse(rig, 1.07, 1.1);
    } else {
      triggerCatPawSwipeAnimation(rig);
      triggerCatSquashImpulse(rig, 1.13, 2.0);
    }

    if (this.mode === 'coop-guest') {
      this.callbacks.onSendMessage({
        type: 'puzzle:interact',
        catId: cat.id,
        targetId,
      });
      this.playInteractionLocalFeedback(targetId);
    } else {
      const ok = applyPuzzleInteraction(this.roomState, cat.id, targetId);
      if (ok) {
        this.onPuzzleStepTriggered(targetId);
        this.stateDirty = true;
      }
    }
  }

  private playInteractionLocalFeedback(targetId: PuzzleInteractId) {
    if (targetId === 'water_pitcher') {
      soundEngine.playPawNudge(320);
    } else if (targetId === 'chest_rope') {
      soundEngine.playRopeScratchSnap();
      this.refs.chest?.emitRopeFiberBurst(1.8);
    } else if (targetId === 'wooden_box') {
      soundEngine.playPawNudge(360);
    } else if (targetId === 'brass_key_pickup') {
      soundEngine.playKeyPickup('brass');
    } else if (targetId === 'chest_unlock') {
      soundEngine.playLatchUnlock();
    } else if (targetId === 'door_key_pickup') {
      soundEngine.playKeyPickup('iron');
    } else if (targetId === 'parlor_door_unlock') {
      soundEngine.playDoorKeyUnlock();
    } else if (targetId === 'study_rope') {
      soundEngine.playRopeScratchSnap();
      window.setTimeout(() => soundEngine.playLadderRoll(), 220);
    } else if (targetId === 'study_notebook') {
      soundEngine.playNotebookEcho();
    } else if (targetId === 'study_red_book') {
      soundEngine.playPawNudge(340);
    } else if (targetId === 'study_counterweight') {
      soundEngine.playCounterweightSwat();
    } else if (targetId === 'kitchen_latch') {
      soundEngine.playWoodLatchClick();
    } else if (targetId === 'kitchen_jar_1' || targetId === 'kitchen_jar_2') {
      soundEngine.playPawNudge(340);
    } else if (targetId === 'kitchen_key_pickup') {
      soundEngine.playKeyPickup('brass');
    } else if (targetId === 'kitchen_window_unlock') {
      soundEngine.playServiceWindowUnlock();
    } else if (targetId === 'music_tassel') {
      soundEngine.playRopeScratchSnap();
      this.refs.musicRoom?.emitTasselThreadBurst(1.9);
      window.setTimeout(() => soundEngine.playCurtainDrop(), 160);
    } else if (targetId === 'music_metronome') {
      soundEngine.playMetronomeRoll();
    } else if (targetId === 'music_key_pickup') {
      soundEngine.playKeyPickup('brass');
    } else if (targetId === 'music_door_unlock') {
      soundEngine.playDoorKeyUnlock();
    }
  }

  private onPuzzleStepTriggered(targetId: PuzzleInteractId) {
    // --- ROOM 1 (100% Physical, Zero Magic / Zero Resonance Beams) ---
    if (targetId === 'water_pitcher') {
      soundEngine.playPawNudge(320);
    } else if (targetId === 'chest_rope') {
      soundEngine.playRopeScratchSnap();
      this.refs.chest?.emitRopeFiberBurst(1.8);
    } else if (targetId === 'wooden_box') {
      soundEngine.playPawNudge(360);
    } else if (targetId === 'brass_key_pickup') {
      soundEngine.playKeyPickup('brass');
    } else if (targetId === 'chest_unlock') {
      this.chestOpenedTimer = 0;
      soundEngine.playLatchUnlock();
    } else if (targetId === 'door_key_pickup') {
      soundEngine.playKeyPickup('iron');
    } else if (targetId === 'parlor_door_unlock') {
      soundEngine.playDoorKeyUnlock();
    } else if (targetId === 'study_rope') {
      soundEngine.playRopeScratchSnap();
      window.setTimeout(() => soundEngine.playLadderRoll(), 220);
      this.refs.studyRoom?.emitRopeFiberBurst(1.8);
      this.spawnResonanceWave(STUDY_ROPE_POS.x + 0.35, STUDY_RAIL_Z, 0xffd078, 3.4, 0.9, 0.72, 0.08);
    } else if (targetId === 'study_notebook') {
      soundEngine.playNotebookEcho();
      this.refs.studyRoom?.triggerNotebookEchoArc();
      this.spawnResonanceWave(
        LADDER_STOP_X.left,
        STUDY_BOOKCASE_Z + 0.08,
        0x8cd6ff,
        3.2,
        1.05,
        0.78,
        STUDY_BAY_TOP_Y + 0.08,
      );
      this.spawnResonanceWave(
        LADDER_STOP_X.right,
        STUDY_BOOKCASE_Z + 0.04,
        0xff8872,
        2.8,
        1.15,
        0.72,
        STUDY_BAY_TOP_Y + 0.08,
      );
    } else if (targetId === 'study_red_book') {
      soundEngine.playPawNudge(340);
      this.spawnResonanceWave(
        LADDER_STOP_X.right + 0.11,
        STUDY_BOOKCASE_Z + 0.04,
        0xffba64,
        2.6,
        0.85,
        0.68,
        STUDY_BAY_TOP_Y + 0.08,
      );
    } else if (targetId === 'study_counterweight') {
      soundEngine.playCounterweightSwat();
      this.refs.studyRoom?.triggerClockChimeGlow();
      this.spawnResonanceWave(
        LADDER_STOP_X.center,
        STUDY_BOOKCASE_Z + 0.52,
        0xffd272,
        3.6,
        1.1,
        0.8,
        STUDY_BAY_TOP_Y + 0.08,
      );
    } else if (targetId === 'kitchen_latch') {
      soundEngine.playWoodLatchClick();
    } else if (targetId === 'kitchen_jar_1' || targetId === 'kitchen_jar_2') {
      soundEngine.playPawNudge(340);
    } else if (targetId === 'kitchen_key_pickup') {
      soundEngine.playKeyPickup('brass');
    } else if (targetId === 'kitchen_window_unlock') {
      soundEngine.playServiceWindowUnlock();
    } else if (targetId === 'music_tassel') {
      soundEngine.playRopeScratchSnap();
      this.refs.musicRoom?.emitTasselThreadBurst(1.9);
      window.setTimeout(() => soundEngine.playCurtainDrop(), 160);
    } else if (targetId === 'music_metronome') {
      soundEngine.playMetronomeRoll();
    } else if (targetId === 'music_key_pickup') {
      soundEngine.playKeyPickup('brass');
    } else if (targetId === 'music_door_unlock') {
      soundEngine.playDoorKeyUnlock();
    }

    if (
      targetId === 'water_pitcher' ||
      targetId === 'chest_rope' ||
      targetId === 'study_rope' ||
      targetId === 'study_red_book' ||
      targetId === 'kitchen_latch' ||
      targetId === 'kitchen_jar_1' ||
      targetId === 'kitchen_jar_2' ||
      targetId === 'music_tassel' ||
      targetId === 'music_metronome'
    ) {
      this.trigger1956HumanReaction();
    }
  }

  public handleRemoteMessage(msg: WebRTCMessage) {
    if (msg.type === 'cat:pose') {
      const target = msg.cat.id === 'nyx' ? this.nyxState : this.solState;
      if (msg.cat.id !== this.controlledCat) {
        this.remoteTargetPos.set(msg.cat.x, msg.cat.y, msg.cat.z);
        this.remoteTargetRotY = msg.cat.rotY;
        this.hasRemotePose = true;
        target.speed = msg.cat.speed;
        target.grounded = msg.cat.grounded;
        target.inVent = false;
        target.abilityActive = false;
        target.sprinting = msg.cat.sprinting;
        target.posture = msg.cat.posture;
      }
      return;
    }

    if (msg.type === 'cat:meow') {
      const catState = msg.catId === 'nyx' ? this.nyxState : this.solState;
      this.performMeowFeedback(msg.catId, msg.x, catState.y, msg.z);
      return;
    }

    if (msg.type === 'puzzle:interact' && this.mode === 'coop-host') {
      const ok = applyPuzzleInteraction(this.roomState, msg.catId, msg.targetId);
      if (ok) {
        this.onPuzzleStepTriggered(msg.targetId);
        this.stateDirty = true;
      }
      return;
    }

    if (msg.type === 'room:state' && this.mode === 'coop-guest') {
      const prev = this.roomState;
      this.roomState = msg.state;
      if (!prev.waterSpilled && this.roomState.waterSpilled) {
        this.onPuzzleStepTriggered('water_pitcher');
      }
      if (!prev.chestRopeCut && this.roomState.chestRopeCut) {
        this.onPuzzleStepTriggered('chest_rope');
      }
      if (!prev.woodenBoxDropped && this.roomState.woodenBoxDropped) {
        this.onPuzzleStepTriggered('wooden_box');
      }
      if (!prev.hasChestKey && this.roomState.hasChestKey) {
        this.onPuzzleStepTriggered('brass_key_pickup');
      }
      if (!prev.chestOpened && this.roomState.chestOpened) {
        this.onPuzzleStepTriggered('chest_unlock');
      }
      if (!prev.hasDoorKey && this.roomState.hasDoorKey) {
        this.onPuzzleStepTriggered('door_key_pickup');
      }
      if (!prev.ropeCut && this.roomState.ropeCut) {
        this.onPuzzleStepTriggered('study_rope');
      }
      if (!prev.notebookRead && this.roomState.notebookRead) {
        this.onPuzzleStepTriggered('study_notebook');
      }
      if (!prev.redBookDropped && this.roomState.redBookDropped) {
        this.onPuzzleStepTriggered('study_red_book');
      }
      if (!prev.counterweightFreed && this.roomState.counterweightFreed) {
        this.onPuzzleStepTriggered('study_counterweight');
      }
      if (!prev.kitchenLatchOpened && this.roomState.kitchenLatchOpened) {
        this.onPuzzleStepTriggered('kitchen_latch');
      }
      if (!prev.kitchenJar1Dropped && this.roomState.kitchenJar1Dropped) {
        this.onPuzzleStepTriggered('kitchen_jar_1');
      }
      if (!prev.kitchenJar2Dropped && this.roomState.kitchenJar2Dropped) {
        this.onPuzzleStepTriggered('kitchen_jar_2');
      }
      if (!prev.hasKitchenKey && this.roomState.hasKitchenKey) {
        this.onPuzzleStepTriggered('kitchen_key_pickup');
      }
      if (!prev.musicCurtainDropped && this.roomState.musicCurtainDropped) {
        this.onPuzzleStepTriggered('music_tassel');
      }
      if (!prev.musicMetronomeWedged && this.roomState.musicMetronomeWedged) {
        this.onPuzzleStepTriggered('music_metronome');
      }
      if (!prev.hasMusicKey && this.roomState.hasMusicKey) {
        this.onPuzzleStepTriggered('music_key_pickup');
      }
      if (!prev.doorUnlocked && this.roomState.doorUnlocked) {
        if (this.currentRoomId === 'room1' || this.currentRoomId === 'room4') {
          soundEngine.playDoorKeyUnlock();
        } else if (this.currentRoomId === 'room3') {
          soundEngine.playServiceWindowUnlock();
        } else {
          soundEngine.playSuccessChord();
        }
      }
    }
  }

  private getActiveCatState(): CatActorState {
    return this.controlledCat === 'nyx' ? this.nyxState : this.solState;
  }

  private buildVictorianParlor3D(room: RoomBlueprint) {
    disposeObjectTree(this.roomGroup);
    this.roomGroup.clear();

    this.refs = {
      candleLights: [],
      candleFlames: [],
      moonLights: [],
      moonShaftMats: [],
      moonPoolMats: [],
      lampLights: [],
      cobwebs: [],
      agedMaterials: [],
      furniturePlatforms: [],
    };

    const hw = room.width / 2;
    const hd = room.depth / 2;
    const wallH = 4.15;

    // 1. Exterior balcony & moonlit rain visible through the arched North windows
    const exterior = buildVictorianExterior(room.depth);
    this.refs.exterior = exterior;
    this.roomGroup.add(exterior.group);

    // 2. Photogrammetry Aged Walnut Parquet Floor
    const floorMat = getPhotogrammetryMaterial('gothic_floor', 8, 7, this.maxAnisotropy, {
      tint: FLOOR_TINT_1920.getHex(),
      roughness: 0.7,
      metalness: 0.06,
      clearcoat: 0.28,
      clearcoatRoughness: 0.32,
      normalScale: 1.4,
    }).clone();
    floorMat.userData.sharedAsset = false;
    this.refs.floorMat = floorMat;

    const floorMesh = new THREE.Mesh(new THREE.PlaneGeometry(room.width, room.depth), floorMat);
    floorMesh.rotation.x = -Math.PI / 2;
    floorMesh.receiveShadow = true;
    this.roomGroup.add(floorMesh);

    // Subtle ground ambient occlusion along North & West walls
    const aoTex = createFloorAoTexture();
    const aoMat = new THREE.MeshBasicMaterial({
      map: aoTex,
      transparent: true,
      opacity: 0.52,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    });
    const aoDepth = 1.4;
    const aoNorth = new THREE.Mesh(new THREE.PlaneGeometry(room.width, aoDepth), aoMat);
    aoNorth.rotation.x = -Math.PI / 2;
    aoNorth.position.set(0, 0.011, -hd + aoDepth / 2);
    const aoWest = new THREE.Mesh(new THREE.PlaneGeometry(room.depth, aoDepth), aoMat);
    aoWest.rotation.order = 'YXZ';
    aoWest.rotation.y = Math.PI / 2;
    aoWest.rotation.x = -Math.PI / 2;
    aoWest.position.set(-hw + aoDepth / 2, 0.011, 0);
    this.roomGroup.add(aoNorth, aoWest);

    // 3. Photogrammetry Plaster/Stone Back Walls (North with 2 carved open arched windows + West solid wall)
    const wallMat = getPhotogrammetryMaterial('gothic_wall', 4.5, 2.0, this.maxAnisotropy, {
      tint: WALL_TINT_1920.getHex(),
      roughness: 0.88,
      metalness: 0.06,
      normalScale: 1.45,
    }).clone();
    wallMat.userData.sharedAsset = false;
    this.refs.wallMat = wallMat;

    // West full-height wall
    const westWall = new THREE.Mesh(new THREE.BoxGeometry(0.46, wallH, room.depth + 0.5), wallMat);
    westWall.position.set(-hw - 0.23, wallH / 2, 0);
    westWall.receiveShadow = true;
    westWall.castShadow = true;
    this.roomGroup.add(westWall);

    // North full-height wall with TWO carved open Gothic window bays flanking the central double doors
    const sillY = 0.92;
    const winH = 2.68;
    const winW = 2.05;
    const topY = sillY + winH;
    const winLeftX = -3.85;
    const winRightX = 3.85;
    const northZ = -hd - 0.23;

    const northGroup = new THREE.Group();
    northGroup.position.set(0, 0, northZ);

    // Continuous lower sill wall & upper header wall
    const lowWall = new THREE.Mesh(new THREE.BoxGeometry(room.width + 0.5, sillY, 0.46), wallMat);
    lowWall.position.y = sillY / 2;
    lowWall.receiveShadow = true;
    const highWall = new THREE.Mesh(
      new THREE.BoxGeometry(room.width + 0.5, wallH - topY, 0.46),
      wallMat,
    );
    highWall.position.y = topY + (wallH - topY) / 2;
    highWall.receiveShadow = true;
    northGroup.add(lowWall, highWall);

    // Three masonry piers framing the two open window bays
    const piers: [number, number][] = [
      [(-hw - 0.25 + (winLeftX - winW / 2)) / 2, Math.abs(winLeftX - winW / 2 - (-hw - 0.25))],
      [0, winRightX - winW / 2 - (winLeftX + winW / 2)],
      [(winRightX + winW / 2 + (hw + 0.25)) / 2, Math.abs(hw + 0.25 - (winRightX + winW / 2))],
    ];
    for (const [px, pw] of piers) {
      const pier = new THREE.Mesh(new THREE.BoxGeometry(pw, winH, 0.46), wallMat);
      pier.position.set(px, sillY + winH / 2, 0);
      pier.receiveShadow = true;
      pier.castShadow = true;
      northGroup.add(pier);
    }

    // Open Victorian window mullions + draped velvet curtains + cool 2022 moonlight bounce & shafts
    const moonPoolTex = createMoonlightPoolTexture();
    [winLeftX, winRightX].forEach((wx) => {
      const winBay = buildVictorianWindowBay(winW, winH, sillY);
      winBay.position.x = wx;
      northGroup.add(winBay);

      const curtains = buildVelvetCurtains();
      curtains.position.set(wx, 0, 0.3);
      northGroup.add(curtains);

      const moonBounce = new THREE.PointLight(0x7db8ff, 0.1, 13.5, 1.45);
      moonBounce.position.set(wx, 2.55, 1.75);
      northGroup.add(moonBounce);
      this.refs.moonLights.push(moonBounce);

      // Slanted cool moonlight shaft pouring through the arched window in 2022
      const shaftMat = new THREE.MeshBasicMaterial({
        map: moonPoolTex,
        color: 0x99ccff,
        transparent: true,
        opacity: 0,
        blending: THREE.AdditiveBlending,
        side: THREE.DoubleSide,
        depthWrite: false,
      });
      const shaft = new THREE.Mesh(new THREE.PlaneGeometry(winW * 0.96, 4.35), shaftMat);
      shaft.position.set(wx, 1.55, 1.85);
      shaft.rotation.x = -0.68;
      northGroup.add(shaft);
      this.refs.moonShaftMats.push(shaftMat);

      // Crisp moonlight window-mullion pool cast onto the parquet floor in 2022
      const poolMat = new THREE.MeshBasicMaterial({
        map: moonPoolTex,
        color: 0xaad4ff,
        transparent: true,
        opacity: 0,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
        polygonOffset: true,
        polygonOffsetFactor: -1,
      });
      const pool = new THREE.Mesh(new THREE.PlaneGeometry(2.55, 3.35), poolMat);
      pool.rotation.x = -Math.PI / 2;
      pool.position.set(wx, 0.022, 2.45);
      northGroup.add(pool);
      this.refs.moonPoolMats.push(poolMat);
    });

    this.roomGroup.add(northGroup);

    // 4. Cutaway Victorian Shell (wainscoting, pilasters, fireplace hearth, low South/East plinth curbs)
    const shell = buildVictorianDioramaShell(room.width, room.depth, this.softGlowTex);
    this.refs.shell = shell;
    this.roomGroup.add(shell.group);

    // 5. Grand Carved Oak Double Doors centered on the North wall (warm threshold spill & golden motes)
    const exitDoor = buildVictorianExitDoor(room.doorPos.x, -hd, this.softGlowTex);
    this.refs.exitDoor = exitDoor;
    this.roomGroup.add(exitDoor.group);

    // 6. Central Faded Victorian Burgundy/Bordeaux Carpet (lighter value so black Nyx reads crisply!)
    const rugBorderMat = new THREE.MeshStandardMaterial({
      color: RUG_BORDER_1920.clone(),
      roughness: 0.94,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    });
    this.refs.rugBorderMat = rugBorderMat;

    const rugBorder = new THREE.Mesh(new THREE.PlaneGeometry(5.1, 4.3), rugBorderMat);
    rugBorder.rotation.x = -Math.PI / 2;
    rugBorder.position.set(0.2, 0.014, 1.15);
    rugBorder.receiveShadow = true;

    const rugTex = createFadedBurgundyRugTexture(this.maxAnisotropy);
    const rugMat = new THREE.MeshStandardMaterial({
      map: rugTex,
      color: RUG_TINT_1920.clone(),
      roughness: 0.92,
      metalness: 0.0,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    });
    this.refs.rugMat = rugMat;

    const rug = new THREE.Mesh(new THREE.PlaneGeometry(4.78, 3.98), rugMat);
    rug.rotation.x = -Math.PI / 2;
    rug.position.set(0.2, 0.017, 1.15);
    rug.receiveShadow = true;
    this.roomGroup.add(rugBorder, rug);

    // 7. Aligned Cross-Era 100% Physical Puzzle Props (zero magic, real gravity!)
    // Low side table right beside the bookshelf's left side (walkable in both eras)
    const sideTable = buildLowSideTable(room.sideTablePos, room.sideTableTopY);
    this.roomGroup.add(sideTable.group);
    this.refs.agedMaterials.push(...sideTable.ageableMaterials);

    // Action 1 (1956): Terracotta pot with young climbing vine -> breaks onto damp floor crack at bookshelf base
    const terracottaVinePot = buildTerracottaVinePotRig(
      room.sideTablePos,
      room.sideTableTopY,
      room.crackPos,
    );
    this.refs.terracottaVinePot = terracottaVinePot;
    this.roomGroup.add(terracottaVinePot.group);

    // Consequence (2056): Century-old climbing vine & woody boughs enveloping the upright bookshelf corner
    const centuryVineOvergrowth = buildCenturyVineOvergrowthRig(
      room.crackPos,
      room.bookshelfPos,
      room.vineLedges,
    );
    this.refs.centuryVineOvergrowth = centuryVineOvergrowth;
    this.roomGroup.add(centuryVineOvergrowth.group);

    // Action 3 (2022): Closed wooden box on top-left bookshelf edge -> drops, breaks open, papers scatter, brass key rolls out
    const woodenBoxAndKey = buildWoodenBoxAndKeyRig(
      room.bookshelfPos,
      room.bookshelfTopY,
      room.woodenBoxLandPos,
      room.brassKeyPos,
    );
    this.refs.woodenBoxAndKey = woodenBoxAndKey;
    this.roomGroup.add(woodenBoxAndKey.group);

    // Action 2 & 4 (1920 & 2022): Central chest bound by braided hemp rope + brass lock + wrought-iron door key inside
    const chest = buildBoundVictorianChestRig(room.chestPos, this.contactShadowTex);
    this.refs.chest = chest;
    this.roomGroup.add(chest.group);

    // Helper to register mounted furniture materials so they subtly age & gather dust in 2022
    const registerAgedProp = (clone: THREE.Group) => {
      clone.traverse((obj) => {
        const mesh = obj as THREE.Mesh;
        if (!mesh.isMesh || !mesh.material) return;
        const mats = Array.isArray(mesh.material) ? mesh.material : [mesh.material];
        for (const m of mats) {
          if (m instanceof THREE.MeshStandardMaterial) {
            this.refs.agedMaterials.push({
              mat: m,
              baseColor: m.color.clone(),
              baseRoughness: m.roughness,
            });
          }
        }
      });
    };

    // 11. Curated Victorian Parlor Furnishings (arranged along North & West so 3/4 view stays open!)
    // West Fireside Lounge Vignette
    mountRealProp(this.roomGroup, 'Sofa_01', this.maxAnisotropy, {
      x: -3.25,
      y: 0,
      z: 3.15,
      rotY: Math.PI * 0.88,
      targetHeight: 0.98,
      cloneMaterials: true,
      onLoaded: registerAgedProp,
    });
    mountRealProp(this.roomGroup, 'gothic_coffee_table', this.maxAnisotropy, {
      x: -2.45,
      y: 0,
      z: 1.65,
      rotY: 0.14,
      targetHeight: 0.46,
      cloneMaterials: true,
      onLoaded: registerAgedProp,
    });
    mountRealProp(this.roomGroup, 'vintage_oil_lamp', this.maxAnisotropy, {
      x: -2.62,
      y: 0.46,
      z: 1.52,
      rotY: 0.4,
      targetHeight: 0.32,
      cloneMaterials: true,
      onLoaded: registerAgedProp,
    });
    // Interactive porcelain tea set perched on the fireside coffee table
    const teaSet = buildReactiveTeaSetRig({ x: -2.45, z: 1.65 }, 0.46);
    this.refs.teaSet = teaSet;
    this.roomGroup.add(teaSet.group);
    mountRealProp(teaSet.group, 'tea_set_01', this.maxAnisotropy, {
      x: 0,
      y: 0,
      z: 0,
      rotY: -0.35,
      targetHeight: 0.17,
      cloneMaterials: true,
      onLoaded: (clone) => {
        registerAgedProp(clone);
        teaSet.attachLoadedTeaSet(clone);
      },
    });

    const lampLight = new THREE.PointLight(0xffa742, 2.4, 8.5, 1.6);
    lampLight.position.set(-2.62, 0.95, 1.52);
    this.roomGroup.add(lampLight);
    this.refs.lampLights.push(lampLight);

    // North-West Antique Study Corner (spaced cleanly so the West wall portrait is 100% unobstructed!)
    mountRealProp(this.roomGroup, 'GothicCabinet_01', this.maxAnisotropy, {
      x: -hw + 0.65,
      y: 0,
      z: -hd + 0.72,
      rotY: Math.PI * 0.18,
      targetHeight: 2.32,
      cloneMaterials: true,
      onLoaded: registerAgedProp,
    });
    mountRealProp(this.roomGroup, 'wooden_bookshelf_worn', this.maxAnisotropy, {
      x: room.bookshelfPos.x,
      y: 0,
      z: room.bookshelfPos.z,
      rotY: Math.PI / 2,
      targetHeight: room.bookshelfTopY,
      cloneMaterials: true,
      onLoaded: registerAgedProp,
    });

    // North-East Grandfather Clock, Commode, Mirror & Reading Armchair
    mountRealProp(this.roomGroup, 'vintage_grandfather_clock_01', this.maxAnisotropy, {
      x: 2.35,
      y: 0,
      z: -hd + 0.48,
      rotY: 0,
      targetHeight: 2.35,
      cloneMaterials: true,
      onLoaded: registerAgedProp,
    });
    mountRealProp(this.roomGroup, 'GothicCommode_01', this.maxAnisotropy, {
      x: hw - 0.78,
      y: 0,
      z: -hd + 0.95,
      rotY: -Math.PI * 0.22,
      targetHeight: 1.18,
      cloneMaterials: true,
      onLoaded: registerAgedProp,
    });
    mountRealProp(this.roomGroup, 'marble_bust_01', this.maxAnisotropy, {
      x: hw - 0.8,
      y: 1.18,
      z: -hd + 0.95,
      rotY: -Math.PI * 0.25,
      targetHeight: 0.52,
      cloneMaterials: true,
      onLoaded: registerAgedProp,
    });
    mountRealProp(this.roomGroup, 'ArmChair_01', this.maxAnisotropy, {
      x: 4.55,
      y: 0,
      z: 2.65,
      rotY: -Math.PI * 0.72,
      targetHeight: 1.08,
      cloneMaterials: true,
      onLoaded: registerAgedProp,
    });
    mountRealProp(this.roomGroup, 'vintage_suitcase', this.maxAnisotropy, {
      x: 3.45,
      y: 0,
      z: 3.55,
      rotY: -0.35,
      targetHeight: 0.32,
      cloneMaterials: true,
      onLoaded: registerAgedProp,
    });

    // Walkable parlor furniture platforms so cats can leap onto furniture and use 120ms coyote time off edges!
    this.refs.furniturePlatforms = [
      { x: -3.25, z: 3.15, w: 1.95, d: 0.92, topY: 0.48 }, // Sofa seat
      { x: -2.45, z: 1.65, w: 1.24, d: 0.76, topY: 0.46 }, // Coffee table
      { x: 4.55, z: 2.65, w: 0.96, d: 0.96, topY: 0.46 }, // Reading armchair
      { x: 3.45, z: 3.55, w: 0.74, d: 0.54, topY: 0.32 }, // Vintage suitcase
      { x: hw - 0.78, z: -hd + 0.95, w: 1.16, d: 0.72, topY: 1.18 }, // Gothic commode
      { x: -hw + 0.52, z: 1.65, w: 0.92, d: 2.3, topY: 0.1 }, // Fireplace stone hearth
    ];

    // Wall-mounted Chiaroscuro Oil Portraits on West wall (framed cleanly with zero bookshelf overlap)
    const portraitSpecs = [
      { x: -hw + 0.14, y: 2.66, z: -2.92, rotY: Math.PI / 2, v: 0 },
      { x: -hw + 0.14, y: 2.62, z: 1.65, rotY: Math.PI / 2, v: 1 },
    ];
    for (const p of portraitSpecs) {
      const pTex = createPortraitTexture(p.v, this.maxAnisotropy);
      const pg = new THREE.Group();
      pg.position.set(p.x, p.y, p.z);
      pg.rotation.y = p.rotY;

      mountRealProp(pg, 'fancy_picture_frame_01', this.maxAnisotropy, {
        x: 0,
        y: -0.68,
        z: 0.02,
        targetHeight: 1.36,
        cloneMaterials: true,
        onLoaded: registerAgedProp,
      });

      const canvas = new THREE.Mesh(
        new THREE.PlaneGeometry(1.32, 1.0),
        new THREE.MeshStandardMaterial({
          map: pTex,
          roughness: 0.62,
        }),
      );
      canvas.position.set(0, 0, 0.035);
      pg.add(canvas);
      this.roomGroup.add(pg);
    }

    // Two antique brass floor candelabras flanking the North side (lit in 1920, extinguished in 2022)
    [
      { x: -2.15, z: -hd + 0.85, rotY: 0.25 },
      { x: 5.15, z: -2.95, rotY: -0.45 },
    ].forEach((pos) => {
      const cand = buildOrnateCandelabra(this.softGlowTex);
      cand.group.position.set(pos.x, 0, pos.z);
      cand.group.rotation.y = pos.rotY;
      this.roomGroup.add(cand.group);
      this.refs.candleFlames.push(...cand.flames);

      const cl = new THREE.PointLight(0xff9c3b, 2.8, 10.5, 1.6);
      cl.position.set(pos.x, 1.9, pos.z);
      this.roomGroup.add(cl);
      this.refs.candleLights.push(cl);
    });

    // Century-old cobwebs appearing cleanly in the 2022 abandoned timeline
    const webTex = createCobwebTexture();
    [
      [-hw + 0.72, 3.35, -hd + 0.72, Math.PI / 4],
      [-hw + 0.72, 3.25, 3.6, Math.PI * 0.65],
      [-2.85, 3.45, -hd + 0.45, 0.22],
      [4.95, 3.35, -hd + 0.45, -0.35],
    ].forEach(([wx, wy, wz, ry]) => {
      const web = new THREE.Mesh(
        new THREE.PlaneGeometry(1.38, 1.38),
        new THREE.MeshBasicMaterial({
          map: webTex,
          transparent: true,
          opacity: 0.0,
          side: THREE.DoubleSide,
          depthWrite: false,
        }),
      );
      web.position.set(wx, wy, wz);
      web.rotation.y = ry;
      this.roomGroup.add(web);
      this.refs.cobwebs.push(web);
    });

    // 12. Delicate floating parlor dust motes (warm golden in 1920, silver moonlit in 2022)
    const pCount = 72;
    const pArr = new Float32Array(pCount * 3);
    for (let i = 0; i < pCount; i++) {
      pArr[i * 3] = (Math.random() - 0.5) * (room.width - 1.4);
      pArr[i * 3 + 1] = 0.35 + Math.random() * 3.1;
      pArr[i * 3 + 2] = (Math.random() - 0.5) * (room.depth - 1.4);
    }
    const pGeo = new THREE.BufferGeometry();
    pGeo.setAttribute('position', new THREE.BufferAttribute(pArr, 3));
    const dustMat = new THREE.PointsMaterial({
      map: this.softGlowTex,
      color: DUST_1920.clone(),
      size: 0.11,
      transparent: true,
      opacity: 0.42,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const dust = new THREE.Points(pGeo, dustMat);
    this.refs.dustPoints = dust;
    this.refs.dustMat = dustMat;
    this.roomGroup.add(dust);

    // 13. Silent 1956 <-> 2056 domestic storytelling props (tube radio, newspaper, slippers, frosted glass shadow, 1958 letters)
    const eraProps = buildEraStoryPropsRig('room1', this.maxAnisotropy, this.softGlowTex);
    this.refs.eraProps = eraProps;
    this.refs.agedMaterials.push(...eraProps.ageableMaterials);
    this.roomGroup.add(eraProps.group);
  }

  /** Builds Room 2 ("Lo Studio") reusing the exact same cozy semi-isometric palette & lighting craft */
  private buildStudyRoom3D(room: RoomBlueprint) {
    disposeObjectTree(this.roomGroup);
    this.roomGroup.clear();

    this.refs = {
      candleLights: [],
      candleFlames: [],
      moonLights: [],
      moonShaftMats: [],
      moonPoolMats: [],
      lampLights: [],
      cobwebs: [],
      agedMaterials: [],
      furniturePlatforms: [],
    };

    const hw = room.width / 2;
    const hd = room.depth / 2;
    const wallH = 4.15;

    // 1. Photogrammetry Aged Walnut Parquet Floor
    const floorMat = getPhotogrammetryMaterial('gothic_floor', 8, 7, this.maxAnisotropy, {
      tint: FLOOR_TINT_1920.getHex(),
      roughness: 0.7,
      metalness: 0.06,
      clearcoat: 0.28,
      clearcoatRoughness: 0.32,
      normalScale: 1.4,
    }).clone();
    floorMat.userData.sharedAsset = false;
    this.refs.floorMat = floorMat;

    const floorMesh = new THREE.Mesh(new THREE.PlaneGeometry(room.width, room.depth), floorMat);
    floorMesh.rotation.x = -Math.PI / 2;
    floorMesh.receiveShadow = true;
    this.roomGroup.add(floorMesh);

    // Subtle ground ambient occlusion along North & West walls
    const aoTex = createFloorAoTexture();
    const aoMat = new THREE.MeshBasicMaterial({
      map: aoTex,
      transparent: true,
      opacity: 0.52,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    });
    const aoDepth = 1.4;
    const aoNorth = new THREE.Mesh(new THREE.PlaneGeometry(room.width, aoDepth), aoMat);
    aoNorth.rotation.x = -Math.PI / 2;
    aoNorth.position.set(0, 0.011, -hd + aoDepth / 2);
    const aoWest = new THREE.Mesh(new THREE.PlaneGeometry(room.depth, aoDepth), aoMat);
    aoWest.rotation.order = 'YXZ';
    aoWest.rotation.y = Math.PI / 2;
    aoWest.rotation.x = -Math.PI / 2;
    aoWest.position.set(-hw + aoDepth / 2, 0.011, 0);
    this.roomGroup.add(aoNorth, aoWest);

    // 2. Photogrammetry Plaster/Stone Back Walls (North solid behind grand 3-bay bookcase + West wall)
    const wallMat = getPhotogrammetryMaterial('gothic_wall', 4.5, 2.0, this.maxAnisotropy, {
      tint: WALL_TINT_1920.getHex(),
      roughness: 0.88,
      metalness: 0.06,
      normalScale: 1.45,
    }).clone();
    wallMat.userData.sharedAsset = false;
    this.refs.wallMat = wallMat;

    const northWall = new THREE.Mesh(new THREE.BoxGeometry(room.width + 0.5, wallH, 0.46), wallMat);
    northWall.position.set(0, wallH / 2, -hd - 0.23);
    northWall.receiveShadow = true;
    northWall.castShadow = true;
    this.roomGroup.add(northWall);

    const westWall = new THREE.Mesh(new THREE.BoxGeometry(0.46, wallH, room.depth + 0.5), wallMat);
    westWall.position.set(-hw - 0.23, wallH / 2, 0);
    westWall.receiveShadow = true;
    westWall.castShadow = true;
    this.roomGroup.add(westWall);

    // 3. Faded Burgundy Study Carpet under central study desk (preserves crisp silhouette for black Nyx!)
    const rugBorderMat = new THREE.MeshStandardMaterial({
      color: RUG_BORDER_1920.clone(),
      roughness: 0.94,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    });
    this.refs.rugBorderMat = rugBorderMat;

    const rugBorder = new THREE.Mesh(new THREE.PlaneGeometry(5.2, 4.15), rugBorderMat);
    rugBorder.rotation.x = -Math.PI / 2;
    rugBorder.position.set(0.2, 0.014, 1.32);
    rugBorder.receiveShadow = true;

    const rugTex = createFadedBurgundyRugTexture(this.maxAnisotropy);
    const rugMat = new THREE.MeshStandardMaterial({
      map: rugTex,
      color: RUG_TINT_1920.clone(),
      roughness: 0.92,
      metalness: 0.0,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    });
    this.refs.rugMat = rugMat;

    const rug = new THREE.Mesh(new THREE.PlaneGeometry(4.88, 3.84), rugMat);
    rug.rotation.x = -Math.PI / 2;
    rug.position.set(0.2, 0.017, 1.32);
    rug.receiveShadow = true;
    this.roomGroup.add(rugBorder, rug);

    // 4. Handcrafted Study Architecture, 3-Bay Bookcase, Sliding Ladder, Wall Pendulum Clock & Study Desk
    const moonPoolTex = createMoonlightPoolTexture();
    const webTex = createCobwebTexture();
    const studyRoom = buildStudyRoomRig(
      this.maxAnisotropy,
      this.contactShadowTex,
      this.softGlowTex,
      moonPoolTex,
      webTex,
    );
    this.refs.studyRoom = studyRoom;
    this.refs.agedMaterials.push(...studyRoom.ageableMaterials);
    this.refs.cobwebs.push(...studyRoom.cobwebs);
    this.roomGroup.add(studyRoom.group);

    // 5. Right-Side (East) Carved Victorian Double Exit Door facing cleanly inward (-X)
    const eastDoorPivot = new THREE.Group();
    eastDoorPivot.position.set(hw, 0, STUDY_DOOR_POS.z);
    eastDoorPivot.rotation.y = -Math.PI / 2;
    const exitDoor = buildVictorianExitDoor(0, 0, this.softGlowTex);
    this.refs.exitDoor = exitDoor;
    eastDoorPivot.add(exitDoor.group);
    this.roomGroup.add(eastDoorPivot);

    // 6. Floating atmospheric study dust motes (warm golden in 1920, silver moonlit in 2022)
    const pCount = 72;
    const pArr = new Float32Array(pCount * 3);
    for (let i = 0; i < pCount; i++) {
      pArr[i * 3] = (Math.random() - 0.5) * (room.width - 1.4);
      pArr[i * 3 + 1] = 0.35 + Math.random() * 3.1;
      pArr[i * 3 + 2] = (Math.random() - 0.5) * (room.depth - 1.4);
    }
    const pGeo = new THREE.BufferGeometry();
    pGeo.setAttribute('position', new THREE.BufferAttribute(pArr, 3));
    const dustMat = new THREE.PointsMaterial({
      map: this.softGlowTex,
      color: DUST_1920.clone(),
      size: 0.11,
      transparent: true,
      opacity: 0.42,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const dust = new THREE.Points(pGeo, dustMat);
    this.refs.dustPoints = dust;
    this.refs.dustMat = dustMat;
    this.roomGroup.add(dust);

    // 7. Silent 1956 <-> 2056 Study storytelling props (1956/Oct 1958 calendar, espresso & ashtray, slippers, hallway frosted glass, letters)
    const eraProps = buildEraStoryPropsRig('room2', this.maxAnisotropy, this.softGlowTex);
    this.refs.eraProps = eraProps;
    this.refs.agedMaterials.push(...eraProps.ageableMaterials);
    this.roomGroup.add(eraProps.group);
  }

  private buildKitchenRoom3D(room: RoomBlueprint) {
    disposeObjectTree(this.roomGroup);
    this.roomGroup.clear();

    this.refs = {
      candleLights: [],
      candleFlames: [],
      moonLights: [],
      moonShaftMats: [],
      moonPoolMats: [],
      lampLights: [],
      cobwebs: [],
      agedMaterials: [],
      furniturePlatforms: [],
    };

    const webTex = createCobwebTexture();
    const kitchenRoom = buildKitchenRoomRig(this.maxAnisotropy, this.softGlowTex, webTex);
    this.refs.kitchenRoom = kitchenRoom;
    this.refs.agedMaterials.push(...kitchenRoom.ageableMaterials);
    this.refs.cobwebs.push(...kitchenRoom.cobwebs);
    this.roomGroup.add(kitchenRoom.group);

    // Floating warm flour/kitchen dust motes in 1920 -> cool damp dust in 2022
    const pCount = 68;
    const pArr = new Float32Array(pCount * 3);
    for (let i = 0; i < pCount; i++) {
      pArr[i * 3] = (Math.random() - 0.5) * (room.width - 1.4);
      pArr[i * 3 + 1] = 0.35 + Math.random() * 3.1;
      pArr[i * 3 + 2] = (Math.random() - 0.5) * (room.depth - 1.4);
    }
    const pGeo = new THREE.BufferGeometry();
    pGeo.setAttribute('position', new THREE.BufferAttribute(pArr, 3));
    const dustMat = new THREE.PointsMaterial({
      map: this.softGlowTex,
      color: DUST_1920.clone(),
      size: 0.11,
      transparent: true,
      opacity: 0.38,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const dust = new THREE.Points(pGeo, dustMat);
    this.refs.dustPoints = dust;
    this.refs.dustMat = dustMat;
    this.roomGroup.add(dust);

    // Silent 1956 <-> 2056 Kitchen storytelling props (moka pot, mint kitchen radio, checked dish towel, 1956/Oct 1958 calendar, frosted transom)
    const eraProps = buildEraStoryPropsRig('room3', this.maxAnisotropy, this.softGlowTex);
    this.refs.eraProps = eraProps;
    this.refs.agedMaterials.push(...eraProps.ageableMaterials);
    this.roomGroup.add(eraProps.group);
  }

  private buildMusicRoom3D(room: RoomBlueprint) {
    disposeObjectTree(this.roomGroup);
    this.roomGroup.clear();

    this.refs = {
      candleLights: [],
      candleFlames: [],
      moonLights: [],
      moonShaftMats: [],
      moonPoolMats: [],
      lampLights: [],
      cobwebs: [],
      agedMaterials: [],
      furniturePlatforms: [],
    };

    const hw = room.width / 2;
    const webTex = createCobwebTexture();
    const musicRoom = buildMusicRoomRig(this.maxAnisotropy, webTex);
    this.refs.musicRoom = musicRoom;
    this.refs.agedMaterials.push(...musicRoom.ageableMaterials);
    this.refs.cobwebs.push(...musicRoom.cobwebs);
    this.roomGroup.add(musicRoom.group);

    // Right-Side (East) Carved Double Exit Door facing cleanly inward (-X)
    const eastDoorPivot = new THREE.Group();
    eastDoorPivot.position.set(hw, 0, MUSIC_DOOR_POS.z);
    eastDoorPivot.rotation.y = -Math.PI / 2;
    const exitDoor = buildVictorianExitDoor(0, 0, this.softGlowTex);
    this.refs.exitDoor = exitDoor;
    eastDoorPivot.add(exitDoor.group);
    this.roomGroup.add(eastDoorPivot);

    // Floating warm golden salon dust motes (1956) -> cool lunar hall dust (2056)
    const pCount = 70;
    const pArr = new Float32Array(pCount * 3);
    for (let i = 0; i < pCount; i++) {
      pArr[i * 3] = (Math.random() - 0.5) * (room.width - 1.4);
      pArr[i * 3 + 1] = 0.35 + Math.random() * 3.1;
      pArr[i * 3 + 2] = (Math.random() - 0.5) * (room.depth - 1.4);
    }
    const pGeo = new THREE.BufferGeometry();
    pGeo.setAttribute('position', new THREE.BufferAttribute(pArr, 3));
    const dustMat = new THREE.PointsMaterial({
      map: this.softGlowTex,
      color: DUST_1920.clone(),
      size: 0.11,
      transparent: true,
      opacity: 0.4,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const dust = new THREE.Points(pGeo, dustMat);
    this.refs.dustPoints = dust;
    this.refs.dustMat = dustMat;
    this.roomGroup.add(dust);

    // Silent 1956 <-> 2056 Music Room storytelling props (calendar, West frosted door with moving shadow, slippers, memory nodes, letters)
    const eraProps = buildEraStoryPropsRig('room4', this.maxAnisotropy, this.softGlowTex);
    this.refs.eraProps = eraProps;
    this.refs.agedMaterials.push(...eraProps.ageableMaterials);
    this.roomGroup.add(eraProps.group);
  }

  /** Luminous cross-era meow echo ring (visible in BOTH 1920 & 2022) */
  private spawnMeowEchoRing(catId: CatId, x: number, y: number, z: number) {
    const outerColor = catId === 'sol' ? 0xf6be6c : 0x8ccdff;
    const innerColor = catId === 'sol' ? 0xffe6b2 : 0xd0edff;
    this.spawnResonanceWave(x, z, outerColor, 3.8, 1.35, 0.82, y + 0.05);
    this.spawnResonanceWave(x, z, innerColor, 2.3, 0.9, 0.68, y + 0.06);
  }

  /** Expanding luminous floor/temporal resonance ring (golden wave on Step 1, azure sigil pulse, etc.) */
  private spawnResonanceWave(
    x: number,
    z: number,
    colorHex: number,
    expandTo: number,
    maxAge: number,
    baseOpacity: number,
    y = 0.045,
  ) {
    const ring = new THREE.Mesh(
      new THREE.RingGeometry(0.28, 0.4, 48),
      new THREE.MeshBasicMaterial({
        color: colorHex,
        transparent: true,
        opacity: baseOpacity,
        side: THREE.DoubleSide,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      }),
    );
    ring.rotation.x = -Math.PI / 2;
    ring.position.set(x, y, z);
    this.ringGroup.add(ring);
    this.acousticRings.push({
      mesh: ring,
      age: 0,
      maxAge,
      expandTo,
      baseOpacity,
    });
  }

  private spawnLandingDustPuffs(x: number, y: number, z: number) {
    const puffCount = 5;
    const tint = this.timelineBlend < 0.5 ? 0xe5cca8 : 0xbcd4f2;
    for (let i = 0; i < puffCount; i++) {
      const angle = (i / puffCount) * Math.PI * 2 + (Math.random() - 0.5) * 0.5;
      const spd = 0.65 + Math.random() * 0.55;
      const mat = new THREE.SpriteMaterial({
        map: this.softGlowTex,
        color: tint,
        transparent: true,
        opacity: 0.52,
        depthWrite: false,
      });
      const sprite = new THREE.Sprite(mat);
      const baseScale = 0.22 + Math.random() * 0.1;
      sprite.scale.set(baseScale, baseScale, 1);
      sprite.position.set(
        x + Math.cos(angle) * 0.14,
        y + 0.05,
        z + Math.sin(angle) * 0.14,
      );
      this.ringGroup.add(sprite);
      this.dustPuffs.push({
        sprite,
        vx: Math.cos(angle) * spd,
        vy: 0.42 + Math.random() * 0.3,
        vz: Math.sin(angle) * spd,
        age: 0,
        maxAge: 0.34 + Math.random() * 0.1,
        baseScale,
      });
    }
  }

  private clearAcousticRings() {
    disposeObjectTree(this.ringGroup);
    this.ringGroup.clear();
    this.acousticRings = [];
    this.dustPuffs = [];
  }

  private updateTimelineAtmosphere(dt: number) {
    const targetBlend = this.inLobby ? 0.0 : this.controlledCat === 'sol' ? 0 : 1;
    // Snappy silky ~300ms crossfade between 1920 warm amber and 2022 moonlit midnight blue
    this.timelineBlend = THREE.MathUtils.damp(this.timelineBlend, targetBlend, 10.5, dt);
    const b = this.timelineBlend;

    if (this.timelineShiftTimer > 0) {
      this.timelineShiftTimer = Math.max(0, this.timelineShiftTimer - dt);
    }

    // Background & horizon fog
    if (this.scene.background instanceof THREE.Color) {
      this.scene.background.copy(BG_1920).lerp(BG_2022, b);
    }
    if (this.scene.fog instanceof THREE.FogExp2) {
      this.scene.fog.color.copy(BG_1920).lerp(BG_2022, b);
      this.scene.fog.density = THREE.MathUtils.lerp(0.017, 0.026, b);
    }

    // 3-point lighting shift: 1920 warm amber parlor <-> 2022 cool midnight blue moonlight
    this.keyLight.color.copy(KEY_1920).lerp(KEY_2022, b);
    this.keyLight.intensity = THREE.MathUtils.lerp(1.32, 0.94, b);
    this.keyLight.position.x = THREE.MathUtils.lerp(5.5, -2.5, b);
    this.keyLight.position.z = THREE.MathUtils.lerp(4.5, -7.8, b);

    this.hemiLight.color.copy(HEMI_SKY_1920).lerp(HEMI_SKY_2022, b);
    this.hemiLight.groundColor.copy(HEMI_GND_1920).lerp(HEMI_GND_2022, b);
    this.hemiLight.intensity = THREE.MathUtils.lerp(0.66, 0.46, b);

    this.rimLight.color.copy(RIM_1920).lerp(RIM_2022, b);
    this.rimLight.intensity = THREE.MathUtils.lerp(0.56, 0.72, b);

    // Material color grading for wood, plaster, faded burgundy rug & atmospheric dust
    this.refs.floorMat?.color.copy(FLOOR_TINT_1920).lerp(FLOOR_TINT_2022, b);
    if (this.refs.floorMat) {
      this.refs.floorMat.roughness = THREE.MathUtils.lerp(0.7, 0.86, b);
      this.refs.floorMat.clearcoat = THREE.MathUtils.lerp(0.28, 0.06, b);
    }
    this.refs.wallMat?.color.copy(WALL_TINT_1920).lerp(WALL_TINT_2022, b);
    this.refs.rugMat?.color.copy(RUG_TINT_1920).lerp(RUG_TINT_2022, b);
    this.refs.rugBorderMat?.color.copy(RUG_BORDER_1920).lerp(RUG_BORDER_2022, b);

    if (this.refs.dustMat) {
      this.refs.dustMat.color.copy(DUST_1920).lerp(DUST_2022, b);
      this.refs.dustMat.opacity = THREE.MathUtils.lerp(0.36, 0.72, b);
      this.refs.dustMat.size = THREE.MathUtils.lerp(0.1, 0.145, b);
    }

    // Subtle century-old aging & fine dust patina on parlor furniture & wainscoting in 2022
    for (const entry of this.refs.agedMaterials) {
      entry.mat.color.copy(entry.baseColor).lerp(AGED_FURNITURE_TINT, b * 0.3);
      entry.mat.roughness = Math.min(0.98, entry.baseRoughness + b * 0.16);
    }

    // Warm hearth fireplace & candles alive in 1920, completely extinguished cold ash in 2022
    const warmFactor = Math.max(0, 1 - b * 1.15);
    const flicker =
      1 + Math.sin(this.elapsed * 7.4) * 0.08 + Math.sin(this.elapsed * 13.1) * 0.04;

    if (this.refs.shell) {
      this.refs.shell.fireplaceLight.intensity = 4.6 * warmFactor * flicker;
      this.refs.shell.fireplaceEmbersMat.emissiveIntensity = 1.75 * warmFactor * flicker;
      this.refs.shell.fireplaceEmbersMat.color.copy(EMBER_1920).lerp(ASH_2022, b);
      this.refs.shell.walnutMat.color.copy(WALNUT_1920).lerp(WALNUT_2022, b);
      this.refs.shell.walnutMat.roughness = THREE.MathUtils.lerp(0.62, 0.84, b);
      this.refs.shell.pilasterMat.color.copy(PILASTER_1920).lerp(PILASTER_2022, b);
      this.refs.shell.fireplaceFlames.forEach((f, idx) => {
        f.visible = warmFactor > 0.12;
        if (f.visible) {
          const s = (0.78 + warmFactor * 0.26) * (1 + Math.sin(this.elapsed * 9.5 + idx * 1.7) * 0.12);
          f.scale.y = s;
        }
      });
    }

    if (this.refs.studyRoom) {
      this.refs.studyRoom.walnutMat.color.copy(WALNUT_1920).lerp(WALNUT_2022, b);
      this.refs.studyRoom.walnutMat.roughness = THREE.MathUtils.lerp(0.6, 0.84, b);
      this.refs.studyRoom.pilasterMat.color.copy(PILASTER_1920).lerp(PILASTER_2022, b);
    }

    this.refs.candleLights.forEach((l, i) => {
      l.intensity = 2.75 * warmFactor * (1 + Math.sin(this.elapsed * 6.8 + i * 2.1) * 0.08);
    });
    this.refs.candleFlames.forEach((f, i) => {
      f.visible = warmFactor > 0.14;
      if (f.visible && f instanceof THREE.Mesh) {
        f.scale.y = 1.6 + Math.sin(this.elapsed * 10.5 + i * 1.9) * 0.2;
      }
    });
    this.refs.lampLights.forEach((l) => {
      l.intensity = 2.4 * warmFactor;
    });

    // Cold silver-blue moonlight pouring through North windows in 2022
    const moonPower = THREE.MathUtils.smoothstep(b, 0.12, 0.95);
    this.refs.moonLights.forEach((ml) => {
      ml.intensity = THREE.MathUtils.lerp(0.05, 5.4, moonPower);
    });
    this.refs.moonShaftMats.forEach((sm) => {
      sm.opacity = moonPower * 0.2;
    });
    this.refs.moonPoolMats.forEach((pm) => {
      pm.opacity = moonPower * 0.36;
    });

    // Century-old cobwebs appear visibly in 2022
    this.refs.cobwebs.forEach((web) => {
      (web.material as THREE.MeshBasicMaterial).opacity = moonPower * 0.54;
    });

    if (this.gradePass) {
      this.gradePass.uniforms.uTime.value = this.elapsed;
      this.gradePass.uniforms.uTimelineBlend.value = b;
      const veilPulse =
        this.timelineShiftTimer > 0 ? Math.sin((this.timelineShiftTimer / 0.3) * Math.PI) : 0;
      this.gradePass.uniforms.uShiftVeil.value = veilPulse;
      (this.gradePass.uniforms.uShiftColor.value as THREE.Color).setHex(
        this.timelineShiftTo1920 ? 0xf6c373 : 0x6ea8f0,
      );
    }
  }

  private getSupportHeightAt(x: number, z: number, curY: number, catId: CatId): number {
    let bestY = 0;
    const pad = 0.14;
    const stepTol = 0.2;
    const room = this.blueprint;

    // --- ROOM 2 (Lo Studio): 3 Bookcase Bay Tops + Cornice + Desk + 2022 Sagging Shelves + Ladder Steps ---
    if (this.currentRoomId === 'room2') {
      for (const p of getStudyStaticPlatforms()) {
        if (
          Math.abs(x - p.x) <= p.w / 2 + pad &&
          Math.abs(z - p.z) <= p.d / 2 + pad &&
          p.topY <= curY + stepTol + 0.04 &&
          p.topY > bestY
        ) {
          bestY = p.topY;
        }
      }

      // 2022-only moisture-warped sagging shelves protruding above the Sinistra footstool
      const sagPad = 0.16;
      const sagStepTol = 0.24;
      for (const shelf of getStudySaggingPlatforms(catId)) {
        if (
          Math.abs(x - shelf.x) <= shelf.w / 2 + sagPad &&
          Math.abs(z - shelf.z) <= shelf.d / 2 + sagPad &&
          shelf.topY <= curY + sagStepTol &&
          shelf.topY > bestY
        ) {
          bestY = shelf.topY;
        }
      }

      // Dynamic sliding library ladder steps (synced automatically to roomState.ladderStop!)
      const ladderPad = 0.16;
      const ladderStepTol = 0.24;
      for (const step of getStudyLadderPlatforms(this.roomState.ladderStop)) {
        if (
          Math.abs(x - step.x) <= step.w / 2 + ladderPad &&
          Math.abs(z - step.z) <= step.d / 2 + ladderPad &&
          step.topY <= curY + ladderStepTol &&
          step.topY > bestY
        ) {
          bestY = step.topY;
        }
      }
      return bestY;
    }

    // --- ROOM 3 (La Cucina): Prep Table, West Shelves, Pantry Sill, NE Jar Shelves, Dumbwaiter Basket & High Exit Window ---
    if (this.currentRoomId === 'room3') {
      const kPad = 0.15;
      const kStepTol = 0.24;
      for (const p of getKitchenStaticPlatforms()) {
        if (
          Math.abs(x - p.x) <= p.w / 2 + kPad &&
          Math.abs(z - p.z) <= p.d / 2 + kPad &&
          p.topY <= curY + kStepTol &&
          p.topY > bestY
        ) {
          bestY = p.topY;
        }
      }
      for (const p of getKitchenDynamicPlatforms(this.roomState)) {
        if (
          Math.abs(x - p.x) <= p.w / 2 + kPad + 0.04 &&
          Math.abs(z - p.z) <= p.d / 2 + kPad + 0.04 &&
          p.topY <= curY + kStepTol + 0.04 &&
          p.topY > bestY
        ) {
          bestY = p.topY;
        }
      }
      return bestY;
    }

    // --- ROOM 4 (La Sala da Musica): Grand Piano Keyboard, 1956 Bench, 2056 Velvet Curtain Ramp, Propped Soundboard & Turntable Cabinet ---
    if (this.currentRoomId === 'room4') {
      const mPad = 0.15;
      const mStepTol = 0.24;
      for (const p of getMusicStaticPlatforms()) {
        if (
          Math.abs(x - p.x) <= p.w / 2 + mPad &&
          Math.abs(z - p.z) <= p.d / 2 + mPad &&
          p.topY <= curY + mStepTol &&
          p.topY > bestY
        ) {
          bestY = p.topY;
        }
      }
      for (const p of getMusicDynamicPlatforms(catId, this.roomState)) {
        if (
          Math.abs(x - p.x) <= p.w / 2 + mPad + 0.04 &&
          Math.abs(z - p.z) <= p.d / 2 + mPad + 0.04 &&
          p.topY <= curY + mStepTol + 0.04 &&
          p.topY > bestY
        ) {
          bestY = p.topY;
        }
      }
      return bestY;
    }

    // --- ROOM 1 (Il Salotto) — 100% Untouched ---
    // Parlor decorative furniture platforms
    for (const p of this.refs.furniturePlatforms) {
      if (
        Math.abs(x - p.x) <= p.w / 2 + pad &&
        Math.abs(z - p.z) <= p.d / 2 + pad &&
        p.topY <= curY + stepTol &&
        p.topY > bestY
      ) {
        bestY = p.topY;
      }
    }

    // 1. Low side table beside the bookshelf (walkable in both eras!)
    if (
      Math.abs(x - room.sideTablePos.x) <= 0.48 + pad &&
      Math.abs(z - room.sideTablePos.z) <= 0.44 + pad &&
      room.sideTableTopY <= curY + stepTol &&
      room.sideTableTopY > bestY
    ) {
      bestY = room.sideTableTopY;
    }

    // 2. Central antique chest on the burgundy carpet (walkable while lid is closed in both eras)
    if (
      !this.roomState.chestOpened &&
      Math.abs(x - room.chestPos.x) <= 0.58 + pad &&
      Math.abs(z - room.chestPos.z) <= 0.42 + pad &&
      room.chestTopY <= curY + stepTol &&
      room.chestTopY > bestY
    ) {
      bestY = room.chestTopY;
    }

    // 3. Tall bookshelf top surface (target perch for wooden box in 2022!)
    if (
      Math.abs(x - room.bookshelfPos.x) <= 0.54 + pad &&
      Math.abs(z - room.bookshelfPos.z) <= 0.98 + pad &&
      room.bookshelfTopY <= curY + stepTol + 0.06 &&
      room.bookshelfTopY > bestY
    ) {
      bestY = room.bookshelfTopY;
    }

    // 4. Three sturdy woody vine boughs climbing the upright bookshelf in 2056 once Sol breaks the terracotta pot!
    if (catId === 'nyx' && this.roomState.waterSpilled) {
      const vinePad = 0.16;
      const vineStepTol = 0.24;
      for (const ledge of room.vineLedges) {
        if (
          Math.abs(x - ledge.x) <= ledge.w / 2 + vinePad &&
          Math.abs(z - ledge.z) <= ledge.d / 2 + vinePad &&
          ledge.topY <= curY + vineStepTol &&
          ledge.topY > bestY
        ) {
          bestY = ledge.topY;
        }
      }
    }

    return bestY;
  }

  /** Identifies the physical surface directly beneath the cat's paws for realistic foley */
  private detectSurfaceAt(x: number, y: number, z: number, _catId: CatId): PawSurface {
    if (this.currentRoomId === 'room2') {
      if (y <= 0.06) {
        // Central Study burgundy carpet
        if (Math.abs(x - 0.2) < 2.52 && Math.abs(z - 1.32) < 2.0) {
          return 'carpet';
        }
        return 'parquet';
      }
      // Open moonlit notebook atop Sinistra bay
      if (
        y > STUDY_BAY_TOP_Y - 0.14 &&
        Math.abs(x - LADDER_STOP_X.left) < 0.62 &&
        Math.abs(z - (STUDY_BOOKCASE_Z + 0.08)) < 0.56
      ) {
        return 'paper';
      }
      // Loose parchment sheets on the central Study desk blotter
      if (
        Math.abs(y - STUDY_DESK_TOP_Y) < 0.14 &&
        Math.abs(x - STUDY_DESK_POS.x) < 0.72 &&
        Math.abs(z - STUDY_DESK_POS.z) < 0.48
      ) {
        return 'paper';
      }
      return 'wood_furniture';
    }

    // Room 3: La Cucina (terracotta tiles, damp moss & wet leaves in 2022 pantry area, or wooden shelves/table)
    if (this.currentRoomId === 'room3') {
      if (y <= 0.06) {
        if (
          this.roomState.kitchenLatchOpened &&
          this.timelineBlend >= 0.5 &&
          Math.hypot(x - (KITCHEN_PANTRY_POS.x + 0.85), z - KITCHEN_PANTRY_POS.z) < 1.38
        ) {
          return 'damp_moss';
        }
        return 'tile';
      }
      return 'wood_furniture';
    }

    // Room 4: La Sala da Musica (salon burgundy rug under grand piano, polished walnut parquet, or piano/cabinet wood)
    if (this.currentRoomId === 'room4') {
      if (y <= 0.06) {
        if (
          Math.abs(x - MUSIC_RUG_CENTER.x) < MUSIC_RUG_HALF_W &&
          Math.abs(z - MUSIC_RUG_CENTER.z) < MUSIC_RUG_HALF_D
        ) {
          return 'carpet';
        }
        return 'parquet';
      }
      return 'wood_furniture';
    }

    // Room 1: Il Salotto
    if (y <= 0.06) {
      // Scattered yellowed papers from the broken wooden box in 2022
      if (
        this.roomState.woodenBoxDropped &&
        this.woodenBoxLanded &&
        Math.hypot(x - this.blueprint.woodenBoxLandPos.x, z - this.blueprint.woodenBoxLandPos.z) < 0.85
      ) {
        return 'paper';
      }
      if (Math.abs(x - 0.2) < 2.48 && Math.abs(z - 1.15) < 2.04) {
        return 'carpet';
      }
      return 'parquet';
    }

    return 'wood_furniture';
  }

  private updatePlayerMovement(dt: number) {
    if (this.inLobby || this.inputLocked) return;

    const cat = this.getActiveCatState();
    const jump = cat.id === 'nyx' ? this.nyxJump : this.solJump;
    const rig = cat.id === 'nyx' ? this.nyxRig : this.solRig;
    const room = this.blueprint;
    const state = this.roomState;

    let inputForward = 0;
    let inputRight = 0;
    if (this.keys.has('KeyW') || this.keys.has('ArrowUp')) inputForward += 1;
    if (this.keys.has('KeyS') || this.keys.has('ArrowDown')) inputForward -= 1;
    if (this.keys.has('KeyD') || this.keys.has('ArrowRight')) inputRight += 1;
    if (this.keys.has('KeyA') || this.keys.has('ArrowLeft')) inputRight -= 1;

    // Align WASD seamlessly to the semi-isometric diorama camera's screen directions
    this.camera.getWorldDirection(_forward);
    _forward.y = 0;
    if (_forward.lengthSq() > 0.0001) {
      _forward.normalize();
    } else {
      _forward.set(0, 0, -1);
    }
    _right.crossVectors(_forward, _worldUp).normalize();

    let moveX = _forward.x * inputForward + _right.x * inputRight;
    let moveZ = _forward.z * inputForward + _right.z * inputRight;
    const moveLen = Math.hypot(moveX, moveZ);

    const isSprinting = this.keys.has('ShiftLeft') || this.keys.has('ShiftRight');
    const trotSpeed = cat.id === 'nyx' ? 2.25 : 2.15;
    const gallopSpeed = cat.id === 'nyx' ? 3.55 : 3.4;
    const maxSpeed = isSprinting ? gallopSpeed : trotSpeed;
    cat.sprinting = isSprinting && moveLen > 0.01;

    const otherCat = cat.id === 'nyx' ? this.solState : this.nyxState;
    if (this.mode === 'local') {
      otherCat.sprinting = false;
      otherCat.speed = THREE.MathUtils.damp(otherCat.speed, 0, 12, dt);
    }

    let yawDelta = 0;
    if (moveLen > 0.01) {
      moveX = (moveX / moveLen) * maxSpeed;
      moveZ = (moveZ / moveLen) * maxSpeed;
      const desiredYaw = Math.atan2(moveX, moveZ);
      let diff = desiredYaw - cat.rotY;
      while (diff > Math.PI) diff -= Math.PI * 2;
      while (diff < -Math.PI) diff += Math.PI * 2;
      yawDelta = diff * Math.min(1, dt * 10);
      cat.rotY += yawDelta;
    }

    const turnRate = yawDelta / Math.max(dt, 0.001);
    if (cat.id === 'nyx') {
      this.nyxTurnRate = turnRate;
      this.solTurnRate = THREE.MathUtils.damp(this.solTurnRate, 0, 10, dt);
    } else {
      this.solTurnRate = turnRate;
      this.nyxTurnRate = THREE.MathUtils.damp(this.nyxTurnRate, 0, 10, dt);
    }

    cat.vx = THREE.MathUtils.damp(cat.vx, moveX, 10, dt);
    cat.vz = THREE.MathUtils.damp(cat.vz, moveZ, 10, dt);

    const prevX = cat.x;
    const prevZ = cat.z;
    let nextX = cat.x + cat.vx * dt;
    let nextZ = cat.z + cat.vz * dt;

    const catRadius = 0.4;
    const hw = room.width / 2 - catRadius - 0.12;
    const hd = room.depth / 2 - catRadius - 0.12;
    const inNorthDoorway =
      this.currentRoomId === 'room1' &&
      state.doorUnlocked &&
      Math.abs(nextX - room.doorPos.x) < 0.85 &&
      nextZ < -hd + 0.35;
    const inEastDoorway =
      (this.currentRoomId === 'room2' || this.currentRoomId === 'room4') &&
      state.doorUnlocked &&
      Math.abs(nextZ - room.doorPos.z) < 0.92 &&
      nextX > hw - 0.35;

    const minZ = inNorthDoorway ? -room.depth / 2 + 0.05 : -hd;
    const maxX = inEastDoorway ? room.width / 2 - 0.05 : hw;
    nextX = Math.max(-hw, Math.min(maxX, nextX));
    nextZ = Math.max(minZ, Math.min(hd, nextZ));

    for (const wall of room.walls) {
      if (inNorthDoorway && wall.id === 'wall_n') continue;
      if (inEastDoorway && wall.id === 'wall_e') continue;
      const res = resolveCircleRectCollision(nextX, nextZ, catRadius, wall.x, wall.z, wall.w, wall.d);
      nextX = res.x;
      nextZ = res.z;
    }

    if (this.currentRoomId === 'room2') {
      // Room 2 solid furniture, bay-divider & era-specific cornice colliders
      for (const box of getStudySolidColliders(cat.id)) {
        if (cat.y < box.maxY) {
          const res = resolveCircleRectCollision(
            nextX,
            nextZ,
            catRadius * 0.86,
            box.x,
            box.z,
            box.w,
            box.d,
          );
          nextX = res.x;
          nextZ = res.z;
        }
      }
    } else if (this.currentRoomId === 'room3') {
      // Room 3 solid furniture, iron pantry grate (until rusted & collapsed in 2022), stove & barricaded door colliders
      for (const box of getKitchenSolidColliders(cat.id, state)) {
        if (cat.y < box.maxY) {
          const res = resolveCircleRectCollision(
            nextX,
            nextZ,
            catRadius * 0.84,
            box.x,
            box.z,
            box.w,
            box.d,
          );
          nextX = res.x;
          nextZ = res.z;
        }
      }
    } else if (this.currentRoomId === 'room4') {
      // Room 4 solid grand piano case, 2056 collapsed floor hole, closed/tight harp blockers & cabinet colliders
      for (const box of getMusicSolidColliders(cat.id, state)) {
        if (cat.y < box.maxY) {
          const res = resolveCircleRectCollision(
            nextX,
            nextZ,
            catRadius * 0.84,
            box.x,
            box.z,
            box.w,
            box.d,
          );
          nextX = res.x;
          nextZ = res.z;
        }
      }
    } else {
      // Room 1 solid colliders (100% untouched)
      // Solid side collider for the central antique chest (present in both 1920 & 2022)
      if (cat.y < room.chestTopY - 0.16) {
        const res = resolveCircleRectCollision(
          nextX,
          nextZ,
          catRadius,
          room.chestPos.x,
          room.chestPos.z,
          1.12,
          0.78,
        );
        nextX = res.x;
        nextZ = res.z;
      }

      // Solid side collider for the tall bookshelf body (leaves clear margin for climbing ivy ledges!)
      if (cat.y < room.bookshelfTopY - 0.18) {
        const res = resolveCircleRectCollision(
          nextX,
          nextZ,
          catRadius * 0.82,
          room.bookshelfPos.x,
          room.bookshelfPos.z,
          0.74,
          1.64,
        );
        nextX = res.x;
        nextZ = res.z;
      }

      // Gentle center leg clearance under the low side table so jumping onto it is effortless
      if (cat.y < room.sideTableTopY - 0.22) {
        const res = resolveCircleRectCollision(
          nextX,
          nextZ,
          catRadius * 0.75,
          room.sideTablePos.x,
          room.sideTablePos.z,
          0.44,
          0.42,
        );
        nextX = res.x;
        nextZ = res.z;
      }
    }

    // --- Responsive Feline Jump Physics ---
    // 1. Update coyote timer (120ms grace period after walking off furniture edges) & input buffer
    const supportY = this.getSupportHeightAt(nextX, nextZ, cat.y, cat.id);
    jump.supportY = supportY;

    if (cat.grounded) {
      if (cat.y > supportY + 0.04) {
        // Walked off a furniture edge -> begin falling with 120ms coyote time!
        cat.grounded = false;
        jump.coyoteTimer = COYOTE_TIME_SEC;
      } else {
        jump.coyoteTimer = COYOTE_TIME_SEC;
      }
    } else {
      jump.coyoteTimer = Math.max(0, jump.coyoteTimer - dt);
    }

    if (jump.jumpBufferTimer > 0) {
      jump.jumpBufferTimer = Math.max(0, jump.jumpBufferTimer - dt);
    }

    // 2. Start ~50ms anticipation crouch when jump requested while grounded or in coyote time
    const canStartJump =
      !jump.anticipationActive && (cat.grounded || jump.coyoteTimer > 0);
    if (jump.jumpBufferTimer > 0 && canStartJump) {
      jump.anticipationActive = true;
      jump.anticipationTimer = JUMP_ANTICIPATION_SEC;
      jump.jumpBufferTimer = 0;
      jump.coyoteTimer = 0;
    }

    // 3. Complete 50ms anticipation -> crisp feline spring launch!
    if (jump.anticipationActive) {
      jump.anticipationTimer -= dt;
      if (jump.anticipationTimer <= 0) {
        jump.anticipationActive = false;
        cat.vy = JUMP_VELOCITY;
        cat.grounded = false;
        triggerCatSquashImpulse(rig, 1.18, 2.2);
        const launchSurface = this.detectSurfaceAt(cat.x, cat.y, cat.z, cat.id);
        soundEngine.playJumpTakeoff(cat.id, launchSurface);
      }
    }

    // 4. Asymmetric gravity: crisp ascent, much stronger gravity on descent (never floaty/lunar!)
    const wasGrounded = cat.grounded;
    const prevVy = cat.vy;

    if (!cat.grounded && !jump.anticipationActive) {
      let gravity = GRAVITY_DOWN;
      if (cat.vy > 0) {
        gravity = this.keys.has('Space') ? GRAVITY_UP : GRAVITY_UP_CUT;
      }
      cat.vy -= gravity * dt;
      cat.y += cat.vy * dt;

      if (cat.y <= supportY && cat.vy <= 0) {
        cat.y = supportY;
        cat.vy = 0;
        cat.grounded = true;
        jump.coyoteTimer = COYOTE_TIME_SEC;

        if (!wasGrounded) {
          // Elastic landing squash + 5 soft landing dust puffs + two-stage feline landing foley
          const impact = THREE.MathUtils.clamp(Math.abs(prevVy) / 10.5, 0.3, 1.0);
          triggerCatSquashImpulse(rig, 1 - 0.22 * impact, -3.4 * impact);
          this.spawnLandingDustPuffs(nextX, supportY, nextZ);
          const landSurface = this.detectSurfaceAt(nextX, supportY, nextZ, cat.id);
          soundEngine.playLanding(cat.id, landSurface, impact);
        }
      }
    } else if (cat.grounded) {
      cat.y = supportY;
      cat.vy = 0;
    }

    cat.x = nextX;
    cat.z = nextZ;
    cat.speed = Math.hypot(cat.x - prevX, cat.z - prevZ) / Math.max(dt, 0.001);
    cat.inVent = false;
    cat.abilityActive = false;

    const justLanded = !wasGrounded && cat.grounded;

    // Playful porcelain tea set reaction in Room 1: clinks, shifts & tilts on contact, paw trot or landing!
    if (this.currentRoomId === 'room1' && cat.y >= 0.34 && cat.y <= 0.78) {
      const teaDist = Math.hypot(cat.x - -2.26, cat.z - 1.76);
      if (teaDist < 0.7 && (cat.speed > 0.2 || justLanded)) {
        if (this.refs.teaSet?.nudge(cat.x, cat.z, justLanded ? 1.45 : 0.9)) {
          triggerCatSquashImpulse(rig, 1.06, 0.95);
          soundEngine.playPorcelainClink();
          if (cat.id === 'sol') {
            this.trigger1956HumanReaction();
          }
        }
      }
    }

    // Playful hanging copper pots reaction in Room 3: brush past them on the West shelves -> swing & metallic clink!
    if (this.currentRoomId === 'room3' && cat.y >= 0.85 && (cat.speed > 0.15 || justLanded)) {
      if (this.refs.kitchenRoom?.nudgeCopperPots(cat.x, cat.y, cat.z, Math.max(cat.speed, justLanded ? 1.8 : 0))) {
        soundEngine.playCopperPotClink();
        if (cat.id === 'sol') {
          this.trigger1956HumanReaction();
        }
      }
    }

    // Room 4 Live Interactive Music Room Reactions:
    // (a) Playable Grand Piano Keyboard (walking/jumping plays warm 1956 or detuned 2056 Tone.js notes!)
    if (this.currentRoomId === 'room4') {
      const onKeyboard =
        cat.grounded &&
        Math.abs(cat.y - MUSIC_KEYBOARD_TOP_Y) < 0.14 &&
        Math.abs(cat.x - MUSIC_KEYBOARD_POS.x) <= MUSIC_KEYBOARD_W / 2 + 0.08 &&
        Math.abs(cat.z - MUSIC_KEYBOARD_POS.z) <= MUSIC_KEYBOARD_D / 2 + 0.08;

      if (onKeyboard) {
        const keyFrac = THREE.MathUtils.clamp(
          (cat.x - (MUSIC_KEYBOARD_POS.x - MUSIC_KEYBOARD_W / 2)) / MUSIC_KEYBOARD_W,
          0,
          1,
        );
        const keyIdx = Math.min(20, Math.floor(keyFrac * 21));
        if (
          this.pianoKeyCooldown <= 0 &&
          (justLanded || (cat.speed > 0.22 && keyIdx !== this.lastPianoKeyIndex))
        ) {
          this.lastPianoKeyIndex = keyIdx;
          this.pianoKeyCooldown = justLanded ? 0.14 : 0.17;
          const norm = this.refs.musicRoom?.pressKeyAtWorldX(cat.x) ?? keyFrac;
          soundEngine.playPianoKeyStep(norm, this.getActiveYear());
        }
      } else {
        this.lastPianoKeyIndex = -1;
      }

      // (b) 1956 Spinning Turntable Bump: Sol jumps onto turntable & bumps tonearm -> vinyl scratch + human reaction!
      if (
        cat.id === 'sol' &&
        this.timelineBlend < 0.5 &&
        this.turntableBumpCooldown <= 0 &&
        cat.y >= MUSIC_TURNTABLE_TOP_Y - 0.16 &&
        Math.hypot(cat.x - MUSIC_TURNTABLE_POS.x, cat.z - MUSIC_TURNTABLE_POS.z) < 0.78 &&
        (cat.speed > 0.25 || justLanded)
      ) {
        this.turntableBumpCooldown = 4.2;
        this.refs.musicRoom?.triggerTurntableBump();
        soundEngine.playVinylScratch();
        triggerCatSquashImpulse(rig, 1.08, 1.15);
        this.trigger1956HumanReaction();
      }

      // (c) 2056 Snapped Piano Strings Metallic Plink when Nyx weaves inside the propped soundboard!
      if (
        cat.id === 'nyx' &&
        state.musicMetronomeWedged &&
        this.brokenStringCooldown <= 0 &&
        cat.y >= MUSIC_KEYBOARD_TOP_Y - 0.04 &&
        cat.z < MUSIC_PIANO_CENTER.z + 0.97 &&
        cat.z > MUSIC_PIANO_CENTER.z - 0.60 &&
        cat.speed > 0.25
      ) {
        this.brokenStringCooldown = 0.52;
        this.refs.musicRoom?.triggerBrokenStringBrush();
        soundEngine.playBrokenStringTwang();
      }
    }

    // --- Spontaneous Physical Contact & Proximity Interactions (ZERO [E] key!) ---
    if (this.chestBlockedCooldown > 0) {
      this.chestBlockedCooldown = Math.max(0, this.chestBlockedCooldown - dt);
    }

    const inputWorldX = _forward.x * inputForward + _right.x * inputRight;
    const inputWorldZ = _forward.z * inputForward + _right.z * inputRight;
    const r1Opts = {
      woodenBoxLanded: this.woodenBoxLanded,
      chestReadyForKey: this.chestOpenedTimer >= 0.45,
    };

    this.activeProximity = findProximityInteractable(room, state, cat, r1Opts);
    const contact = evaluateSpontaneousContact(
      room,
      state,
      cat,
      inputWorldX,
      inputWorldZ,
      justLanded,
      r1Opts,
    );

    if (contact) {
      if (
        contact.mode === 'scratch' &&
        (contact.id === 'study_rope' || contact.id === 'chest_rope' || contact.id === 'music_tassel')
      ) {
        const isChestRope = contact.id === 'chest_rope';
        const isTassel = contact.id === 'music_tassel';
        this.activeContactId = contact.id;
        this.ropeScratching = contact.id === 'study_rope';
        this.chestRopeScratching = isChestRope;
        this.tasselScratching = isTassel;

        const prevFray = isTassel
          ? this.tasselFrayProgress
          : isChestRope
            ? this.chestRopeFrayProgress
            : this.ropeFrayProgress;
        const nextFray = Math.min(1, prevFray + dt / contact.requiredSec);
        if (isTassel) {
          this.tasselFrayProgress = nextFray;
        } else if (isChestRope) {
          this.chestRopeFrayProgress = nextFray;
        } else {
          this.ropeFrayProgress = nextFray;
        }
        this.contactCharge = nextFray;

        // Rhythmic claw stroke audio + flying hemp/gold fibers every ~0.23s
        this.ropeScratchStrokeTimer -= dt;
        if (this.ropeScratchStrokeTimer <= 0) {
          this.ropeScratchStrokeTimer = 0.23;
          triggerCatPawSwipeAnimation(rig);
          triggerCatSquashImpulse(rig, 1.09, 1.35);
          soundEngine.playRopeScratchStroke(nextFray);
          if (isTassel) {
            this.refs.musicRoom?.emitTasselThreadBurst(0.7 + nextFray * 0.85);
          } else if (isChestRope) {
            this.refs.chest?.emitRopeFiberBurst(0.65 + nextFray * 0.75);
          } else {
            this.refs.studyRoom?.emitRopeFiberBurst(0.65 + nextFray * 0.75);
          }
        }

        if (nextFray >= 1) {
          this.ropeScratching = false;
          this.chestRopeScratching = false;
          this.tasselScratching = false;
          this.activeContactId = null;
          this.contactHoldSec = 0;
          this.contactCharge = 0;
          this.commitSpontaneousInteraction(cat, contact.id);
        }
      } else {
        this.ropeScratching = false;
        this.chestRopeScratching = false;
        this.tasselScratching = false;
        this.ropeScratchStrokeTimer = 0;

        if (this.activeContactId !== contact.id) {
          this.activeContactId = contact.id;
          this.contactHoldSec = 0;
        }

        if (contact.immediate) {
          this.contactHoldSec = contact.requiredSec;
        } else {
          this.contactHoldSec += dt;
        }
        this.contactCharge = Math.min(1, this.contactHoldSec / Math.max(0.05, contact.requiredSec));

        if (this.contactHoldSec >= contact.requiredSec) {
          const firedId = contact.id;
          this.activeContactId = null;
          this.contactHoldSec = 0;
          this.contactCharge = 0;
          this.commitSpontaneousInteraction(cat, firedId);
        }
      }
    } else {
      // Natural pause: rope/tassel fraying stays worn (does NOT vanish!), short push charge relaxes smoothly
      this.ropeScratching = false;
      this.chestRopeScratching = false;
      this.tasselScratching = false;
      this.ropeScratchStrokeTimer = 0;
      this.activeContactId = null;
      this.contactHoldSec = Math.max(0, this.contactHoldSec - dt * 2.5);
      this.contactCharge = Math.max(0, this.contactCharge - dt * 3.5);
    }
  }

  private updateRoomVisuals(dt: number) {
    const state = this.roomState;
    const viewCat = this.controlledCat;

    // In gameplay, partner cat appears as a subtle echo from the overlapping century
    if (this.inLobby) {
      setCatEchoMode(this.nyxRig, false);
      setCatEchoMode(this.solRig, false);
    } else {
      setCatEchoMode(this.nyxRig, viewCat !== 'nyx');
      setCatEchoMode(this.solRig, viewCat !== 'sol');
    }

    if (this.currentRoomId === 'room2') {
      const studyRes = this.refs.studyRoom?.update(
        {
          ladderStop: state.ladderStop,
          ropeCut: state.ropeCut,
          notebookRead: state.notebookRead,
          redBookDropped: state.redBookDropped,
          counterweightFreed: state.counterweightFreed,
          doorUnlocked: state.doorUnlocked,
        },
        this.timelineBlend,
        this.elapsed,
        dt,
        {
          proximityTarget: this.activeProximity?.id ?? null,
          contactTarget: this.activeContactId,
          contactCharge: this.contactCharge,
          ropeFray: this.ropeFrayProgress,
          ropeScratching: this.ropeScratching,
        },
      );
      if (studyRes?.redBookJustLanded) {
        soundEngine.playBookDrop();
        this.refs.studyRoom?.triggerBookReleasePulse();
        this.spawnResonanceWave(
          LADDER_STOP_X.right + 0.24,
          STUDY_RAIL_Z + 0.62,
          0xffc666,
          6.4,
          1.2,
          0.78,
        );
      }
      if (studyRes?.counterweightJustDropped) {
        if (!state.doorUnlocked) {
          state.doorUnlocked = true;
          this.stateDirty = true;
        }
        soundEngine.playClockChime();
        soundEngine.playSuccessChord();
        this.refs.studyRoom?.triggerClockChimeGlow();
        this.spawnResonanceWave(
          LADDER_STOP_X.center,
          STUDY_BOOKCASE_Z + 0.55,
          0xffd578,
          14.5,
          1.75,
          0.88,
        );
      }
    } else if (this.currentRoomId === 'room3') {
      // --- ROOM 3 (La Cucina): 100% Physical, Zero Magic ---
      const kitchenRes = this.refs.kitchenRoom?.update(
        {
          kitchenLatchOpened: state.kitchenLatchOpened,
          kitchenJar1Dropped: state.kitchenJar1Dropped,
          kitchenJar2Dropped: state.kitchenJar2Dropped,
          hasKitchenKey: state.hasKitchenKey,
          doorUnlocked: state.doorUnlocked,
        },
        this.timelineBlend,
        this.elapsed,
        dt,
        {
          proximityTarget: this.activeProximity?.id ?? null,
          contactTarget: this.activeContactId,
          contactCharge: this.contactCharge,
        },
      );
      if (kitchenRes?.jar1JustLanded) {
        soundEngine.playJarDropThud(1);
      }
      if (kitchenRes?.jar2JustLanded) {
        soundEngine.playJarDropThud(2);
      }
      if (kitchenRes?.dumbwaiterJustStartedDescent) {
        soundEngine.playDumbwaiterPulleyDescent();
      }
    } else if (this.currentRoomId === 'room4') {
      // --- ROOM 4 (La Sala da Musica): 100% Physical, Zero Magic ---
      this.refs.musicRoom?.update(
        {
          musicCurtainDropped: state.musicCurtainDropped,
          musicMetronomeWedged: state.musicMetronomeWedged,
          hasMusicKey: state.hasMusicKey,
          doorUnlocked: state.doorUnlocked,
        },
        this.timelineBlend,
        this.elapsed,
        dt,
        {
          proximityTarget: this.activeProximity?.id ?? null,
          contactTarget: this.activeContactId,
          contactCharge: this.contactCharge,
          tasselFray: this.tasselFrayProgress,
          tasselScratching: this.tasselScratching,
        },
      );
    } else {
      // --- ROOM 1 (Il Salotto): 100% Physical, Zero Magic ---
      const proxId = this.activeProximity?.id ?? null;
      const proxVal = this.activeProximity?.proximity ?? 0;

      // Action 1 (1956): Terracotta climbing-vine pot breaking onto the damp floor crack
      const potRes = this.refs.terracottaVinePot?.update(
        state.waterSpilled,
        this.timelineBlend,
        this.elapsed,
        dt,
        proxId === 'water_pitcher' ? proxVal : 0,
        this.activeContactId === 'water_pitcher' ? this.contactCharge : 0,
      );
      if (potRes?.justImpacted) {
        soundEngine.playPotSplash();
      }

      // Consequence (2056): Century-old woody climbing vine enveloping the upright bookshelf corner
      this.refs.centuryVineOvergrowth?.update(state.waterSpilled, this.timelineBlend, this.elapsed, dt);

      // Playful coffee table porcelain tea set spring physics
      this.refs.teaSet?.update(dt);

      // Action 3 (2056): Closed wooden box falling, breaking open, scattering yellowed papers & rolling brass key
      const boxRes = this.refs.woodenBoxAndKey?.update(
        state.woodenBoxDropped,
        state.hasChestKey || state.chestOpened,
        this.timelineBlend,
        this.elapsed,
        dt,
        proxId === 'wooden_box' ? proxVal : 0,
        this.activeContactId === 'wooden_box' ? this.contactCharge : 0,
        proxId === 'brass_key_pickup' ? proxVal : 0,
      );
      if (boxRes) {
        this.woodenBoxLanded = boxRes.landed;
        if (boxRes.justImpacted) {
          soundEngine.playWoodenBoxBreak();
        }
      }

      // Action 2 & 4 (1920 & 2022): Rope-bound central chest -> opens physically revealing wrought-iron door key
      if (state.chestOpened) {
        this.chestOpenedTimer = Math.min(2, this.chestOpenedTimer + dt);
      } else {
        this.chestOpenedTimer = 0;
      }
      this.refs.chest?.update(
        state.chestRopeCut,
        state.chestOpened,
        state.hasDoorKey || state.doorUnlocked,
        this.timelineBlend,
        this.elapsed,
        dt,
        proxId === 'chest_rope' ? proxVal : 0,
        this.chestRopeFrayProgress,
        this.chestRopeScratching,
        proxId === 'chest_unlock' || proxId === 'door_key_pickup' ? proxVal : 0,
      );

      // Exterior balcony & rain
      this.refs.exterior?.update(this.elapsed, dt, this.timelineBlend);
    }

    // Sync carried key visibly in Nyx's mouth in Room 1, Room 3 & Room 4 (hidden in lobby / Room 2 / echo mode)
    const nyxMouthKey =
      !this.inLobby && this.currentRoomId === 'room1'
        ? state.hasDoorKey
          ? 'iron'
          : state.hasChestKey
            ? 'brass'
            : 'none'
        : !this.inLobby && this.currentRoomId === 'room3'
          ? state.hasKitchenKey
            ? 'brass'
            : 'none'
          : !this.inLobby && this.currentRoomId === 'room4'
            ? state.hasMusicKey
              ? 'brass'
              : 'none'
            : 'none';
    setCatCarriedKey(this.nyxRig, nyxMouthKey);
    setCatCarriedKey(this.solRig, 'none');

    // Grand Victorian double oak doors (North in Room 1, East in Room 2)
    this.refs.exitDoor?.update(state.doorUnlocked, this.timelineBlend, this.elapsed, dt);

    // 1956 <-> 2056 narrative domestic traces, frosted-glass human presence & Nyx sensory memory fragments
    const activeCat = this.getActiveCatState();
    const eraRes = this.refs.eraProps?.update(
      this.timelineBlend,
      this.elapsed,
      dt,
      this.controlledCat,
      activeCat.x,
      activeCat.y,
      activeCat.z,
      activeCat.speed,
      this.inLobby,
    );
    if (eraRes?.triggeredMemory) {
      soundEngine.playMemoryFragment(eraRes.triggeredMemory.kind);
    }
    if (eraRes?.triggeredDomesticCuriosity) {
      this.trigger1956HumanReaction();
    }

    if (this.refs.dustPoints) {
      this.refs.dustPoints.rotation.y = Math.sin(this.elapsed * 0.07) * 0.06;
    }
  }

  private updateCamera(dt: number) {
    if (this.inLobby) {
      // Closer elevated 3/4 diorama establishing shot framing the cozy Victorian parlor
      const sway = Math.sin(this.elapsed * 0.22) * 0.45;
      _camTargetPos.set(8.15 + sway, 9.1, 10.85 + Math.cos(this.elapsed * 0.18) * 0.22);
      _camLookTarget.set(-0.3, 0.65, -0.25);
    } else {
      // Semi-isometric 3/4 diorama camera brought ~15% closer for crisp cat readability
      const cat = this.getActiveCatState();
      const followX = THREE.MathUtils.clamp(cat.x * 0.5, -2.95, 2.95);
      const followZ = THREE.MathUtils.clamp(cat.z * 0.5, -2.5, 2.5);

      _camLookTarget.set(followX, 0.48 + cat.y * 0.42, followZ);
      _camTargetPos.set(followX + 7.05, 8.2 + cat.y * 0.35, followZ + 9.45);
    }

    const smooth = this.inLobby ? 2.6 : 4.4;
    this.camera.position.x = THREE.MathUtils.damp(this.camera.position.x, _camTargetPos.x, smooth, dt);
    this.camera.position.y = THREE.MathUtils.damp(this.camera.position.y, _camTargetPos.y, smooth, dt);
    this.camera.position.z = THREE.MathUtils.damp(this.camera.position.z, _camTargetPos.z, smooth, dt);

    _camLookCurrent.x = THREE.MathUtils.damp(_camLookCurrent.x, _camLookTarget.x, smooth + 1.2, dt);
    _camLookCurrent.y = THREE.MathUtils.damp(_camLookCurrent.y, _camLookTarget.y, smooth + 1.2, dt);
    _camLookCurrent.z = THREE.MathUtils.damp(_camLookCurrent.z, _camLookTarget.z, smooth + 1.2, dt);
    this.camera.lookAt(_camLookCurrent);
  }

  private computeFloatingPrompt(): FloatingInteractPrompt | null {
    // Zero [E] badges or floating text labels — all interactions are purely physical & diegetic!
    return null;
  }

  private updateAcousticRings(dt: number) {
    for (let i = this.acousticRings.length - 1; i >= 0; i--) {
      const r = this.acousticRings[i];
      r.age += dt;
      const t = r.age / r.maxAge;
      if (t >= 1) {
        r.mesh.geometry.dispose();
        (r.mesh.material as THREE.Material).dispose();
        this.ringGroup.remove(r.mesh);
        this.acousticRings.splice(i, 1);
        continue;
      }
      const easeOut = 1 - Math.pow(1 - t, 2);
      const scale = 1 + easeOut * r.expandTo;
      r.mesh.scale.set(scale, scale, 1);
      (r.mesh.material as THREE.MeshBasicMaterial).opacity = (1 - t) * (1 - t) * r.baseOpacity;
    }

    for (let i = this.dustPuffs.length - 1; i >= 0; i--) {
      const p = this.dustPuffs[i];
      p.age += dt;
      const t = p.age / p.maxAge;
      if (t >= 1) {
        (p.sprite.material as THREE.Material).dispose();
        this.ringGroup.remove(p.sprite);
        this.dustPuffs.splice(i, 1);
        continue;
      }
      const drag = Math.exp(-5.5 * dt);
      p.vx *= drag;
      p.vz *= drag;
      p.vy = Math.max(-0.15, p.vy - 1.1 * dt);
      p.sprite.position.x += p.vx * dt;
      p.sprite.position.y += p.vy * dt;
      p.sprite.position.z += p.vz * dt;
      const s = p.baseScale * (1 + t * 1.15);
      p.sprite.scale.set(s, s, 1);
      (p.sprite.material as THREE.SpriteMaterial).opacity = (1 - t) * (1 - t) * 0.52;
    }
  }

  private emitHud() {
    if (this.inLobby) return;
    this.callbacks.onHudUpdate({
      roomId: this.currentRoomId,
      roomLabel:
        this.currentRoomId === 'room4'
          ? 'Stanza 4'
          : this.currentRoomId === 'room3'
            ? 'Stanza 3'
            : this.currentRoomId === 'room2'
              ? 'Stanza 2'
              : 'Stanza 1',
      activeCat: this.controlledCat,
      year: this.getActiveYear(),
      doorUnlocked: this.roomState.doorUnlocked,
      prompt: this.computeFloatingPrompt(),
    });
  }

  private afterDraw(cb: () => void) {
    const gl = this.renderer.getContext() as WebGL2RenderingContext;
    if (gl && typeof gl.fenceSync === 'function') {
      const sync = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0);
      gl.flush();
      const poll = () => {
        if (this.disposed) return;
        const state = sync && gl.getSyncParameter(sync, gl.SYNC_STATUS);
        if (state === gl.UNSIGNALED) {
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

  private tick = () => {
    if (this.disposed) return;
    const dt = Math.min(0.05, this.clock.getDelta() || 0.016);
    this.elapsed += dt;

    if (!this.inLobby) {
      this.updatePlayerMovement(dt);

      if (this.mode !== 'local' && this.hasRemotePose) {
        const remote = this.controlledCat === 'nyx' ? this.solState : this.nyxState;
        remote.x = THREE.MathUtils.damp(remote.x, this.remoteTargetPos.x, 14, dt);
        remote.y = THREE.MathUtils.damp(remote.y, this.remoteTargetPos.y, 14, dt);
        remote.z = THREE.MathUtils.damp(remote.z, this.remoteTargetPos.z, 14, dt);
        let diff = this.remoteTargetRotY - remote.rotY;
        while (diff > Math.PI) diff -= Math.PI * 2;
        while (diff < -Math.PI) diff += Math.PI * 2;
        remote.rotY += diff * Math.min(1, dt * 14);
      }

      // Trigger smooth room completion when either cat crosses the glowing open doorway threshold (or unlocks the high Kitchen exit window)!
      if (this.mode !== 'coop-guest' && this.roomState.doorUnlocked && !this.roomClearedTriggered) {
        if (this.currentRoomId === 'room3') {
          if (this.doorOpenDelayTimer < 0) {
            this.doorOpenDelayTimer = 0.85;
          }
        } else {
          const doorX = this.blueprint.doorPos.x;
          const doorZ = this.blueprint.doorPos.z;
          const active = this.getActiveCatState();
          const other = active.id === 'nyx' ? this.solState : this.nyxState;

          const isAtThreshold = (c: CatActorState) =>
            this.currentRoomId === 'room2' || this.currentRoomId === 'room4'
              ? Math.abs(c.z - doorZ) < 1.15 && c.x >= doorX - 0.36
              : Math.abs(c.x - doorX) < 1.15 && c.z <= doorZ + 0.36;

          if ((isAtThreshold(active) || isAtThreshold(other)) && this.doorOpenDelayTimer < 0) {
            this.doorOpenDelayTimer = 0.28;
          }
        }

        if (this.doorOpenDelayTimer > 0) {
          this.doorOpenDelayTimer -= dt;
          if (this.doorOpenDelayTimer <= 0 && !this.roomClearedTriggered) {
            this.roomClearedTriggered = true;
            this.callbacks.onRoomCompleted(this.currentRoomId);
          }
        }
      }

      if (this.mode !== 'local') {
        this.poseSendAccum += dt;
        if (this.poseSendAccum >= 0.04) {
          this.poseSendAccum = 0;
          const active = this.getActiveCatState();
          active.posture = getCatPostureState(
            active.id === 'nyx' ? this.nyxRig : this.solRig,
          );
          this.callbacks.onSendMessage({
            type: 'cat:pose',
            cat: { ...active },
          });
        }
        if (this.mode === 'coop-host') {
          this.stateSendAccum += dt;
          if (this.stateDirty || this.stateSendAccum >= 0.45) {
            this.stateDirty = false;
            this.stateSendAccum = 0;
            this.callbacks.onSendMessage({
              type: 'room:state',
              state: this.roomState,
            });
          }
        }
      }

      this.hudEmitAccum += dt;
      if (this.hudEmitAccum >= 0.12) {
        this.hudEmitAccum = 0;
        this.emitHud();
      }
    }

    if (this.humanReactionCooldown > 0) {
      this.humanReactionCooldown = Math.max(0, this.humanReactionCooldown - dt);
    }
    if (this.solMeowAlertTimer > 0) {
      this.solMeowAlertTimer = Math.max(0, this.solMeowAlertTimer - dt);
    }
    if (this.pianoKeyCooldown > 0) {
      this.pianoKeyCooldown = Math.max(0, this.pianoKeyCooldown - dt);
    }
    if (this.turntableBumpCooldown > 0) {
      this.turntableBumpCooldown = Math.max(0, this.turntableBumpCooldown - dt);
    }
    if (this.brokenStringCooldown > 0) {
      this.brokenStringCooldown = Math.max(0, this.brokenStringCooldown - dt);
    }

    this.updateTimelineAtmosphere(dt);
    this.updateRoomVisuals(dt);

    // Relative partner gaze
    const dxNS = this.solState.x - this.nyxState.x;
    const dzNS = this.solState.z - this.nyxState.z;
    const distNS = Math.hypot(dxNS, dzNS);
    let nyxPartnerYaw: number | null = null;
    let solPartnerYaw: number | null = null;
    if (distNS > 0.25 && distNS < 8.5) {
      let dN = Math.atan2(dxNS, dzNS) - this.nyxState.rotY;
      while (dN > Math.PI) dN -= Math.PI * 2;
      while (dN < -Math.PI) dN += Math.PI * 2;
      nyxPartnerYaw = dN;

      let dS = Math.atan2(-dxNS, -dzNS) - this.solState.rotY;
      while (dS > Math.PI) dS -= Math.PI * 2;
      while (dS < -Math.PI) dS += Math.PI * 2;
      solPartnerYaw = dS;
    }

    const nyxIsRemote = this.mode !== 'local' && this.controlledCat !== 'nyx';
    const solIsRemote = this.mode !== 'local' && this.controlledCat !== 'sol';

    // Curious head & ear gaze toward nearby interactive object (world-only visual cue!)
    let nyxCuriousYaw: number | null = null;
    let nyxCuriousPitch = 0;
    let solCuriousYaw: number | null = null;
    let solCuriousPitch = 0;
    if (!this.inLobby && this.activeProximity) {
      const ac = this.getActiveCatState();
      const dx = this.activeProximity.worldX - ac.x;
      const dy = this.activeProximity.worldY - (ac.y + 0.34);
      const dz = this.activeProximity.worldZ - ac.z;
      const horiz = Math.hypot(dx, dz);
      if (horiz > 0.08) {
        let relYaw = Math.atan2(dx, dz) - ac.rotY;
        while (relYaw > Math.PI) relYaw -= Math.PI * 2;
        while (relYaw < -Math.PI) relYaw += Math.PI * 2;
        const relPitch = Math.atan2(dy, horiz);
        if (ac.id === 'nyx') {
          nyxCuriousYaw = relYaw;
          nyxCuriousPitch = relPitch;
        } else {
          solCuriousYaw = relYaw;
          solCuriousPitch = relPitch;
        }
      }
    }

    // When Nyx meows in 2056, Sol immediately perks his ears & turns sharply toward Nyx's echo!
    let solEarPerkBoost = 0;
    if (!this.inLobby && this.solMeowAlertTimer > 0) {
      const dx = this.solMeowAlertTarget.x - this.solState.x;
      const dy = this.solMeowAlertTarget.y + 0.34 - (this.solState.y + 0.34);
      const dz = this.solMeowAlertTarget.z - this.solState.z;
      const horiz = Math.hypot(dx, dz);
      if (horiz > 0.06) {
        let relYaw = Math.atan2(dx, dz) - this.solState.rotY;
        while (relYaw > Math.PI) relYaw -= Math.PI * 2;
        while (relYaw < -Math.PI) relYaw += Math.PI * 2;
        solCuriousYaw = relYaw;
        solCuriousPitch = Math.atan2(dy, horiz);
      }
      solEarPerkBoost = Math.min(1, this.solMeowAlertTimer / 0.55);
    }

    this.nyxRig.root.position.set(this.nyxState.x, this.nyxState.y, this.nyxState.z);
    this.nyxRig.root.rotation.y = this.nyxState.rotY;
    animateCatRig(this.nyxRig, {
      time: this.elapsed,
      dt,
      speed: this.nyxState.speed,
      grounded: this.nyxState.grounded,
      inVent: false,
      abilityActive: false,
      sprinting: this.nyxState.sprinting,
      turnRate: this.nyxTurnRate,
      verticalVel: this.nyxState.vy,
      partnerRelYaw: nyxPartnerYaw,
      curiousTargetYaw: nyxCuriousYaw,
      curiousTargetPitch: nyxCuriousPitch,
      forceSit: nyxIsRemote
        ? this.nyxState.posture === 'sitting_down' || this.nyxState.posture === 'sitting_idle'
        : undefined,
      timelineBlend: this.timelineBlend,
      jumpAnticipating: this.nyxJump.anticipationActive,
      heightAboveSupport: Math.max(0, this.nyxState.y - this.nyxJump.supportY),
      onPawStep:
        !this.inLobby && this.controlledCat === 'nyx'
          ? () => {
              const surf = this.detectSurfaceAt(
                this.nyxState.x,
                this.nyxState.y,
                this.nyxState.z,
                'nyx',
              );
              soundEngine.playPawStep(
                'nyx',
                surf,
                this.nyxState.speed / 2.6,
                !!this.nyxState.sprinting,
              );
            }
          : undefined,
    });

    this.solRig.root.position.set(this.solState.x, this.solState.y, this.solState.z);
    this.solRig.root.rotation.y = this.solState.rotY;
    animateCatRig(this.solRig, {
      time: this.elapsed,
      dt,
      speed: this.solState.speed,
      grounded: this.solState.grounded,
      inVent: false,
      abilityActive: false,
      sprinting: this.solState.sprinting,
      turnRate: this.solTurnRate,
      verticalVel: this.solState.vy,
      partnerRelYaw: solPartnerYaw,
      curiousTargetYaw: solCuriousYaw,
      curiousTargetPitch: solCuriousPitch,
      earPerkBoost: solEarPerkBoost,
      scratchingActive:
        !this.inLobby &&
        this.controlledCat === 'sol' &&
        (this.ropeScratching || this.chestRopeScratching || this.tasselScratching),
      forceSit: solIsRemote
        ? this.solState.posture === 'sitting_down' || this.solState.posture === 'sitting_idle'
        : undefined,
      timelineBlend: this.timelineBlend,
      jumpAnticipating: this.solJump.anticipationActive,
      heightAboveSupport: Math.max(0, this.solState.y - this.solJump.supportY),
      onPawStep:
        !this.inLobby && this.controlledCat === 'sol'
          ? () => {
              const surf = this.detectSurfaceAt(
                this.solState.x,
                this.solState.y,
                this.solState.z,
                'sol',
              );
              soundEngine.playPawStep(
                'sol',
                surf,
                this.solState.speed / 2.6,
                !!this.solState.sprinting,
              );
            }
          : undefined,
    });

    this.updateAcousticRings(dt);
    this.updateCamera(dt);

    if (this.composer && !this.isSoftwareGl) {
      this.composer.render();
    } else {
      this.renderer.render(this.scene, this.camera);
    }

    if (this.isSoftwareGl) {
      this.afterDraw(this.tick);
    } else {
      this.frameId = requestAnimationFrame(this.tick);
    }
  };

  private onKeyDown(e: KeyboardEvent) {
    soundEngine.unlock();
    if (this.inputLocked || this.inLobby) return;
    if (e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement) {
      return;
    }

    if (['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Tab'].includes(e.code)) {
      e.preventDefault();
    }

    const wasDown = this.keys.has(e.code);
    this.keys.add(e.code);
    if (wasDown) return;

    if (e.code === 'Space') {
      const jump = this.controlledCat === 'nyx' ? this.nyxJump : this.solJump;
      jump.jumpBufferTimer = JUMP_BUFFER_SEC;
    } else if (e.code === 'KeyQ') {
      this.triggerMeow();
    } else if (e.code === 'Tab' && this.mode === 'local') {
      this.switchLocalCat();
    }
  }

  private onKeyUp(e: KeyboardEvent) {
    this.keys.delete(e.code);
  }

  private onResize() {
    const w = this.container.clientWidth || window.innerWidth;
    const h = this.container.clientHeight || window.innerHeight;
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h);
    if (this.composer) {
      this.composer.setSize(w, h);
    }
  }

  public dispose() {
    this.disposed = true;
    cancelAnimationFrame(this.frameId);
    clearTimeout(this.frameId);
    window.removeEventListener('keydown', this.boundKeyDown);
    window.removeEventListener('keyup', this.boundKeyUp);
    window.removeEventListener('resize', this.boundResize);
    this.renderer.domElement.removeEventListener('webglcontextlost', this.boundContextLost);

    disposeObjectTree(this.roomGroup);
    disposeObjectTree(this.ringGroup);
    this.contactShadowTex.dispose();
    this.softGlowTex.dispose();
    this.composer?.dispose();
    this.renderer.dispose();
    if (this.renderer.domElement.parentNode === this.container) {
      this.container.removeChild(this.renderer.domElement);
    }
  }
}
