import * as THREE from 'three';
import { GLTFLoader, type GLTF } from 'three/examples/jsm/loaders/GLTFLoader.js';
import * as SkeletonUtils from 'three/examples/jsm/utils/SkeletonUtils.js';
import { buildVictorianKeyMesh } from './puzzleProps';
import { CatId, CatPostureState } from './types';

export type CarriedKeyKind = 'none' | 'brass' | 'iron';

/**
 * External GLB quadruped cat loader & controller (`/cat.glb` from `public/`):
 * - Loads `/cat.glb` once and clones cleanly (`SkeletonUtils.clone` when rigged, `.clone(true)` otherwise)
 * - Auto-normalizes scale, exact floor pivot (`y = 0`), and forward `+Z` orientation via bounding box
 * - Uses the GLB mesh cleanly as-is (zero extra procedural eye/muzzle geometry), tinting only the coat
 *   into soft matte terracotta orange (Sol) or velvety charcoal-black with rim light (Nyx) while keeping
 *   eyes, pupils, and facial accents crisp and legible
 * - Applies the same cloned silhouette with a translucent Fresnel shader for the two spectral echoes
 * - Connects embedded `Idle`/`Walk`/`Run` (and optional `Sit`/`Jump`) clips via `AnimationMixer` with
 *   speed-synced playback, plus a clean whole-container motion fallback if a rigid GLB is provided
 */

const CAT_GLB_URL = '/cat.glb';
const TARGET_CAT_HEIGHT = 0.54;
const MAX_CAT_FOOTPRINT = 0.88;
const IDLE_BEFORE_SIT_SEC = 4.5;
const TROT_CYCLE_DIST = 0.54;
const GALLOP_CYCLE_DIST = 0.82;

type AnimSlot = 'idle' | 'sit' | 'walk' | 'run' | 'jump';

interface LoadedCatTemplate {
  scene: THREE.Group;
  animations: THREE.AnimationClip[];
  hasSkeleton: boolean;
  yawOffset: number;
  scaleFactor: number;
  pivotOffset: THREE.Vector3;
}

interface CatAnimRig {
  mixer: THREE.AnimationMixer;
  actions: Partial<Record<AnimSlot, THREE.AnimationAction>>;
  activeAction: THREE.AnimationAction | null;
  activeSlot: AnimSlot | null;
  singleClipMode: boolean;
}

interface CatVisualRuntime {
  motionGroup: THREE.Group;
  modelHolder: THREE.Group;
  meshes: THREE.Mesh[];
  velvetUniforms: Array<{
    uRimColor: { value: THREE.Color };
    uRimStrength: { value: number };
  }>;
  echoUniforms: {
    uTime: { value: number };
  };
  animRig: CatAnimRig | null;
  modelLoaded: boolean;
  posture: CatPostureState;
  motionTime: number;
  stridePhase: number;
  lastStepHalf: number;
  idleTimer: number;
  sitBlend: number;
  sitTime: number;
  sitActive: boolean;
  smoothSpeed: number;
  smoothTurn: number;
  smoothYawGaze: number;
  smoothCuriousYaw: number;
  smoothCuriousPitch: number;
  headBone: THREE.Object3D | null;
  earBones: THREE.Object3D[];
  wasGrounded: boolean;
  meowTimer: number;
  pawSwipeTimer: number;
  squashY: number;
  squashVel: number;
  carriedKey: CarriedKeyKind;
  mouthKeyHolder: THREE.Group;
  mouthBrassKey: THREE.Group;
  mouthIronKey: THREE.Group;
}

export interface CatAnimateInput {
  time: number;
  dt: number;
  speed: number;
  grounded: boolean;
  inVent: boolean;
  abilityActive: boolean;
  sprinting?: boolean;
  turnRate?: number;
  verticalVel?: number;
  /** Optional relative yaw (rad in cat local frame) toward partner cat for curious idle gaze */
  partnerRelYaw?: number | null;
  /** Optional relative yaw & pitch toward a nearby interactive object for curious head/ear orientation */
  curiousTargetYaw?: number | null;
  curiousTargetPitch?: number;
  /** Optional 0..1 alert ear-perk & head snap boost (e.g. Sol hearing Nyx's cross-century meow echo) */
  earPerkBoost?: number;
  /** True while Sol is spontaneously claw-scratching the taut hemp rope */
  scratchingActive?: boolean;
  /** Optional remote posture override (for WebRTC partner sync) */
  forceSit?: boolean;
  /** 0 = 1920 warm amber, 1 = 2022 cool moonlight (tints soft velvet rim light) */
  timelineBlend?: number;
  /** True during the ~50ms pre-jump anticipation crouch */
  jumpAnticipating?: boolean;
  /** Height of cat above ground/furniture support for grounding shadow */
  heightAboveSupport?: number;
  /** Optional callback fired softly on each grounded paw step contact */
  onPawStep?: () => void;
}

export interface CatRig {
  id: CatId;
  root: THREE.Group;
  shadowMesh: THREE.Mesh;
  shadowMat: THREE.MeshBasicMaterial;
  collarGem: THREE.Mesh;
  abilityAura: THREE.Mesh;
  abilityLight: THREE.PointLight;
  echoMaterial: THREE.MeshStandardMaterial;
  originalMaterials: Map<THREE.Mesh, THREE.Material | THREE.Material[]>;
  isEcho: boolean;
  runtime: CatVisualRuntime;
  ready: Promise<void>;
}

const RIM_NYX_1920 = new THREE.Color('#f0c48a');
const RIM_NYX_2022 = new THREE.Color('#a4ceff');
const RIM_SOL_1920 = new THREE.Color('#ffe4b4');
const RIM_SOL_2022 = new THREE.Color('#b0d4ff');

// Module-level scratch objects (zero per-frame allocations)
const _tmpBox = new THREE.Box3();
const _tmpSize = new THREE.Vector3();
const _tmpCenter = new THREE.Vector3();
const _tmpVecA = new THREE.Vector3();
const _tmpVecB = new THREE.Vector3();

let catTemplatePromise: Promise<LoadedCatTemplate | null> | null = null;

function isSecondaryLodMesh(obj: THREE.Object3D): boolean {
  return /lod[1-9]/i.test(obj.name || '');
}

/**
 * Computes a cardinal Y rotation offset so the quadruped cat always faces strictly along +Z.
 */
function detectForwardYawOffset(scene: THREE.Object3D, rawBox: THREE.Box3): number {
  let headBone: THREE.Object3D | null = null;
  let hipBone: THREE.Object3D | null = null;

  scene.traverse((obj) => {
    const name = obj.name || '';
    if (!headBone && /(^|[^a-z])(head|skull|snout|nose)([^a-z]|$)/i.test(name)) {
      headBone = obj;
    }
    if (!hipBone && /(^|[^a-z])(hip|hips|pelvis|rump)([^a-z]|$)/i.test(name)) {
      hipBone = obj;
    }
  });

  if (headBone && hipBone) {
    (headBone as THREE.Object3D).getWorldPosition(_tmpVecA);
    (hipBone as THREE.Object3D).getWorldPosition(_tmpVecB);
    const dx = _tmpVecA.x - _tmpVecB.x;
    const dz = _tmpVecA.z - _tmpVecB.z;
    if (dx * dx + dz * dz > 1e-5) {
      const currentYaw = Math.atan2(dx, dz);
      const snappedCardinal = Math.round(currentYaw / (Math.PI / 2)) * (Math.PI / 2);
      return -snappedCardinal;
    }
  }

  rawBox.getSize(_tmpSize);
  if (_tmpSize.x > _tmpSize.z * 1.15) {
    rawBox.getCenter(_tmpCenter);
    let posHalfHighY = 0;
    let negHalfHighY = 0;
    let posCount = 0;
    let negCount = 0;
    const midY = _tmpCenter.y;

    scene.traverse((obj) => {
      if (!(obj instanceof THREE.Mesh) || isSecondaryLodMesh(obj)) return;
      const posAttr = obj.geometry?.attributes?.position as THREE.BufferAttribute | undefined;
      if (!posAttr) return;
      const step = Math.max(1, Math.floor(posAttr.count / 600));
      for (let i = 0; i < posAttr.count; i += step) {
        _tmpVecA.fromBufferAttribute(posAttr, i).applyMatrix4(obj.matrixWorld);
        if (_tmpVecA.y < midY) continue;
        if (_tmpVecA.x >= _tmpCenter.x) {
          posHalfHighY += _tmpVecA.y - midY;
          posCount++;
        } else {
          negHalfHighY += _tmpVecA.y - midY;
          negCount++;
        }
      }
    });

    const posScore = posCount > 0 ? posHalfHighY / posCount : 0;
    const negScore = negCount > 0 ? negHalfHighY / negCount : 0;
    return posScore >= negScore ? -Math.PI / 2 : Math.PI / 2;
  }

  return 0;
}

/**
 * Loads `/cat.glb` once and caches normalized scale, exact floor pivot, and forward yaw offset.
 */
function loadCatTemplateOnce(): Promise<LoadedCatTemplate | null> {
  if (catTemplatePromise) return catTemplatePromise;

  const loader = new GLTFLoader();
  catTemplatePromise = new Promise<LoadedCatTemplate | null>((resolve) => {
    loader.load(
      CAT_GLB_URL,
      (gltf: GLTF) => {
        const scene = gltf.scene;
        let hasSkeleton = false;
        scene.traverse((child) => {
          if (child instanceof THREE.SkinnedMesh) {
            hasSkeleton = true;
          }
          if (isSecondaryLodMesh(child)) {
            child.visible = false;
          }
        });
        scene.updateMatrixWorld(true);

        _tmpBox.setFromObject(scene);
        if (_tmpBox.isEmpty()) {
          resolve({
            scene,
            animations: gltf.animations ?? [],
            hasSkeleton,
            yawOffset: 0,
            scaleFactor: 1,
            pivotOffset: new THREE.Vector3(),
          });
          return;
        }

        const yawOffset = detectForwardYawOffset(scene, _tmpBox);

        const probe = new THREE.Group();
        const probeYaw = new THREE.Group();
        probeYaw.rotation.y = yawOffset;
        const probeClone = hasSkeleton ? SkeletonUtils.clone(scene) : scene.clone(true);
        probeClone.traverse((child) => {
          if (isSecondaryLodMesh(child)) child.visible = false;
        });
        probeYaw.add(probeClone);
        probe.add(probeYaw);
        probe.updateMatrixWorld(true);

        _tmpBox.setFromObject(probe);
        _tmpBox.getSize(_tmpSize);

        const safeH = Math.max(_tmpSize.y, 1e-4);
        const safeHoriz = Math.max(_tmpSize.x, _tmpSize.z, 1e-4);
        const scaleFactor = Math.min(TARGET_CAT_HEIGHT / safeH, MAX_CAT_FOOTPRINT / safeHoriz);

        probe.scale.setScalar(scaleFactor);
        probe.updateMatrixWorld(true);
        _tmpBox.setFromObject(probe);
        _tmpBox.getCenter(_tmpCenter);

        const pivotOffset = new THREE.Vector3(-_tmpCenter.x, -_tmpBox.min.y, -_tmpCenter.z);

        resolve({
          scene,
          animations: gltf.animations ?? [],
          hasSkeleton,
          yawOffset,
          scaleFactor,
          pivotOffset,
        });
      },
      undefined,
      (err) => {
        console.warn(`[catModel] Impossibile caricare ${CAT_GLB_URL}:`, err);
        resolve(null);
      },
    );
  });

  return catTemplatePromise;
}

/**
 * Remaps the GLB's per-vertex linear RGB palette (`COLOR_0`) cleanly per cat while preserving
 * the mesh's native eyes, dark pupils, nose, and inner-ear details untouched in geometry:
 * - Sol: warm terracotta orange coat + cream chest & paw socks + bright amber eyes + pink nose/ears
 * - Nyx: velvety charcoal-black coat + subtle dark velvet accents + vivid golden-amber eyes
 */
function recolorVertexColorsForCat(geometry: THREE.BufferGeometry, id: CatId): THREE.BufferGeometry {
  const srcColor = geometry.getAttribute('color') as THREE.BufferAttribute | undefined;
  if (!srcColor) return geometry;

  const clonedGeo = geometry.clone();
  const count = srcColor.count;
  const itemSize = srcColor.itemSize;
  const out = new Float32Array(count * itemSize);
  const isNyx = id === 'nyx';

  for (let i = 0; i < count; i++) {
    const r = srcColor.getX(i);
    const g = srcColor.getY(i);
    const b = srcColor.getZ(i);
    const a = itemSize > 3 ? srcColor.getW(i) : 1;

    // Classify the GLB's discrete linear RGB palette cleanly
    const isBlackPupil = r < 0.04 && g < 0.04 && b < 0.04;
    const isDarkMouth = !isBlackPupil && r < 0.22 && g < 0.08 && b < 0.08;
    const isEyeIris = r > 0.45 && r < 0.62 && g > 0.18 && g < 0.3 && b < 0.08;
    const isPinkAccent = r > 0.65 && g > 0.24 && g < 0.44 && b > 0.18 && b < 0.38;
    const isCreamFur = r > 0.72 && g > 0.62 && b > 0.42;
    const isDarkStripe = r > 0.35 && r < 0.56 && g > 0.08 && g < 0.17 && b < 0.06;

    let nr = r;
    let ng = g;
    let nb = b;

    if (isBlackPupil) {
      // Crisp deep pupil & eye contour on both cats
      nr = 0.008;
      ng = 0.007;
      nb = 0.01;
    } else if (isEyeIris) {
      // Clear luminous warm golden-amber eyes on both Nyx and Sol
      if (isNyx) {
        nr = 0.88;
        ng = 0.46;
        nb = 0.05;
      } else {
        nr = 0.72;
        ng = 0.48;
        nb = 0.07;
      }
    } else if (isDarkMouth) {
      nr = isNyx ? 0.016 : 0.1;
      ng = isNyx ? 0.012 : 0.03;
      nb = isNyx ? 0.016 : 0.03;
    } else if (!isNyx) {
      // Sol: cozy warm matte terracotta orange, preserving cream socks/chest & soft pink nose/ears
      if (isCreamFur) {
        nr = 0.84;
        ng = 0.72;
        nb = 0.52;
      } else if (isPinkAccent) {
        nr = 0.74;
        ng = 0.29;
        nb = 0.24;
      } else if (isDarkStripe) {
        nr = 0.42;
        ng = 0.1;
        nb = 0.025;
      } else {
        // Main coat -> warm terracotta orange
        nr = 0.72;
        ng = 0.21;
        nb = 0.04;
      }
    } else {
      // Nyx: deep velvety charcoal-black coat with subtle plush shading & dusky plum-charcoal nose/ears
      if (isPinkAccent) {
        nr = 0.072;
        ng = 0.045;
        nb = 0.056;
      } else if (isCreamFur) {
        // Subtle charcoal-slate sheen on chest/muzzle/paws so Nyx stays unmistakably velvety black
        nr = 0.024;
        ng = 0.026;
        nb = 0.038;
      } else if (isDarkStripe) {
        nr = 0.009;
        ng = 0.01;
        nb = 0.016;
      } else {
        // Main velvety charcoal-black coat
        nr = 0.015;
        ng = 0.016;
        nb = 0.025;
      }
    }

    const base = i * itemSize;
    out[base] = nr;
    out[base + 1] = ng;
    out[base + 2] = nb;
    if (itemSize > 3) out[base + 3] = a;
  }

  clonedGeo.setAttribute('color', new THREE.BufferAttribute(out, itemSize));
  return clonedGeo;
}

/**
 * Soft matte velvet material (high roughness, zero glossy plastic) with subtle contour rim light
 * so both Sol (warm terracotta) and Nyx (velvety black) read crisply under 1920 & 2022 lighting.
 */
function createVelvetCoatMaterial(
  id: CatId,
  hasVertexColors: boolean,
  rimInit: THREE.Color,
  rimStrengthInit: number,
  cacheTag: string,
  sourceMat?: THREE.Material,
): {
  material: THREE.MeshPhysicalMaterial;
  uniforms: { uRimColor: { value: THREE.Color }; uRimStrength: { value: number } };
} {
  const isNyx = id === 'nyx';
  const srcStd =
    sourceMat instanceof THREE.MeshStandardMaterial || sourceMat instanceof THREE.MeshPhysicalMaterial
      ? sourceMat
      : null;

  const mat = new THREE.MeshPhysicalMaterial({
    color: hasVertexColors
      ? new THREE.Color('#ffffff')
      : new THREE.Color(isNyx ? '#1c1e28' : '#d96e35'),
    vertexColors: hasVertexColors,
    roughness: 0.88,
    metalness: 0.0,
    sheen: 0.65,
    sheenRoughness: 0.72,
    sheenColor: new THREE.Color(isNyx ? '#556288' : '#f7cda4'),
    clearcoat: 0.0,
    normalMap: srcStd?.normalMap ?? null,
    bumpMap: srcStd?.bumpMap ?? null,
    aoMap: srcStd?.aoMap ?? null,
    side: srcStd?.side ?? THREE.FrontSide,
  });

  const uniforms = {
    uRimColor: { value: rimInit.clone() },
    uRimStrength: { value: rimStrengthInit },
  };

  mat.onBeforeCompile = (shader) => {
    shader.uniforms.uRimColor = uniforms.uRimColor;
    shader.uniforms.uRimStrength = uniforms.uRimStrength;

    shader.fragmentShader = shader.fragmentShader
      .replace(
        '#include <common>',
        `#include <common>
        uniform vec3 uRimColor;
        uniform float uRimStrength;`,
      )
      .replace(
        '#include <emissivemap_fragment>',
        `#include <emissivemap_fragment>
        vec3 vDir = normalize( vViewPosition );
        float ndv = clamp( abs( dot( normal, vDir ) ), 0.0, 1.0 );
        float velvetRim = pow( 1.0 - ndv, 2.35 );
        float topLift = smoothstep( -0.35, 0.75, normal.y );
        totalEmissiveRadiance += uRimColor * velvetRim * ( 0.60 + 0.40 * topLift ) * uRimStrength;`,
      );
  };

  mat.customProgramCacheKey = () => `glb_quadruped_velvet_v1_${cacheTag}`;
  return { material: mat, uniforms };
}

/**
 * Translucent luminous Fresnel spectral echo material applied to the cloned `/cat.glb` silhouette:
 * - Nyx (1920 echo): luminous azure/sky-indigo glow
 * - Sol (2022 echo): luminous warm golden-amber glow
 */
function createSpectralEchoMaterial(id: CatId): {
  material: THREE.MeshStandardMaterial;
  uniforms: { uTime: { value: number } };
} {
  const isNyx = id === 'nyx';
  const coreCol = new THREE.Color(isNyx ? '#3f7cf2' : '#e0932d');
  const rimCol = new THREE.Color(isNyx ? '#a6d8ff' : '#ffe89c');
  const uniforms = { uTime: { value: 0 } };

  const mat = new THREE.MeshStandardMaterial({
    color: coreCol,
    emissive: coreCol,
    emissiveIntensity: 0.48,
    roughness: 0.42,
    metalness: 0.0,
    vertexColors: false,
    transparent: true,
    opacity: 0.56,
    depthWrite: false,
    side: THREE.FrontSide,
  });

  mat.onBeforeCompile = (shader) => {
    shader.uniforms.uTime = uniforms.uTime;
    shader.uniforms.uEchoCore = { value: coreCol };
    shader.uniforms.uEchoRim = { value: rimCol };

    shader.vertexShader = shader.vertexShader
      .replace(
        '#include <common>',
        `#include <common>
        varying vec3 vEchoLocalPos;`,
      )
      .replace(
        '#include <project_vertex>',
        `vEchoLocalPos = transformed;
        #include <project_vertex>`,
      );

    shader.fragmentShader = shader.fragmentShader
      .replace(
        '#include <common>',
        `#include <common>
        uniform float uTime;
        uniform vec3 uEchoCore;
        uniform vec3 uEchoRim;
        varying vec3 vEchoLocalPos;`,
      )
      .replace(
        '#include <dithering_fragment>',
        `#include <dithering_fragment>
        vec3 eView = normalize( vViewPosition );
        float eFresnel = pow( 1.0 - clamp( abs( dot( normal, eView ) ), 0.0, 1.0 ), 1.75 );
        float eWave = 0.90 + 0.10 * sin( uTime * 3.0 + vEchoLocalPos.y * 14.0 );
        vec3 ghostCol = mix( uEchoCore * 0.95, uEchoRim * 1.48, eFresnel ) * eWave;
        float ghostAlpha = clamp( 0.24 + eFresnel * 0.62, 0.22, 0.86 ) * eWave;
        gl_FragColor = vec4( ghostCol, ghostAlpha );`,
      );
  };

  mat.customProgramCacheKey = () => `glb_quadruped_echo_v1_${id}`;
  return { material: mat, uniforms };
}

/** Matches embedded GLB AnimationClips (`Idle`, `Walk`, `Run`, etc.) to locomotion states */
function buildAnimationRig(
  model: THREE.Object3D,
  clips: THREE.AnimationClip[],
): CatAnimRig | null {
  if (!clips.length) return null;

  const mixer = new THREE.AnimationMixer(model);
  const findExactOrRegex = (exact: string, pattern: RegExp) =>
    clips.find((c) => c.name.toLowerCase() === exact) ??
    clips.find((c) => pattern.test(c.name)) ??
    null;

  const idleClip = findExactOrRegex('idle', /(idle|stand|breath|rest|wait)/i);
  const sitClip = findExactOrRegex('sit', /(sit|sleep|lie|lay|crouch|loaf)/i);
  const walkClip = findExactOrRegex('walk', /(walk|trot|stalk|sneak|prowl|move)/i);
  const runClip = findExactOrRegex('run', /(run|gallop|sprint|bound|dash|fast)/i);
  const jumpClip = findExactOrRegex('jump', /(jump|leap|air|hop|fall|pounce)/i);

  const actions: Partial<Record<AnimSlot, THREE.AnimationAction>> = {};
  const register = (slot: AnimSlot, clip: THREE.AnimationClip | null, loopOnce = false) => {
    if (!clip) return;
    const action = mixer.clipAction(clip);
    if (loopOnce) {
      action.setLoop(THREE.LoopOnce, 1);
      action.clampWhenFinished = true;
    } else {
      action.setLoop(THREE.LoopRepeat, Infinity);
    }
    actions[slot] = action;
  };

  const singleClipMode = clips.length === 1;
  if (singleClipMode) {
    const only = clips[0];
    register('walk', only);
    register('run', only);
    register('idle', only);
  } else {
    register('idle', idleClip ?? clips[0]);
    register('sit', sitClip ?? idleClip ?? clips[0]);
    register('walk', walkClip ?? runClip ?? clips[0]);
    register('run', runClip ?? walkClip ?? clips[0]);
    register('jump', jumpClip ?? runClip ?? walkClip ?? idleClip ?? clips[0], Boolean(jumpClip));
  }

  const initialSlot: AnimSlot = actions.idle ? 'idle' : 'walk';
  const initialAction = actions[initialSlot] ?? null;
  if (initialAction) {
    initialAction.play();
  }

  return {
    mixer,
    actions,
    activeAction: initialAction,
    activeSlot: initialSlot,
    singleClipMode,
  };
}

function transitionToSlot(animRig: CatAnimRig, nextSlot: AnimSlot, fadeDuration = 0.18) {
  const nextAction = animRig.actions[nextSlot];
  if (!nextAction) return;
  if (animRig.activeSlot === nextSlot && animRig.activeAction === nextAction) return;

  const prevAction = animRig.activeAction;
  nextAction.reset();
  nextAction.enabled = true;
  nextAction.setEffectiveWeight(1);
  nextAction.play();

  if (prevAction && prevAction !== nextAction) {
    prevAction.crossFadeTo(nextAction, fadeDuration, false);
  } else if (!prevAction) {
    nextAction.fadeIn(fadeDuration);
  }

  animRig.activeAction = nextAction;
  animRig.activeSlot = nextSlot;
}

/** Applies current solid/echo visual state across all visible meshes of the rig */
function applyEchoVisualState(rig: CatRig) {
  const isEcho = rig.isEcho;
  for (const mesh of rig.runtime.meshes) {
    const origMat = rig.originalMaterials.get(mesh);
    if (origMat) {
      mesh.material = isEcho ? rig.echoMaterial : origMat;
    }
    mesh.castShadow = !isEcho;
    mesh.renderOrder = isEcho ? 6 : 0;
  }
  rig.shadowMat.opacity = isEcho ? 0.14 : 0.48;
  rig.runtime.mouthKeyHolder.visible = !isEcho && rig.runtime.carriedKey !== 'none';
}

/** Styles cloned quadruped GLB meshes cleanly without altering geometry or facial mesh structure */
function styleClonedCatInstance(
  id: CatId,
  clone: THREE.Object3D,
  rig: CatRig,
) {
  const isNyx = id === 'nyx';
  const rimInit = isNyx ? RIM_NYX_1920 : RIM_SOL_1920;
  const rimStrength = isNyx ? 0.42 : 0.22;

  let matIndex = 0;

  clone.traverse((child) => {
    if (isSecondaryLodMesh(child)) {
      child.visible = false;
      return;
    }
    if (!(child instanceof THREE.Mesh)) return;
    if (child instanceof THREE.SkinnedMesh) {
      child.frustumCulled = false;
    }

    const mesh = child as THREE.Mesh;
    mesh.castShadow = true;
    mesh.receiveShadow = true;

    // Leave dedicated eye/nose meshes untouched if a multi-mesh GLB separates them
    const nameCombined = `${mesh.name} ${Array.isArray(mesh.material) ? '' : mesh.material?.name ?? ''}`;
    if (/(eye|iris|pupil|cornea|nose)/i.test(nameCombined)) {
      rig.originalMaterials.set(mesh, mesh.material);
      rig.runtime.meshes.push(mesh);
      return;
    }

    const hasVertexColors = Boolean(mesh.geometry.getAttribute('color'));
    if (hasVertexColors) {
      mesh.geometry = recolorVertexColorsForCat(mesh.geometry, id);
    }

    const srcMat = Array.isArray(mesh.material) ? mesh.material[0] : mesh.material;
    const spec = createVelvetCoatMaterial(
      id,
      hasVertexColors,
      rimInit,
      rimStrength,
      `${id}_m${matIndex++}`,
      srcMat,
    );
    rig.runtime.velvetUniforms.push(spec.uniforms);

    mesh.material = spec.material;
    rig.originalMaterials.set(mesh, spec.material);
    rig.runtime.meshes.push(mesh);
  });
}

export function createCatRig(
  id: CatId,
  contactShadowTex: THREE.CanvasTexture,
): CatRig {
  const isNyx = id === 'nyx';
  const root = new THREE.Group();
  root.name = `cat_${id}`;

  // Grounding contact shadow directly beneath the normalized quadruped floor pivot
  const shadowMat = new THREE.MeshBasicMaterial({
    map: contactShadowTex,
    transparent: true,
    opacity: 0.48,
    depthWrite: false,
  });
  const shadowMesh = new THREE.Mesh(new THREE.PlaneGeometry(0.92, 1.05), shadowMat);
  shadowMesh.rotation.x = -Math.PI / 2;
  shadowMesh.position.y = 0.008;
  root.add(shadowMesh);

  // Silent invisible placeholders kept strictly for CatRig API compatibility
  const hiddenMat = new THREE.MeshStandardMaterial({ visible: false });
  const hiddenGem = new THREE.Mesh(new THREE.BufferGeometry(), hiddenMat);
  hiddenGem.visible = false;
  const hiddenAura = new THREE.Mesh(
    new THREE.BufferGeometry(),
    new THREE.MeshBasicMaterial({ visible: false, opacity: 0, transparent: true }),
  );
  hiddenAura.visible = false;
  const hiddenLight = new THREE.PointLight(0xffffff, 0, 0.1, 2);
  hiddenLight.visible = false;

  const { material: echoMaterial, uniforms: echoUniforms } = createSpectralEchoMaterial(id);

  const motionGroup = new THREE.Group();
  const modelHolder = new THREE.Group();
  motionGroup.add(modelHolder);

  // Subtle carried-key mount positioned cleanly at the quadruped cat's jaws (never alters /cat.glb!)
  const mouthKeyHolder = new THREE.Group();
  mouthKeyHolder.position.set(0, 0.34, 0.39);
  mouthKeyHolder.visible = false;

  const mouthBrassKey = buildVictorianKeyMesh('brass', 1.18);
  mouthBrassKey.rotation.set(0.16, 0.12, 0.08);
  mouthBrassKey.visible = false;
  mouthKeyHolder.add(mouthBrassKey);

  const mouthIronKey = buildVictorianKeyMesh('iron', 1.24);
  mouthIronKey.rotation.set(0.18, -0.1, -0.07);
  mouthIronKey.visible = false;
  mouthKeyHolder.add(mouthIronKey);

  motionGroup.add(mouthKeyHolder);
  root.add(motionGroup);

  const originalMaterials = new Map<THREE.Mesh, THREE.Material | THREE.Material[]>();

  const runtime: CatVisualRuntime = {
    motionGroup,
    modelHolder,
    meshes: [],
    velvetUniforms: [],
    echoUniforms,
    animRig: null,
    modelLoaded: false,
    posture: 'standing_idle',
    motionTime: isNyx ? 0.3 : 1.4,
    stridePhase: isNyx ? 0 : 0.5,
    lastStepHalf: 0,
    idleTimer: 0,
    sitBlend: 0,
    sitTime: 0,
    sitActive: false,
    smoothSpeed: 0,
    smoothTurn: 0,
    smoothYawGaze: 0,
    smoothCuriousYaw: 0,
    smoothCuriousPitch: 0,
    headBone: null,
    earBones: [],
    wasGrounded: true,
    meowTimer: 0,
    pawSwipeTimer: 0,
    squashY: 1,
    squashVel: 0,
    carriedKey: 'none',
    mouthKeyHolder,
    mouthBrassKey,
    mouthIronKey,
  };

  let resolveReady!: () => void;
  const ready = new Promise<void>((res) => {
    resolveReady = res;
  });

  const rig: CatRig = {
    id,
    root,
    shadowMesh,
    shadowMat,
    collarGem: hiddenGem,
    abilityAura: hiddenAura,
    abilityLight: hiddenLight,
    echoMaterial,
    originalMaterials,
    isEcho: false,
    runtime,
    ready,
  };

  loadCatTemplateOnce().then((template) => {
    if (!template) {
      resolveReady();
      return;
    }

    const cloned = template.hasSkeleton
      ? SkeletonUtils.clone(template.scene)
      : template.scene.clone(true);

    // Isolate yaw/scale/pivot in wrapper groups so AnimationMixer never fights normalization
    const yawGroup = new THREE.Group();
    yawGroup.rotation.y = template.yawOffset;
    yawGroup.add(cloned);

    const normGroup = new THREE.Group();
    normGroup.scale.setScalar(template.scaleFactor);
    normGroup.position.copy(template.pivotOffset);
    normGroup.add(yawGroup);

    modelHolder.add(normGroup);

    styleClonedCatInstance(id, cloned, rig);

    // Discover optional head & ear bones cleanly for subtle curious orientation (never alters mesh!)
    cloned.traverse((obj) => {
      const name = obj.name || '';
      if (!runtime.headBone && /(^|[^a-z])(head|neck)([^a-z]|$)/i.test(name)) {
        runtime.headBone = obj;
      }
      if (/ear/i.test(name)) {
        runtime.earBones.push(obj);
      }
    });

    if (template.animations.length > 0) {
      runtime.animRig = buildAnimationRig(cloned, template.animations);
    }

    runtime.modelLoaded = true;
    applyEchoVisualState(rig);
    resolveReady();
  });

  return rig;
}

export function setCatEchoMode(rig: CatRig, isEcho: boolean) {
  if (rig.isEcho === isEcho && rig.runtime.modelLoaded) return;
  rig.isEcho = isEcho;
  applyEchoVisualState(rig);
}

export function triggerCatMeowAnimation(rig: CatRig) {
  rig.runtime.meowTimer = 0.54;
}

export function triggerCatPawSwipeAnimation(rig: CatRig) {
  rig.runtime.pawSwipeTimer = 0.34;
}

/** Triggers a crisp spring-damped elastic squash (negative = landing squash, positive = launch stretch) */
export function triggerCatSquashImpulse(rig: CatRig, targetScaleY: number, velocity = 0) {
  rig.runtime.squashY = targetScaleY;
  rig.runtime.squashVel = velocity;
}

export function setCatCarriedKey(rig: CatRig, key: CarriedKeyKind) {
  const rt = rig.runtime;
  if (rt.carriedKey === key) {
    rt.mouthKeyHolder.visible = !rig.isEcho && key !== 'none';
    return;
  }
  rt.carriedKey = key;
  rt.mouthBrassKey.visible = key === 'brass';
  rt.mouthIronKey.visible = key === 'iron';
  rt.mouthKeyHolder.visible = !rig.isEcho && key !== 'none';
}

export function getCatPostureState(rig: CatRig): CatPostureState {
  return rig.runtime.posture;
}

export function animateCatRig(rig: CatRig, input: CatAnimateInput) {
  const {
    time,
    dt,
    speed,
    grounded,
    inVent,
    abilityActive,
    sprinting = false,
    turnRate = 0,
    verticalVel = 0,
    partnerRelYaw = null,
    curiousTargetYaw = null,
    curiousTargetPitch = 0,
    scratchingActive = false,
    forceSit,
    timelineBlend = 0,
    jumpAnticipating = false,
    heightAboveSupport = 0,
    onPawStep,
  } = input;

  const safeDt = Math.min(Math.max(dt, 0.001), 0.05);
  const rt = rig.runtime;

  // 1. Update timeline-reactive soft velvet contour rim light & Fresnel spectral shimmer clock
  const warmRimCol = rig.id === 'nyx' ? RIM_NYX_1920 : RIM_SOL_1920;
  const coolRimCol = rig.id === 'nyx' ? RIM_NYX_2022 : RIM_SOL_2022;
  const baseRimStr = rig.id === 'nyx' ? 0.42 : 0.22;
  const coolRimStr = rig.id === 'nyx' ? 0.55 : 0.32;
  for (const u of rt.velvetUniforms) {
    u.uRimColor.value.copy(warmRimCol).lerp(coolRimCol, timelineBlend);
    u.uRimStrength.value = THREE.MathUtils.lerp(baseRimStr, coolRimStr, timelineBlend);
  }
  rt.echoUniforms.uTime.value = time;

  // 2. Keep grounding contact shadow locked to floor/furniture support height during jumps
  const airH = Math.max(0, heightAboveSupport);
  rig.shadowMesh.position.y = 0.008 - airH;
  const shadowShrink = THREE.MathUtils.clamp(1 - airH * 0.35, 0.44, 1);
  rig.shadowMesh.scale.setScalar(shadowShrink);
  const baseShadowAlpha = rig.isEcho ? 0.14 : 0.48;
  rig.shadowMat.opacity = baseShadowAlpha * THREE.MathUtils.clamp(1 - airH * 0.45, 0.24, 1);

  // 3. Smooth locomotion & posture state machine
  rt.smoothSpeed = THREE.MathUtils.damp(rt.smoothSpeed, speed, 12, safeDt);
  rt.smoothTurn = THREE.MathUtils.damp(
    rt.smoothTurn,
    THREE.MathUtils.clamp(turnRate, -4.5, 4.5),
    10,
    safeDt,
  );

  const isMoving = rt.smoothSpeed > 0.1;
  const isGallop = isMoving && !inVent && (sprinting || rt.smoothSpeed > 2.75);

  if (!isMoving && grounded && !inVent && !abilityActive && !jumpAnticipating && rt.pawSwipeTimer <= 0) {
    rt.idleTimer += safeDt;
  } else {
    rt.idleTimer = 0;
  }

  const wantsSit =
    forceSit !== undefined
      ? forceSit && !isMoving && grounded && !inVent
      : rt.idleTimer >= IDLE_BEFORE_SIT_SEC && !isMoving && grounded && !inVent && !abilityActive;

  if (wantsSit && !rt.sitActive) {
    rt.sitActive = true;
    rt.sitTime = 0;
  } else if (!wantsSit && rt.sitActive) {
    rt.sitActive = false;
  }
  if (rt.sitActive) {
    rt.sitTime += safeDt;
  }
  rt.sitBlend = THREE.MathUtils.damp(rt.sitBlend, rt.sitActive ? 1 : 0, 6.5, safeDt);

  if (!grounded) {
    rt.posture = 'airborne';
  } else if (inVent) {
    rt.posture = 'crouch';
  } else if (isGallop) {
    rt.posture = 'gallop';
  } else if (isMoving) {
    rt.posture = 'trot';
  } else if (rt.sitActive) {
    rt.posture = rt.sitTime < 1.1 ? 'sitting_down' : 'sitting_idle';
  } else {
    rt.posture = 'standing_idle';
  }

  // 4. Floor-locked stride phase & gentle paw-step audio callback
  const cycleDist = isGallop ? GALLOP_CYCLE_DIST : TROT_CYCLE_DIST;
  if (isMoving && grounded) {
    rt.stridePhase += (rt.smoothSpeed / cycleDist) * safeDt;
    if (rt.stridePhase > 1000) {
      rt.stridePhase -= 1000;
      rt.lastStepHalf = Math.floor(rt.stridePhase * 2);
    }
    const curHalf = Math.floor(rt.stridePhase * 2);
    if (curHalf !== rt.lastStepHalf) {
      rt.lastStepHalf = curHalf;
      if (rt.smoothSpeed > 0.35 && onPawStep) {
        onPawStep();
      }
    }
  }
  rt.wasGrounded = grounded;
  rt.motionTime += safeDt;

  // 5. Micro-animation timers (Q meow hop & E paw swipe forward dart)
  let meowPop = 0;
  if (rt.meowTimer > 0) {
    rt.meowTimer = Math.max(0, rt.meowTimer - safeDt);
    const mp = 1 - rt.meowTimer / 0.54;
    meowPop = mp < 0.72 ? Math.sin((mp / 0.72) * Math.PI) : 0;
  }

  let swipeLunge = 0;
  if (rt.pawSwipeTimer > 0) {
    rt.pawSwipeTimer = Math.max(0, rt.pawSwipeTimer - safeDt);
    const sp = 1 - rt.pawSwipeTimer / 0.34;
    swipeLunge = Math.sin(sp * Math.PI);
  }

  // 6. Elastic spring-damped squash & stretch (pre-jump coil, launch stretch, landing rebound)
  const restSquashY = jumpAnticipating ? 0.82 : inVent ? 0.86 : 1.0;
  const stiffness = jumpAnticipating ? 420 : 235;
  const damping = jumpAnticipating ? 26 : 17;
  const springForce = -stiffness * (rt.squashY - restSquashY) - damping * rt.squashVel;
  rt.squashVel += springForce * safeDt;
  rt.squashY = THREE.MathUtils.clamp(rt.squashY + rt.squashVel * safeDt, 0.76, 1.2);
  const squashXZ = 1 / Math.sqrt(rt.squashY);

  // 7A. Embedded GLB AnimationMixer path (smooth crossfade + stride-synced timeScale)
  const hasEmbeddedAnims = rt.animRig !== null;
  if (rt.animRig) {
    const ar = rt.animRig;
    let desiredSlot: AnimSlot = 'idle';
    if (!grounded) {
      desiredSlot = 'jump';
    } else if (isGallop) {
      desiredSlot = 'run';
    } else if (isMoving) {
      desiredSlot = 'walk';
    } else if (rt.sitActive) {
      desiredSlot = 'sit';
    }

    if (ar.singleClipMode) {
      const act = ar.actions.walk;
      if (act) {
        act.timeScale = !grounded
          ? 0.75
          : isMoving
            ? THREE.MathUtils.clamp(rt.smoothSpeed * 0.75, 0.55, 2.2)
            : 0.2;
      }
    } else {
      const fadeDur = desiredSlot === 'jump' ? 0.12 : desiredSlot === 'sit' ? 0.3 : 0.16;
      transitionToSlot(ar, desiredSlot, fadeDur);

      const activeAct = ar.activeAction;
      if (activeAct) {
        if (desiredSlot === 'walk') {
          activeAct.timeScale = THREE.MathUtils.clamp(rt.smoothSpeed * 0.78, 0.75, 1.9);
        } else if (desiredSlot === 'run') {
          activeAct.timeScale = THREE.MathUtils.clamp(rt.smoothSpeed * 0.54, 1.0, 1.95);
        } else if (desiredSlot === 'jump') {
          activeAct.timeScale = 0.72;
        } else {
          activeAct.timeScale = 1.0;
        }
      }
    }

    ar.mixer.update(safeDt);
  }

  // Smooth curious head & ear orientation toward nearby interactable object or cross-century meow echo!
  const earPerk = THREE.MathUtils.clamp(input.earPerkBoost ?? 0, 0, 1);
  const hasCurious = curiousTargetYaw !== null && Math.abs(curiousTargetYaw) < (earPerk > 0.05 ? 3.15 : 2.15);
  const yawLimit = earPerk > 0.05 ? 0.56 : 0.34;
  const desiredCuriousYaw = hasCurious
    ? THREE.MathUtils.clamp((curiousTargetYaw ?? 0) * (earPerk > 0.05 ? 0.65 : 0.42), -yawLimit, yawLimit)
    : 0;
  const desiredCuriousPitch = hasCurious
    ? THREE.MathUtils.clamp(curiousTargetPitch * 0.32, -0.22, 0.22)
    : 0;
  const gazeLambda = earPerk > 0.05 ? 11.5 : 6.5;
  rt.smoothCuriousYaw = THREE.MathUtils.damp(rt.smoothCuriousYaw, desiredCuriousYaw, gazeLambda, safeDt);
  rt.smoothCuriousPitch = THREE.MathUtils.damp(
    rt.smoothCuriousPitch,
    desiredCuriousPitch,
    gazeLambda,
    safeDt,
  );

  if (rt.headBone && (Math.abs(rt.smoothCuriousYaw) > 0.004 || Math.abs(rt.smoothCuriousPitch) > 0.004)) {
    rt.headBone.rotation.y += rt.smoothCuriousYaw;
    rt.headBone.rotation.x += -rt.smoothCuriousPitch;
  }
  if (rt.earBones.length > 0 && (hasCurious || earPerk > 0.05)) {
    const perk = (0.14 + earPerk * 0.24) + Math.sin(time * (5.2 + earPerk * 4.5)) * 0.04;
    for (const ear of rt.earBones) {
      ear.rotation.x += perk;
    }
  }

  // 7B. Container motion layer (clean fallback when rigid, subtle tactile polish when animated)
  const strideAngle = rt.stridePhase * Math.PI * 2;
  const moveWeight = grounded ? THREE.MathUtils.clamp(rt.smoothSpeed / 0.5, 0, 1) : 0;

  let offsetY = 0;
  let offsetZ = 0;
  let pitchX = 0;
  let yawY = 0;
  let rollZ = 0;

  if (!hasEmbeddedAnims) {
    const breathAmp = Math.sin(rt.motionTime * 2.5) * 0.008;
    const breathScaleY = 1 + breathAmp;
    rt.motionGroup.scale.set(
      squashXZ / Math.sqrt(breathScaleY),
      rt.squashY * breathScaleY,
      squashXZ / Math.sqrt(breathScaleY),
    );

    if (!grounded) {
      const vNorm = THREE.MathUtils.clamp(verticalVel / 7.5, -1, 1);
      pitchX = -vNorm * 0.24;
    } else if (moveWeight > 0.01) {
      const stepBounce = Math.abs(Math.sin(strideAngle)) * (isGallop ? 0.045 : 0.028) * moveWeight;
      const waddleRoll = Math.sin(strideAngle) * (isGallop ? 0.055 : 0.045) * moveWeight;
      const gallopPitch = isGallop ? Math.sin(strideAngle) * 0.09 * moveWeight : 0;
      offsetY += stepBounce;
      rollZ += waddleRoll;
      pitchX += gallopPitch;
    } else if (rt.sitBlend > 0.002) {
      pitchX -= rt.sitBlend * 0.07;
    }

    const targetGaze =
      !isMoving && grounded && partnerRelYaw != null && Math.abs(partnerRelYaw) < 1.75
        ? THREE.MathUtils.clamp(partnerRelYaw * 0.16, -0.2, 0.2)
        : 0;
    rt.smoothYawGaze = THREE.MathUtils.damp(rt.smoothYawGaze, targetGaze, 4.5, safeDt);
    yawY += rt.smoothYawGaze;
  } else {
    rt.motionGroup.scale.set(squashXZ, rt.squashY, squashXZ);
    if (!grounded) {
      const vNorm = THREE.MathUtils.clamp(verticalVel / 7.5, -1, 1);
      pitchX = -vNorm * 0.18;
    }
  }

  // Subtle curious posture tilt & look-over when near an interactive object (works cleanly with or without head bone)
  if (!rt.headBone && (Math.abs(rt.smoothCuriousYaw) > 0.004 || Math.abs(rt.smoothCuriousPitch) > 0.004)) {
    yawY += rt.smoothCuriousYaw * 0.55;
    pitchX += -rt.smoothCuriousPitch * 0.45;
    rollZ += rt.smoothCuriousYaw * 0.18;
  } else if (hasCurious) {
    rollZ += rt.smoothCuriousYaw * 0.12;
  }

  // Smooth cornering bank
  const targetBank = isMoving
    ? THREE.MathUtils.clamp(-rt.smoothTurn * 0.05 * Math.min(1, rt.smoothSpeed / 1.8), -0.14, 0.14)
    : 0;
  rollZ += targetBank;

  // Spontaneous rhythmic claw-scratching posture against the taut hemp rope
  if (scratchingActive) {
    const scratchWave = Math.sin(time * 24.0);
    offsetZ += 0.055 + Math.abs(scratchWave) * 0.032;
    offsetY += Math.max(0, scratchWave) * 0.022;
    pitchX += 0.12 + scratchWave * 0.065;
    yawY += scratchWave * 0.095;
    rollZ += scratchWave * 0.055;
  }

  // Spontaneous paw swipe: crisp forward dart + playful shoulder twist
  if (swipeLunge > 0.002) {
    offsetZ += swipeLunge * 0.085;
    offsetY += swipeLunge * 0.016;
    pitchX += swipeLunge * 0.08;
    yawY += swipeLunge * 0.14;
  }

  // [Q] Meow: light upward hop + slight nose-up lift
  if (meowPop > 0.002) {
    offsetY += meowPop * 0.042;
    pitchX -= meowPop * 0.12;
  }

  rt.motionGroup.position.set(0, offsetY, offsetZ);
  rt.motionGroup.rotation.set(pitchX, yawY, rollZ);

  // Keep carried brass/iron key naturally held between the cat's jaws during walk, jump, and idle
  if (rt.carriedKey !== 'none' && !rig.isEcho) {
    rt.mouthKeyHolder.visible = true;
    const headBob = isMoving && grounded ? Math.sin(strideAngle * 2) * 0.012 : Math.sin(time * 2.4) * 0.004;
    rt.mouthKeyHolder.position.set(
      rt.smoothCuriousYaw * 0.08,
      0.34 - rt.sitBlend * 0.025 + headBob + meowPop * 0.02,
      0.39 - rt.sitBlend * 0.03,
    );
    rt.mouthKeyHolder.rotation.set(
      -rt.smoothCuriousPitch * 0.55 - meowPop * 0.25,
      rt.smoothCuriousYaw * 0.65,
      Math.sin(strideAngle) * 0.06 * moveWeight,
    );
  } else {
    rt.mouthKeyHolder.visible = false;
  }
}
