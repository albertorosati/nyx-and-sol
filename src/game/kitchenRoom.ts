import * as THREE from 'three';
import { AgeableMaterialTarget, buildVictorianKeyMesh } from './puzzleProps';
import {
  CatId,
  PuzzleInteractId,
  RoomBlueprint,
  RoomRuntimeState,
  Vec2,
  WallBox,
} from './types';

export const KITCHEN_WIDTH = 12.6;
export const KITCHEN_DEPTH = 10.4;

// Key aligned landmarks (same coordinates across 1920 & 2022)
export const KITCHEN_TABLE_POS: Vec2 = { x: -2.25, z: 1.05 };
export const KITCHEN_TABLE_TOP_Y = 0.76;

export const KITCHEN_PANTRY_POS: Vec2 = { x: -5.65, z: -0.44 };
export const KITCHEN_KEY_POS: Vec2 = { x: -5.56, z: -0.44 };
export const KITCHEN_LATCH_POS: Vec2 = { x: -6.02, z: -0.44 };
export const KITCHEN_PANTRY_SILL_Y = 1.94;

export const KITCHEN_STOVE_POS: Vec2 = { x: -4.25, z: -4.48 };
export const KITCHEN_STOVE_TOP_Y = 0.94;

export const KITCHEN_JAR_SHELF_POS: Vec2 = { x: 2.04, z: -4.62 };
export const KITCHEN_JAR_SHELF_Y = 1.92;
export const KITCHEN_JAR1_POS: Vec2 = { x: 2.42, z: -4.44 };
export const KITCHEN_JAR2_POS: Vec2 = { x: 2.56, z: -4.78 };

export const KITCHEN_DUMBWAITER_X = 3.68;
export const KITCHEN_DUMBWAITER_Z = -4.54;
export const KITCHEN_DUMBWAITER_HIGH_Y = 2.02;
export const KITCHEN_DUMBWAITER_MID_Y = 1.42;

export const KITCHEN_EXIT_WINDOW_POS: Vec2 = { x: 5.18, z: -4.60 };
export const KITCHEN_EXIT_WINDOW_Y = 2.08;

export interface KitchenPlatformBox {
  x: number;
  z: number;
  w: number;
  d: number;
  topY: number;
}

export interface KitchenColliderBox {
  x: number;
  z: number;
  w: number;
  d: number;
  maxY: number;
}

/** Static walkable surfaces in La Cucina (verified for smooth, effortless feline jumps!) */
export function getKitchenStaticPlatforms(): KitchenPlatformBox[] {
  return [
    // Central wooden prep table & beside stool
    { x: KITCHEN_TABLE_POS.x, z: KITCHEN_TABLE_POS.z, w: 2.76, d: 1.38, topY: KITCHEN_TABLE_TOP_Y },
    { x: -0.52, z: 1.62, w: 0.80, d: 0.80, topY: 0.44 },
    // South-West wooden flour chest / sideboard (alternate route up West shelves)
    { x: -5.55, z: 2.55, w: 1.18, d: 1.18, topY: 0.74 },
    // West climbing route from central table -> copper-pot wall shelves -> window sill above pantry
    { x: -5.38, z: 1.18, w: 1.50, d: 1.26, topY: 1.24 },
    { x: -5.56, z: 0.44, w: 1.22, d: 0.98, topY: 1.62 },
    { x: -5.64, z: -0.44, w: 1.16, d: 1.36, topY: KITCHEN_PANTRY_SILL_Y },
    // Cast-iron stove top (North-West)
    { x: KITCHEN_STOVE_POS.x, z: KITCHEN_STOVE_POS.z, w: 1.78, d: 1.08, topY: KITCHEN_STOVE_TOP_Y },
    // North-East climbing route up to the preserves jars shelf
    { x: 0.62, z: -3.48, w: 0.90, d: 0.86, topY: 0.46 },
    { x: 1.78, z: -4.28, w: 2.12, d: 1.16, topY: 0.80 },
    { x: 0.88, z: -4.62, w: 1.20, d: 0.92, topY: 1.38 },
    {
      x: KITCHEN_JAR_SHELF_POS.x,
      z: KITCHEN_JAR_SHELF_POS.z,
      w: 1.40,
      d: 0.94,
      topY: KITCHEN_JAR_SHELF_Y,
    },
    // Right wooden step-bench/stool below dumbwaiter (Nyx launches from here -> lowered basket -> high window!)
    { x: 3.04, z: -3.62, w: 1.28, d: 0.92, topY: 0.74 },
    // High service exit window sill (reachable ONLY once dumbwaiter basket rests at mid-height 1.42m!)
    {
      x: KITCHEN_EXIT_WINDOW_POS.x,
      z: KITCHEN_EXIT_WINDOW_POS.z,
      w: 1.32,
      d: 1.02,
      topY: KITCHEN_EXIT_WINDOW_Y,
    },
  ];
}

/** Dynamic dumbwaiter basket step: solid & jumpable at mid-height once both preserves jars are inside */
export function getKitchenDynamicPlatforms(state: RoomRuntimeState): KitchenPlatformBox[] {
  if (state.kitchenJar1Dropped && state.kitchenJar2Dropped) {
    return [
      {
        x: KITCHEN_DUMBWAITER_X,
        z: -4.44,
        w: 1.26,
        d: 1.04,
        topY: KITCHEN_DUMBWAITER_MID_Y,
      },
    ];
  }
  return [];
}

/** Solid furniture, pantry grate, dumbwaiter shaft & collapsed beam colliders */
export function getKitchenSolidColliders(
  catId: CatId,
  state: RoomRuntimeState,
): KitchenColliderBox[] {
  const boxes: KitchenColliderBox[] = [
    // Central wooden prep table hull
    { x: KITCHEN_TABLE_POS.x, z: KITCHEN_TABLE_POS.z, w: 2.62, d: 1.26, maxY: 0.62 },
    // Cast-iron stove body
    { x: KITCHEN_STOVE_POS.x, z: KITCHEN_STOVE_POS.z, w: 1.70, d: 1.00, maxY: 0.80 },
    // South-West flour bin hull
    { x: -5.55, z: 2.55, w: 1.06, d: 1.06, maxY: 0.60 },
    // North-East counter hull
    { x: 1.78, z: -4.28, w: 1.98, d: 1.02, maxY: 0.66 },
    // Right bench lower hull
    { x: 3.04, z: -3.62, w: 1.12, d: 0.76, maxY: 0.58 },
    // Pantry side stone piers framing the low pantry opening cleanly
    { x: -5.78, z: -1.26, w: 1.04, d: 0.24, maxY: 1.24 },
    { x: -5.78, z: 0.38, w: 1.04, d: 0.24, maxY: 1.24 },
    // Wooden dumbwaiter shaft divider post separating the preserves shelf from the dumbwaiter/exit window
    { x: 2.98, z: -4.74, w: 0.26, d: 0.90, maxY: 3.60 },
    // Dumbwaiter lower cabinet below mid-height serving bay
    { x: KITCHEN_DUMBWAITER_X, z: -4.78, w: 1.18, d: 0.74, maxY: 1.26 },
  ];

  // Iron grate blocks entry into the low pantry in 1920 AND in 2022 until Sol opens the window above!
  if (!(catId === 'nyx' && state.kitchenLatchOpened)) {
    boxes.push({
      x: -5.20,
      z: -0.44,
      w: 0.22,
      d: 1.44,
      maxY: 1.18,
    });
  }

  // While the dumbwaiter basket is stuck high in the shaft, the upper shaft face is solid & unclimbable
  if (!(state.kitchenJar1Dropped && state.kitchenJar2Dropped)) {
    boxes.push({
      x: KITCHEN_DUMBWAITER_X,
      z: -4.78,
      w: 1.18,
      d: 0.78,
      maxY: 3.60,
    });
  }

  // In 2022, collapsed roof beams lean across the blocked North main door
  if (catId === 'nyx') {
    boxes.push({
      x: -1.15,
      z: -4.76,
      w: 1.85,
      d: 0.78,
      maxY: 2.2,
    });
  }

  return boxes;
}

export function createKitchenBlueprint(): RoomBlueprint {
  const width = KITCHEN_WIDTH;
  const depth = KITCHEN_DEPTH;
  const hw = width / 2;
  const hd = depth / 2;
  const t = 0.5;

  const walls: WallBox[] = [
    { id: 'wall_n', x: 0, z: -hd - t / 2, w: width + t * 2, d: t, h: 4.15, kind: 'wall' },
    { id: 'wall_w', x: -hw - t / 2, z: 0, w: t, d: depth + t, h: 4.15, kind: 'wall' },
    { id: 'wall_s', x: 0, z: hd + t / 2, w: width + t * 2, d: t, h: 0.34, kind: 'cutaway' },
    { id: 'wall_e', x: hw + t / 2, z: 0, w: t, d: depth + t, h: 0.34, kind: 'cutaway' },
  ];

  return {
    title: 'La Cucina',
    width,
    depth,
    spawnSol: { x: -1.85, z: 2.85 },
    spawnNyx: { x: 1.65, z: 2.85 },
    doorPos: { ...KITCHEN_EXIT_WINDOW_POS },
    walls,
    // Compatibility fields for shared RoomBlueprint interface
    bookshelfPos: { ...KITCHEN_PANTRY_POS },
    bookshelfTopY: KITCHEN_PANTRY_SILL_Y,
    sideTablePos: { ...KITCHEN_TABLE_POS },
    sideTableTopY: KITCHEN_TABLE_TOP_Y,
    crackPos: { x: -4.65, z: -0.44 },
    chestPos: { ...KITCHEN_TABLE_POS },
    chestTopY: KITCHEN_TABLE_TOP_Y,
    woodenBoxLandPos: { x: 0, z: 0 },
    brassKeyPos: { ...KITCHEN_KEY_POS },
    vineLedges: [],
  };
}

/** Procedural warm kiln-fired terracotta / cotto kitchen floor tile texture + bump */
function createTerracottaTileTextures(maxAnisotropy: number): {
  map: THREE.CanvasTexture;
  bumpMap: THREE.CanvasTexture;
} {
  const size = 512;
  const col = document.createElement('canvas');
  col.width = size;
  col.height = size;
  const ctx = col.getContext('2d')!;

  const bump = document.createElement('canvas');
  bump.width = size;
  bump.height = size;
  const bctx = bump.getContext('2d')!;

  // Mortar grout base
  ctx.fillStyle = '#4e3c30';
  ctx.fillRect(0, 0, size, size);
  bctx.fillStyle = '#383838';
  bctx.fillRect(0, 0, size, size);

  const tiles = 4;
  const step = size / tiles;
  const grout = 5;

  for (let gy = 0; gy < tiles; gy++) {
    for (let gx = 0; gx < tiles; gx++) {
      const seed = (gx * 37 + gy * 73) % 19;
      const r = 152 + ((seed * 7) % 24) - 10;
      const g = 88 + ((seed * 11) % 18) - 8;
      const b = 56 + ((seed * 5) % 14) - 6;

      const x0 = gx * step + grout;
      const y0 = gy * step + grout;
      const tw = step - grout * 2;
      const th = step - grout * 2;

      const grad = ctx.createLinearGradient(x0, y0, x0 + tw, y0 + th);
      grad.addColorStop(0, `rgb(${r + 12}, ${g + 8}, ${b + 5})`);
      grad.addColorStop(0.55, `rgb(${r}, ${g}, ${b})`);
      grad.addColorStop(1, `rgb(${r - 14}, ${g - 9}, ${b - 6})`);
      ctx.fillStyle = grad;
      ctx.fillRect(x0, y0, tw, th);

      // Subtle hand-pressed cotto speckles & firing variation
      for (let s = 0; s < 26; s++) {
        const sx = x0 + ((seed * 31 + s * 47) % Math.max(1, Math.floor(tw - 6))) + 3;
        const sy = y0 + ((seed * 53 + s * 29) % Math.max(1, Math.floor(th - 6))) + 3;
        const rad = 1.5 + (s % 4) * 0.9;
        ctx.fillStyle = s % 2 === 0 ? 'rgba(62, 34, 20, 0.14)' : 'rgba(222, 168, 128, 0.11)';
        ctx.beginPath();
        ctx.arc(sx, sy, rad, 0, Math.PI * 2);
        ctx.fill();
      }

      // Soft beveled tile edges
      ctx.strokeStyle = 'rgba(235, 195, 158, 0.15)';
      ctx.lineWidth = 2;
      ctx.strokeRect(x0 + 1, y0 + 1, tw - 2, th - 2);

      // Bump height
      bctx.fillStyle = '#d4d4d4';
      bctx.fillRect(x0 + 1, y0 + 1, tw - 2, th - 2);
    }
  }

  const map = new THREE.CanvasTexture(col);
  map.colorSpace = THREE.SRGBColorSpace;
  map.wrapS = THREE.RepeatWrapping;
  map.wrapT = THREE.RepeatWrapping;
  map.repeat.set(7.5, 6.2);
  map.anisotropy = maxAnisotropy;

  const bumpMap = new THREE.CanvasTexture(bump);
  bumpMap.wrapS = THREE.RepeatWrapping;
  bumpMap.wrapT = THREE.RepeatWrapping;
  bumpMap.repeat.set(7.5, 6.2);
  bumpMap.anisotropy = maxAnisotropy;

  return { map, bumpMap };
}

/** Procedural aged ceramic backsplash & kitchen plaster wall texture */
function createKitchenWallTexture(maxAnisotropy: number): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 512;
  const ctx = c.getContext('2d')!;

  // Upper aged warm plaster
  const plasterGrad = ctx.createLinearGradient(0, 0, 0, 310);
  plasterGrad.addColorStop(0, '#a8967c');
  plasterGrad.addColorStop(1, '#c3b298');
  ctx.fillStyle = plasterGrad;
  ctx.fillRect(0, 0, 512, 310);

  // Subtle plaster mottling
  for (let i = 0; i < 160; i++) {
    const x = (i * 89) % 512;
    const y = (i * 53) % 300;
    const r = 10 + (i % 24);
    ctx.fillStyle = i % 2 === 0 ? 'rgba(92, 74, 54, 0.06)' : 'rgba(244, 232, 210, 0.05)';
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fill();
  }

  // Timber rail trim separating plaster and ceramic dado tiles
  ctx.fillStyle = '#4e3524';
  ctx.fillRect(0, 304, 512, 16);

  // Lower cream & antique sage Victorian kitchen tiles
  ctx.fillStyle = '#7f7264';
  ctx.fillRect(0, 320, 512, 192);
  const cols = 12;
  const rows = 5;
  const tw = 512 / cols;
  const th = 192 / rows;
  for (let r = 0; r < rows; r++) {
    for (let cx = 0; cx < cols; cx++) {
      const checker = (r + cx) % 3 === 0;
      ctx.fillStyle = checker ? '#b8baa8' : '#d5cbb9';
      ctx.fillRect(cx * tw + 2, 320 + r * th + 2, tw - 4, th - 4);
      ctx.fillStyle = 'rgba(255,255,255,0.12)';
      ctx.fillRect(cx * tw + 3, 320 + r * th + 3, tw - 6, 4);
    }
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.ClampToEdgeWrapping;
  tex.repeat.set(3.2, 1);
  tex.anisotropy = maxAnisotropy;
  return tex;
}

/** Ultra-soft feathered nocturnal skylight penumbra texture for 2056 (no hard circular edge or harsh cross) */
function createSkylightPoolTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 256;
  const ctx = c.getContext('2d')!;
  ctx.clearRect(0, 0, 256, 256);

  // Soft wide feathered diffuse twilight pool
  const grad = ctx.createRadialGradient(128, 128, 6, 128, 128, 124);
  grad.addColorStop(0, 'rgba(182, 212, 245, 0.56)');
  grad.addColorStop(0.32, 'rgba(155, 192, 232, 0.34)');
  grad.addColorStop(0.66, 'rgba(120, 162, 208, 0.12)');
  grad.addColorStop(0.88, 'rgba(95, 136, 184, 0.03)');
  grad.addColorStop(1, 'rgba(80, 120, 170, 0)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 256, 256);

  // Subtle organic cloud/mist softness (zero sharp geometric crossbars)
  const softPatch = ctx.createRadialGradient(108, 114, 10, 108, 114, 72);
  softPatch.addColorStop(0, 'rgba(205, 226, 250, 0.16)');
  softPatch.addColorStop(1, 'rgba(205, 226, 250, 0)');
  ctx.fillStyle = softPatch;
  ctx.fillRect(0, 0, 256, 256);

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

interface CopperPotEntry {
  pivot: THREE.Group;
  worldX: number;
  worldY: number;
  worldZ: number;
  angle: number;
  angVel: number;
  cooldown: number;
}

interface SteamWispEntry {
  sprite: THREE.Sprite;
  phase: number;
  baseX: number;
  baseZ: number;
}

interface RainDropEntry {
  mesh: THREE.Mesh;
  phase: number;
  speed: number;
  x: number;
  z: number;
}

export interface KitchenUpdateState {
  kitchenLatchOpened: boolean;
  kitchenJar1Dropped: boolean;
  kitchenJar2Dropped: boolean;
  hasKitchenKey: boolean;
  doorUnlocked: boolean;
}

export interface KitchenInteractionFeedback {
  proximityTarget: PuzzleInteractId | null;
  contactTarget: PuzzleInteractId | null;
  contactCharge: number;
}

export interface KitchenUpdateResult {
  jar1JustLanded: boolean;
  jar2JustLanded: boolean;
  dumbwaiterJustStartedDescent: boolean;
  dumbwaiterDescended: boolean;
}

export interface KitchenRoomRig {
  group: THREE.Group;
  floorMat: THREE.MeshPhysicalMaterial;
  wallMat: THREE.MeshStandardMaterial;
  ageableMaterials: AgeableMaterialTarget[];
  cobwebs: THREE.Mesh[];
  nudgeCopperPots: (catX: number, catY: number, catZ: number, speed: number) => boolean;
  update: (
    state: KitchenUpdateState,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    feedback: KitchenInteractionFeedback,
  ) => KitchenUpdateResult;
  reset: () => void;
}

const COPPER_1920 = new THREE.Color(0xc9743c);
const COPPER_2022 = new THREE.Color(0x4b7466); // Oxidized verdigris copper patina!
const FLOOR_KITCHEN_1920 = new THREE.Color(0xdcbba2);
const FLOOR_KITCHEN_2022 = new THREE.Color(0x697c94);
const WALL_KITCHEN_1920 = new THREE.Color(0xd2c0aa);
const WALL_KITCHEN_2022 = new THREE.Color(0x6d7f98);
const IRON_1920 = new THREE.Color(0x282524);
const IRON_RUST_2022 = new THREE.Color(0x633b28);

/** Builds a sculpted LatheGeometry copper pot/pan with forged iron handle */
function buildHangingCopperPot(
  copperMat: THREE.MeshStandardMaterial,
  ironMat: THREE.MeshStandardMaterial,
  kind: 'saucepan' | 'skillet' | 'kettle_pan',
): THREE.Group {
  const g = new THREE.Group();
  const radius = kind === 'skillet' ? 0.16 : kind === 'saucepan' ? 0.13 : 0.11;
  const depth = kind === 'skillet' ? 0.055 : kind === 'saucepan' ? 0.11 : 0.095;

  // Forged hanging loop + stem descending from hook at y = 0
  const handleLen = kind === 'skillet' ? 0.24 : 0.20;
  const loop = new THREE.Mesh(new THREE.TorusGeometry(0.022, 0.005, 6, 12), ironMat);
  loop.position.y = -0.02;
  const stem = new THREE.Mesh(
    new THREE.CylinderGeometry(0.009, 0.011, handleLen, 8),
    ironMat,
  );
  stem.position.y = -0.02 - handleLen / 2;
  g.add(loop, stem);

  // Sculpted copper pan body facing cleanly sideways/outward
  const pts = [
    new THREE.Vector2(0.0, 0.0),
    new THREE.Vector2(radius * 0.86, 0.0),
    new THREE.Vector2(radius, depth * 0.35),
    new THREE.Vector2(radius * 1.03, depth),
    new THREE.Vector2(radius * 0.92, depth),
    new THREE.Vector2(radius * 0.84, depth * 0.14),
    new THREE.Vector2(0.0, depth * 0.14),
  ];
  const body = new THREE.Mesh(new THREE.LatheGeometry(pts, 16), copperMat);
  body.rotation.x = Math.PI / 2;
  body.position.set(0, -0.02 - handleLen - radius * 0.82, -depth * 0.35);
  body.castShadow = true;
  g.add(body);

  return g;
}

/** Builds a heavy glass preserves jar filled with fruit preserves + waxed cloth lid & twine */
function buildPreservesJar(fillHex: number): {
  group: THREE.Group;
  glassMat: THREE.MeshStandardMaterial;
  clothMat: THREE.MeshStandardMaterial;
} {
  const group = new THREE.Group();

  const glassMat = new THREE.MeshStandardMaterial({
    color: 0xdbe9e2,
    roughness: 0.16,
    metalness: 0.08,
    transparent: true,
    opacity: 0.56,
    depthWrite: false,
  });
  const fillMat = new THREE.MeshStandardMaterial({
    color: fillHex,
    roughness: 0.32,
    metalness: 0.05,
  });
  const clothMat = new THREE.MeshStandardMaterial({
    color: 0xe6d6bc,
    roughness: 0.9,
    metalness: 0.0,
  });
  const twineMat = new THREE.MeshStandardMaterial({
    color: 0x9b794a,
    roughness: 0.92,
  });

  // Inner fruit preserves mass
  const fillPts = [
    new THREE.Vector2(0.0, 0.02),
    new THREE.Vector2(0.086, 0.02),
    new THREE.Vector2(0.092, 0.16),
    new THREE.Vector2(0.072, 0.21),
    new THREE.Vector2(0.0, 0.21),
  ];
  const fill = new THREE.Mesh(new THREE.LatheGeometry(fillPts, 14), fillMat);
  group.add(fill);

  // Outer curved Victorian canning jar
  const glassPts = [
    new THREE.Vector2(0.0, 0.0),
    new THREE.Vector2(0.098, 0.0),
    new THREE.Vector2(0.106, 0.03),
    new THREE.Vector2(0.106, 0.18),
    new THREE.Vector2(0.078, 0.225),
    new THREE.Vector2(0.084, 0.25),
    new THREE.Vector2(0.074, 0.255),
  ];
  const glass = new THREE.Mesh(new THREE.LatheGeometry(glassPts, 16), glassMat);
  glass.renderOrder = 2;
  glass.castShadow = true;
  group.add(glass);

  // Waxed gingham/linen top cover & twine tie around neck
  const cap = new THREE.Mesh(new THREE.CylinderGeometry(0.082, 0.098, 0.052, 14), clothMat);
  cap.position.y = 0.252;
  const twine = new THREE.Mesh(new THREE.TorusGeometry(0.084, 0.008, 6, 16), twineMat);
  twine.rotation.x = Math.PI / 2;
  twine.position.y = 0.232;
  group.add(cap, twine);

  return { group, glassMat, clothMat };
}

export function buildKitchenRoomRig(
  maxAnisotropy: number,
  softGlowTex: THREE.CanvasTexture,
  cobwebTex: THREE.CanvasTexture,
): KitchenRoomRig {
  const group = new THREE.Group();
  const ageableMaterials: AgeableMaterialTarget[] = [];
  const cobwebs: THREE.Mesh[] = [];
  const copperPots: CopperPotEntry[] = [];
  const steamWisps: SteamWispEntry[] = [];
  const rainDrops: RainDropEntry[] = [];

  const hw = KITCHEN_WIDTH / 2;
  const hd = KITCHEN_DEPTH / 2;
  const wallH = 4.15;

  const registerAgeable = (mat: THREE.MeshStandardMaterial) => {
    ageableMaterials.push({
      mat,
      baseColor: mat.color.clone(),
      baseRoughness: mat.roughness,
    });
    return mat;
  };

  // Shared tactile PBR materials
  const oakMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x69452c, roughness: 0.72, metalness: 0.04 }),
  );
  const darkWalnutMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x3b2619, roughness: 0.74, metalness: 0.05 }),
  );
  const butcherTopMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x9c724b, roughness: 0.68, metalness: 0.02 }),
  );
  const stoneMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x6f685e, roughness: 0.9, metalness: 0.03 }),
  );
  const castIronMat = new THREE.MeshStandardMaterial({
    color: 0x242222,
    roughness: 0.62,
    metalness: 0.72,
  });
  const rustyIronMat = new THREE.MeshStandardMaterial({
    color: IRON_1920.clone(),
    roughness: 0.56,
    metalness: 0.74,
  });
  const copperMat = new THREE.MeshStandardMaterial({
    color: COPPER_1920.clone(),
    roughness: 0.28,
    metalness: 0.86,
  });
  const brassMat = new THREE.MeshStandardMaterial({
    color: 0xb88b42,
    roughness: 0.34,
    metalness: 0.82,
  });
  const ropeMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xaa8b5c, roughness: 0.94, metalness: 0.0 }),
  );

  // ============================================================================
  // 1. FLOOR (Terracotta / Cotto Tiles) & BACK WALLS + CUTAWAY CURBS
  // ============================================================================
  const { map: tileMap, bumpMap: tileBump } = createTerracottaTileTextures(maxAnisotropy);
  const floorMat = new THREE.MeshPhysicalMaterial({
    map: tileMap,
    bumpMap: tileBump,
    bumpScale: 0.028,
    color: FLOOR_KITCHEN_1920.clone(),
    roughness: 0.64,
    metalness: 0.04,
    clearcoat: 0.24,
    clearcoatRoughness: 0.36,
  });
  const floorMesh = new THREE.Mesh(
    new THREE.PlaneGeometry(KITCHEN_WIDTH, KITCHEN_DEPTH),
    floorMat,
  );
  floorMesh.rotation.x = -Math.PI / 2;
  floorMesh.receiveShadow = true;
  group.add(floorMesh);

  // Subtle damp dust & grime floor overlay in 2022
  const dampFloorMat = new THREE.MeshStandardMaterial({
    color: 0x1b2733,
    roughness: 0.22,
    metalness: 0.08,
    transparent: true,
    opacity: 0,
    depthWrite: false,
    polygonOffset: true,
    polygonOffsetFactor: -1,
  });
  const dampFloorPatch = new THREE.Mesh(new THREE.CircleGeometry(2.4, 24), dampFloorMat);
  dampFloorPatch.rotation.x = -Math.PI / 2;
  dampFloorPatch.position.set(-0.6, 0.012, -0.4);
  group.add(dampFloorPatch);

  // North & West walls (aged ceramic dado tiles + plaster)
  const wallTex = createKitchenWallTexture(maxAnisotropy);
  const wallMat = new THREE.MeshStandardMaterial({
    map: wallTex,
    color: WALL_KITCHEN_1920.clone(),
    roughness: 0.86,
    metalness: 0.04,
  });

  const northWall = new THREE.Mesh(
    new THREE.BoxGeometry(KITCHEN_WIDTH + 0.5, wallH, 0.46),
    wallMat,
  );
  northWall.position.set(0, wallH / 2, -hd - 0.23);
  northWall.receiveShadow = true;
  group.add(northWall);

  const westWall = new THREE.Mesh(
    new THREE.BoxGeometry(0.46, wallH, KITCHEN_DEPTH + 0.5),
    wallMat,
  );
  westWall.position.set(-hw - 0.23, wallH / 2, 0);
  westWall.receiveShadow = true;
  group.add(westWall);

  // Diorama cutaway low plinth curbs on South & East (open 3/4 view!)
  const southCurb = new THREE.Mesh(
    new THREE.BoxGeometry(KITCHEN_WIDTH + 0.5, 0.34, 0.36),
    darkWalnutMat,
  );
  southCurb.position.set(0, 0.17, hd + 0.18);
  const eastCurb = new THREE.Mesh(
    new THREE.BoxGeometry(0.36, 0.34, KITCHEN_DEPTH + 0.5),
    darkWalnutMat,
  );
  eastCurb.position.set(hw + 0.18, 0.17, 0);
  // Top oak cornice crown molding on North & West walls
  const northCrown = new THREE.Mesh(
    new THREE.BoxGeometry(KITCHEN_WIDTH + 0.6, 0.18, 0.56),
    darkWalnutMat,
  );
  northCrown.position.set(0, wallH + 0.05, -hd - 0.2);
  const westCrown = new THREE.Mesh(
    new THREE.BoxGeometry(0.56, 0.18, KITCHEN_DEPTH + 0.6),
    darkWalnutMat,
  );
  westCrown.position.set(-hw - 0.2, wallH + 0.05, 0);
  group.add(southCurb, eastCurb, northCrown, westCrown);

  // ============================================================================
  // 2. CAST-IRON VICTORIAN STOVE + STEAMING COPPER KETTLE (North-West)
  // ============================================================================
  const stoveGroup = new THREE.Group();
  stoveGroup.position.set(KITCHEN_STOVE_POS.x, 0, KITCHEN_STOVE_POS.z);

  const stoveBody = new THREE.Mesh(new THREE.BoxGeometry(1.74, 0.78, 1.02), castIronMat);
  stoveBody.position.y = 0.50;
  stoveBody.castShadow = true;
  stoveBody.receiveShadow = true;
  stoveGroup.add(stoveBody);

  // Ornate cast-iron stove top plate & legs
  const stoveTop = new THREE.Mesh(new THREE.BoxGeometry(1.82, 0.07, 1.10), castIronMat);
  stoveTop.position.y = KITCHEN_STOVE_TOP_Y - 0.035;
  stoveTop.receiveShadow = true;
  stoveGroup.add(stoveTop);

  [
    [-0.76, -0.40],
    [0.76, -0.40],
    [-0.76, 0.40],
    [0.76, 0.40],
  ].forEach(([lx, lz]) => {
    const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.045, 0.14, 8), castIronMat);
    leg.position.set(lx, 0.07, lz);
    stoveGroup.add(leg);
  });

  // Glowing firebox grate (alive orange embers in 1920 -> cold ash in 2022)
  const fireboxMat = new THREE.MeshStandardMaterial({
    color: 0x3b180a,
    emissive: 0xff6218,
    emissiveIntensity: 2.2,
    roughness: 0.85,
  });
  const firebox = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.28, 0.06), fireboxMat);
  firebox.position.set(-0.36, 0.54, 0.50);
  stoveGroup.add(firebox);

  // Firebox iron bars + oven brass door handle
  for (let i = -2; i <= 2; i++) {
    const bar = new THREE.Mesh(new THREE.BoxGeometry(0.025, 0.28, 0.04), castIronMat);
    bar.position.set(-0.36 + i * 0.11, 0.54, 0.53);
    stoveGroup.add(bar);
  }
  const ovenDoor = new THREE.Mesh(new THREE.BoxGeometry(0.66, 0.42, 0.05), castIronMat);
  ovenDoor.position.set(0.38, 0.48, 0.51);
  const ovenHandle = new THREE.Mesh(new THREE.CylinderGeometry(0.015, 0.015, 0.36, 8), brassMat);
  ovenHandle.rotation.z = Math.PI / 2;
  ovenHandle.position.set(0.38, 0.63, 0.56);
  stoveGroup.add(ovenDoor, ovenHandle);

  // Cast-iron stovepipe chimney rising cleanly up North wall
  const flue = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.125, 3.15, 14), castIronMat);
  flue.position.set(-0.42, KITCHEN_STOVE_TOP_Y + 1.56, -0.34);
  flue.castShadow = true;
  const flueCollar = new THREE.Mesh(new THREE.TorusGeometry(0.135, 0.024, 8, 16), brassMat);
  flueCollar.rotation.x = Math.PI / 2;
  flueCollar.position.set(-0.42, KITCHEN_STOVE_TOP_Y + 0.06, -0.34);
  stoveGroup.add(flue, flueCollar);

  // Burner rings
  [-0.36, 0.36].forEach((bx) => {
    const burner = new THREE.Mesh(new THREE.TorusGeometry(0.18, 0.018, 6, 18), castIronMat);
    burner.rotation.x = Math.PI / 2;
    burner.position.set(bx, KITCHEN_STOVE_TOP_Y + 0.008, 0.04);
    stoveGroup.add(burner);
  });

  // Sculpted LatheGeometry Copper Kettle perched on the left burner (steams gently in 1920!)
  const kettleGroup = new THREE.Group();
  kettleGroup.position.set(-0.36, KITCHEN_STOVE_TOP_Y, 0.04);
  const kettlePts = [
    new THREE.Vector2(0.0, 0.0),
    new THREE.Vector2(0.155, 0.0),
    new THREE.Vector2(0.175, 0.075),
    new THREE.Vector2(0.14, 0.165),
    new THREE.Vector2(0.085, 0.195),
    new THREE.Vector2(0.095, 0.215),
    new THREE.Vector2(0.0, 0.225),
  ];
  const kettleBody = new THREE.Mesh(new THREE.LatheGeometry(kettlePts, 18), copperMat);
  kettleBody.castShadow = true;
  const kettleKnob = new THREE.Mesh(new THREE.SphereGeometry(0.024, 10, 8), darkWalnutMat);
  kettleKnob.position.y = 0.24;
  const spoutCurve = new THREE.CatmullRomCurve3([
    new THREE.Vector3(0.13, 0.08, 0),
    new THREE.Vector3(0.22, 0.12, 0),
    new THREE.Vector3(0.27, 0.22, 0),
  ]);
  const spout = new THREE.Mesh(new THREE.TubeGeometry(spoutCurve, 12, 0.02, 8, false), copperMat);
  const kHandle = new THREE.Mesh(
    new THREE.TorusGeometry(0.135, 0.013, 8, 18, Math.PI),
    castIronMat,
  );
  kHandle.position.y = 0.18;
  kettleGroup.add(kettleBody, kettleKnob, spout, kHandle);
  stoveGroup.add(kettleGroup);

  // Soft rising steam wisps from the kettle spout (visible in 1920, fades out in 2022)
  for (let i = 0; i < 6; i++) {
    const sMat = new THREE.SpriteMaterial({
      map: softGlowTex,
      color: 0xf6efe5,
      transparent: true,
      opacity: 0.26,
      depthWrite: false,
    });
    const sp = new THREE.Sprite(sMat);
    sp.scale.set(0.24, 0.24, 1);
    const bx = KITCHEN_STOVE_POS.x - 0.08;
    const bz = KITCHEN_STOVE_POS.z + 0.04;
    sp.position.set(bx, KITCHEN_STOVE_TOP_Y + 0.24, bz);
    group.add(sp);
    steamWisps.push({ sprite: sp, phase: i / 6, baseX: bx, baseZ: bz });
  }

  // Warm stove hearth PointLight (1920 only)
  const stoveLight = new THREE.PointLight(0xff8e36, 4.4, 10.5, 1.55);
  stoveLight.position.set(KITCHEN_STOVE_POS.x - 0.15, 1.35, KITCHEN_STOVE_POS.z + 0.95);
  group.add(stoveLight);
  group.add(stoveGroup);

  // ============================================================================
  // 3. LARGE WOODEN CENTRAL PREP TABLE + SIDE STOOL + CULINARY PROPS
  // ============================================================================
  const tableGroup = new THREE.Group();
  tableGroup.position.set(KITCHEN_TABLE_POS.x, 0, KITCHEN_TABLE_POS.z);

  const tableTop = new THREE.Mesh(new THREE.BoxGeometry(2.74, 0.09, 1.36), butcherTopMat);
  tableTop.position.y = KITCHEN_TABLE_TOP_Y - 0.045;
  tableTop.castShadow = true;
  tableTop.receiveShadow = true;
  const tableApron = new THREE.Mesh(new THREE.BoxGeometry(2.50, 0.14, 1.14), oakMat);
  tableApron.position.y = KITCHEN_TABLE_TOP_Y - 0.15;
  const lowerShelf = new THREE.Mesh(new THREE.BoxGeometry(2.42, 0.045, 1.04), oakMat);
  lowerShelf.position.y = 0.22;
  tableGroup.add(tableTop, tableApron, lowerShelf);

  // Turned sturdy wooden legs
  [
    [-1.22, -0.54],
    [1.22, -0.54],
    [-1.22, 0.54],
    [1.22, 0.54],
  ].forEach(([lx, lz]) => {
    const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.052, 0.042, 0.72, 10), oakMat);
    leg.position.set(lx, 0.36, lz);
    leg.castShadow = true;
    tableGroup.add(leg);
  });

  // Cozy culinary details tucked on right/back edge of prep table (leaving left jump lane 100% clear!)
  const chopBoard = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.036, 0.38), butcherTopMat);
  chopBoard.position.set(0.72, KITCHEN_TABLE_TOP_Y + 0.018, -0.24);
  chopBoard.rotation.y = 0.08;
  const rollingPin = new THREE.Mesh(new THREE.CylinderGeometry(0.026, 0.026, 0.36, 10), oakMat);
  rollingPin.rotation.z = Math.PI / 2;
  rollingPin.rotation.y = 0.35;
  rollingPin.position.set(0.68, KITCHEN_TABLE_TOP_Y + 0.06, -0.22);
  const breadMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xb77b3d, roughness: 0.88 }),
  );
  const breadLoaf = new THREE.Mesh(new THREE.SphereGeometry(0.16, 12, 10), breadMat);
  breadLoaf.scale.set(1.35, 0.56, 0.82);
  breadLoaf.position.set(0.76, KITCHEN_TABLE_TOP_Y + 0.085, -0.30);
  breadLoaf.rotation.y = 0.14;
  const bowlMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xb68a62, roughness: 0.52 }),
  );
  const bowlPts = [
    new THREE.Vector2(0, 0),
    new THREE.Vector2(0.12, 0),
    new THREE.Vector2(0.18, 0.11),
    new THREE.Vector2(0.16, 0.115),
    new THREE.Vector2(0.10, 0.02),
    new THREE.Vector2(0, 0.02),
  ];
  const bowl = new THREE.Mesh(new THREE.LatheGeometry(bowlPts, 14), bowlMat);
  bowl.position.set(1.08, KITCHEN_TABLE_TOP_Y + 0.004, -0.26);
  const lowerBowl = new THREE.Mesh(new THREE.LatheGeometry(bowlPts, 14), bowlMat);
  lowerBowl.position.set(-0.55, 0.245, 0.05);
  tableGroup.add(chopBoard, rollingPin, breadLoaf, bowl, lowerBowl);
  group.add(tableGroup);

  // Helper wooden step-stool right beside central prep table
  const buildWoodenStool = (x: number, z: number, topY: number, w = 0.74, d = 0.74) => {
    const s = new THREE.Group();
    s.position.set(x, 0, z);
    const seat = new THREE.Mesh(new THREE.BoxGeometry(w, 0.065, d), butcherTopMat);
    seat.position.y = topY - 0.032;
    seat.castShadow = true;
    seat.receiveShadow = true;
    s.add(seat);
    const ox = w * 0.38;
    const oz = d * 0.38;
    [
      [-ox, -oz],
      [ox, -oz],
      [-ox, oz],
      [ox, oz],
    ].forEach(([lx, lz]) => {
      const leg = new THREE.Mesh(
        new THREE.CylinderGeometry(0.032, 0.026, topY - 0.05, 8),
        oakMat,
      );
      leg.position.set(lx, (topY - 0.05) / 2, lz);
      leg.castShadow = true;
      s.add(leg);
    });
    group.add(s);
  };
  buildWoodenStool(-0.52, 1.62, 0.44, 0.72, 0.72);
  buildWoodenStool(0.62, -3.48, 0.46, 0.80, 0.76);
  buildWoodenStool(3.04, -3.62, 0.74, 1.22, 0.84);

  // South-West rustic flour chest / sideboard (alternate step onto West shelves)
  const swChest = new THREE.Group();
  swChest.position.set(-5.55, 0, 2.55);
  const swBody = new THREE.Mesh(new THREE.BoxGeometry(1.12, 0.68, 1.12), oakMat);
  swBody.position.y = 0.34;
  swBody.castShadow = true;
  swBody.receiveShadow = true;
  const swLid = new THREE.Mesh(new THREE.BoxGeometry(1.18, 0.07, 1.18), butcherTopMat);
  swLid.position.y = 0.705;
  swLid.receiveShadow = true;
  swChest.add(swBody, swLid);
  group.add(swChest);

  // ============================================================================
  // 4. WEST WALL CLIMBING SHELVES + HANGING REACTIVE COPPER POTS + GLASS JARS
  // ============================================================================
  const buildWallShelf = (
    x: number,
    y: number,
    z: number,
    w: number,
    d: number,
    onWestWall: boolean,
  ) => {
    const sg = new THREE.Group();
    sg.position.set(x, y, z);
    const plank = new THREE.Mesh(new THREE.BoxGeometry(w, 0.075, d), oakMat);
    plank.position.y = -0.037;
    plank.castShadow = true;
    plank.receiveShadow = true;
    sg.add(plank);

    // Forged wrought-iron L-brackets + diagonal corbel braces anchored flush into the wall!
    const bracketCount = 2;
    for (let i = 0; i < bracketCount; i++) {
      const t = i === 0 ? -0.34 : 0.34;
      if (onWestWall) {
        const wallLocalX = -hw - x;
        const armLen = Math.max(0.45, w * 0.72);
        const wallPlate = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.36, 0.08), castIronMat);
        wallPlate.position.set(wallLocalX + 0.025, -0.22, t * d);
        const horizArm = new THREE.Mesh(new THREE.BoxGeometry(armLen, 0.045, 0.055), castIronMat);
        horizArm.position.set(wallLocalX + armLen / 2 + 0.02, -0.095, t * d);
        const diagLen = Math.hypot(armLen * 0.78, 0.28);
        const diag = new THREE.Mesh(new THREE.BoxGeometry(diagLen, 0.036, 0.042), castIronMat);
        diag.position.set(wallLocalX + armLen * 0.42, -0.22, t * d);
        diag.rotation.z = Math.atan2(0.28, armLen * 0.78);
        sg.add(wallPlate, horizArm, diag);
      } else {
        const wallLocalZ = -hd - z;
        const armLen = Math.max(0.42, d * 0.72);
        const wallPlate = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.36, 0.045), castIronMat);
        wallPlate.position.set(t * w, -0.22, wallLocalZ + 0.025);
        const horizArm = new THREE.Mesh(new THREE.BoxGeometry(0.055, 0.045, armLen), castIronMat);
        horizArm.position.set(t * w, -0.095, wallLocalZ + armLen / 2 + 0.02);
        const diagLen = Math.hypot(armLen * 0.78, 0.28);
        const diag = new THREE.Mesh(new THREE.BoxGeometry(0.042, 0.036, diagLen), castIronMat);
        diag.position.set(t * w, -0.22, wallLocalZ + armLen * 0.42);
        diag.rotation.x = -Math.atan2(0.28, armLen * 0.78);
        sg.add(wallPlate, horizArm, diag);
      }
    }
    group.add(sg);
    return sg;
  };

  // West Lower Shelf (topY 1.24) & Upper Shelf (topY 1.62)
  buildWallShelf(-5.38, 1.24, 1.18, 1.44, 1.22, true);
  buildWallShelf(-5.56, 1.62, 0.44, 1.18, 0.94, true);

  // Overhead wrought-iron pot rack rail along the West shelves + 5 hanging reactive copper pots!
  // Rail spans cleanly between the two wall-anchored forged brackets (zero floating overhang!)
  const westPotRail = new THREE.Mesh(
    new THREE.CylinderGeometry(0.017, 0.017, 2.04, 10),
    castIronMat,
  );
  westPotRail.rotation.x = Math.PI / 2;
  westPotRail.position.set(-4.84, 1.98, 0.92);
  group.add(westPotRail);

  // Two heavy forged iron wall brackets with wall flange plates, diagonal struts & shelf-edge stanchions
  [-0.08, 1.92].forEach((rz) => {
    // Wall flange bolted to West masonry wall
    const wallFlange = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.42, 0.09), castIronMat);
    wallFlange.position.set(-hw + 0.025, 1.84, rz);
    // Horizontal bracket beam from West wall to pot rail
    const arm = new THREE.Mesh(new THREE.BoxGeometry(1.48, 0.038, 0.042), castIronMat);
    arm.position.set(-5.56, 1.98, rz);
    // Angled forged diagonal brace from wall plate up to mid-arm
    const brace = new THREE.Mesh(new THREE.BoxGeometry(0.68, 0.03, 0.032), castIronMat);
    brace.position.set(-5.96, 1.82, rz);
    brace.rotation.z = 0.46;
    // Forged iron collar & finial knob capping the rail end
    const collar = new THREE.Mesh(new THREE.CylinderGeometry(0.028, 0.028, 0.06, 10), castIronMat);
    collar.rotation.x = Math.PI / 2;
    collar.position.set(-4.84, 1.98, rz);
    group.add(wallFlange, arm, brace, collar);
  });

  // Vertical stanchion rod tying the front-south end of the pot rack down into the lower West shelf!
  const shelfStanchion = new THREE.Mesh(
    new THREE.CylinderGeometry(0.015, 0.015, 0.74, 8),
    castIronMat,
  );
  shelfStanchion.position.set(-4.84, 1.61, 1.72);
  const shelfBasePlate = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.045, 0.024, 10), castIronMat);
  shelfBasePlate.position.set(-4.84, 1.252, 1.72);
  group.add(shelfStanchion, shelfBasePlate);

  const potSpecs: Array<{
    x: number;
    y: number;
    z: number;
    kind: 'saucepan' | 'skillet' | 'kettle_pan';
  }> = [
    { x: -4.84, y: 1.96, z: 1.66, kind: 'skillet' },
    { x: -4.84, y: 1.96, z: 1.24, kind: 'saucepan' },
    { x: -4.84, y: 1.96, z: 0.84, kind: 'kettle_pan' },
    { x: -4.84, y: 1.96, z: 0.42, kind: 'saucepan' },
    // Extra hanging copper pan along the lower shelf edge right where Sol leaps from the table!
    { x: -4.68, y: 1.20, z: 1.38, kind: 'skillet' },
  ];

  potSpecs.forEach((p, idx) => {
    const pivot = new THREE.Group();
    pivot.position.set(p.x, p.y, p.z);
    const potMesh = buildHangingCopperPot(copperMat, castIronMat, p.kind);
    potMesh.rotation.y = Math.PI / 2 + (idx % 2 === 0 ? 0.14 : -0.14);
    pivot.add(potMesh);
    group.add(pivot);
    copperPots.push({
      pivot,
      worldX: p.x,
      worldY: p.y - 0.3,
      worldZ: p.z,
      angle: 0,
      angVel: 0,
      cooldown: 0,
    });
  });

  // Decorative North stove backsplash copper rack & spice jars
  const northPotRail = new THREE.Mesh(
    new THREE.CylinderGeometry(0.016, 0.016, 1.85, 8),
    castIronMat,
  );
  northPotRail.rotation.z = Math.PI / 2;
  northPotRail.position.set(-4.20, 2.28, -5.06);
  group.add(northPotRail);
  [-4.80, -4.28, -3.72].forEach((px, idx) => {
    const pivot = new THREE.Group();
    pivot.position.set(px, 2.26, -5.04);
    const pot = buildHangingCopperPot(
      copperMat,
      castIronMat,
      idx === 1 ? 'skillet' : 'saucepan',
    );
    pivot.add(pot);
    group.add(pivot);
  });

  // Decorative glass pantry spice jars neatly tucked along the back edge of the West shelves
  [
    { x: -5.96, y: 1.24, z: 1.56, color: 0xb6522a },
    { x: -5.96, y: 1.24, z: 1.26, color: 0xc2983e },
    { x: -5.98, y: 1.62, z: 0.72, color: 0x6b7f3e },
  ].forEach((j) => {
    const jar = buildPreservesJar(j.color);
    jar.group.scale.setScalar(0.74);
    jar.group.position.set(j.x, j.y, j.z);
    group.add(jar.group);
  });

  // ============================================================================
  // 5. LOW PANTRY WITH IRON GRATE + BRASS KEY + 2022 COLLAPSED GRATE / MOSS / RAIN
  // ============================================================================
  const pantryGroup = new THREE.Group();
  pantryGroup.position.set(KITCHEN_PANTRY_POS.x, 0, KITCHEN_PANTRY_POS.z);

  // Recessed pantry stone masonry arch & top cap
  const pantryLeftPier = new THREE.Mesh(new THREE.BoxGeometry(1.16, 1.24, 0.24), stoneMat);
  pantryLeftPier.position.set(-0.08, 0.62, -0.82);
  const pantryRightPier = new THREE.Mesh(new THREE.BoxGeometry(1.16, 1.24, 0.24), stoneMat);
  pantryRightPier.position.set(-0.08, 0.62, 0.82);
  const pantryTopSlab = new THREE.Mesh(new THREE.BoxGeometry(1.22, 0.14, 1.90), stoneMat);
  pantryTopSlab.position.set(-0.06, 1.24, 0);
  const pantryBack = new THREE.Mesh(
    new THREE.BoxGeometry(0.12, 1.20, 1.48),
    new THREE.MeshStandardMaterial({ color: 0x1a1512, roughness: 0.96 }),
  );
  pantryBack.position.set(-0.56, 0.60, 0);
  const pantryFloor = new THREE.Mesh(new THREE.BoxGeometry(1.14, 0.05, 1.48), stoneMat);
  pantryFloor.position.set(-0.04, 0.025, 0);
  pantryGroup.add(pantryLeftPier, pantryRightPier, pantryTopSlab, pantryBack, pantryFloor);

  // Subtle warm glinting brass key resting inside the pantry (visible through the iron bars!)
  const keyPedestal = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.05, 0.32), oakMat);
  keyPedestal.position.set(0.08, 0.07, 0);
  pantryGroup.add(keyPedestal);

  const pantryBrassKey = buildVictorianKeyMesh('brass', 1.22);
  pantryBrassKey.position.set(
    KITCHEN_KEY_POS.x - KITCHEN_PANTRY_POS.x,
    0.13,
    KITCHEN_KEY_POS.z - KITCHEN_PANTRY_POS.z,
  );
  pantryBrassKey.rotation.set(Math.PI / 2, 0.45, 0.32);
  pantryGroup.add(pantryBrassKey);

  // Subtle gleam light on the brass key inside the pantry so Nyx spots it cleanly through the bars!
  const keyGlintLight = new THREE.PointLight(0xf6cf7c, 0.65, 2.2, 1.8);
  keyGlintLight.position.set(0.16, 0.42, 0);
  pantryGroup.add(keyGlintLight);

  // Heavy wrought-iron grate door (closed in 1920 & 2022 before latch; collapsed onto floor in 2022 after latch!)
  const ironGratePivot = new THREE.Group();
  ironGratePivot.position.set(0.46, 0.04, 0); // Bottom edge pivot at x = -5.19
  const grateFrameTop = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.06, 1.42), rustyIronMat);
  grateFrameTop.position.set(0, 1.12, 0);
  const grateFrameBot = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.06, 1.42), rustyIronMat);
  grateFrameBot.position.set(0, 0.03, 0);
  const grateFrameMid = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.045, 1.42), rustyIronMat);
  grateFrameMid.position.set(0, 0.58, 0);
  ironGratePivot.add(grateFrameTop, grateFrameBot, grateFrameMid);
  for (let i = -4; i <= 4; i++) {
    const bar = new THREE.Mesh(new THREE.CylinderGeometry(0.015, 0.015, 1.12, 6), rustyIronMat);
    bar.position.set(0, 0.58, i * 0.165);
    bar.castShadow = true;
    ironGratePivot.add(bar);
  }
  // Rusted iron hinge pins
  [-0.64, 0.64].forEach((hz) => {
    const hinge = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.09, 0.07), rustyIronMat);
    hinge.position.set(0, 0.94, hz);
    ironGratePivot.add(hinge);
  });
  pantryGroup.add(ironGratePivot);

  // 2022 Rain-corroded aftermath group (damp puddle, fallen damp leaves, moss tufts, dripping rainwater!)
  const dampAftermathGroup = new THREE.Group();
  dampAftermathGroup.visible = false;

  const puddleMat = new THREE.MeshStandardMaterial({
    color: 0x1a2c3d,
    roughness: 0.09,
    metalness: 0.35,
    transparent: true,
    opacity: 0.78,
    polygonOffset: true,
    polygonOffsetFactor: -1,
  });
  const puddle = new THREE.Mesh(new THREE.CircleGeometry(1.18, 22), puddleMat);
  puddle.rotation.x = -Math.PI / 2;
  puddle.scale.set(1.15, 0.88, 1);
  puddle.position.set(0.92, 0.015, 0.06);
  dampAftermathGroup.add(puddle);

  // Velvety dark moss cushions hugging the collapsed grate & pantry floor
  const mossMat = new THREE.MeshStandardMaterial({
    color: 0x2c422c,
    roughness: 0.96,
    metalness: 0.0,
  });
  const mossOffsets = [
    [0.52, -0.58, 0.24],
    [0.72, 0.44, 0.28],
    [1.15, -0.22, 0.22],
    [0.36, 0.68, 0.19],
    [1.38, 0.34, 0.20],
    [0.88, -0.66, 0.18],
    [0.24, -0.42, 0.17],
    [1.04, 0.56, 0.21],
  ];
  mossOffsets.forEach(([mx, mz, mr], idx) => {
    const mound = new THREE.Mesh(new THREE.SphereGeometry(mr, 8, 6), mossMat);
    mound.scale.set(1.1 + (idx % 3) * 0.15, 0.26, 0.95 + (idx % 2) * 0.2);
    mound.position.set(mx, 0.025, mz);
    dampAftermathGroup.add(mound);
  });

  // Instanced damp fallen leaves scattered around the collapsed grate
  const leafShape = new THREE.Shape();
  leafShape.moveTo(0, -0.055);
  leafShape.quadraticCurveTo(0.048, -0.01, 0, 0.065);
  leafShape.quadraticCurveTo(-0.048, -0.01, 0, -0.055);
  const leafGeo = new THREE.ShapeGeometry(leafShape);
  const leafMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    roughness: 0.82,
    metalness: 0.02,
    side: THREE.DoubleSide,
  });
  const leafCount = 34;
  const leafInst = new THREE.InstancedMesh(leafGeo, leafMat, leafCount);
  const dummy = new THREE.Object3D();
  const leafPalette = [
    new THREE.Color(0x3a492a),
    new THREE.Color(0x4e4327),
    new THREE.Color(0x2d3b25),
    new THREE.Color(0x5b462a),
  ];
  for (let i = 0; i < leafCount; i++) {
    const ang = (i * 2.39996) % (Math.PI * 2);
    const rad = 0.22 + ((i * 37) % 100) / 100 * 1.15;
    dummy.position.set(0.84 + Math.cos(ang) * rad, 0.024 + (i % 3) * 0.004, Math.sin(ang) * rad);
    dummy.rotation.set(-Math.PI / 2 + (i % 5) * 0.04, ang, 0);
    const sc = 0.85 + (i % 4) * 0.16;
    dummy.scale.set(sc, sc, sc);
    dummy.updateMatrix();
    leafInst.setMatrixAt(i, dummy.matrix);
    leafInst.setColorAt(i, leafPalette[i % leafPalette.length]);
  }
  leafInst.instanceMatrix.needsUpdate = true;
  if (leafInst.instanceColor) leafInst.instanceColor.needsUpdate = true;
  leafInst.computeBoundingSphere();
  dampAftermathGroup.add(leafInst);

  // Subtle animated rain droplets trickling down from the cracked-open window above
  const dropGeo = new THREE.CylinderGeometry(0.006, 0.009, 0.11, 5);
  const dropMat = new THREE.MeshBasicMaterial({
    color: 0xaad0f5,
    transparent: true,
    opacity: 0.56,
  });
  for (let i = 0; i < 8; i++) {
    const drop = new THREE.Mesh(dropGeo, dropMat);
    const dx = 0.42 + (i % 4) * 0.14;
    const dz = -0.34 + ((i * 23) % 70) / 100;
    drop.position.set(dx, 1.0, dz);
    dampAftermathGroup.add(drop);
    rainDrops.push({
      mesh: drop,
      phase: i / 8,
      speed: 1.45 + (i % 3) * 0.22,
      x: dx,
      z: dz,
    });
  }

  pantryGroup.add(dampAftermathGroup);
  group.add(pantryGroup);

  // ============================================================================
  // 6. SMALL OPENABLE WINDOW ABOVE PANTRY + WOODEN LATCH + BILLOWING CURTAIN
  // ============================================================================
  const pantryWinGroup = new THREE.Group();
  pantryWinGroup.position.set(-hw + 0.04, KITCHEN_PANTRY_SILL_Y, -0.44);

  // Sturdy walkable window sill protruding cleanly into the room
  const winSill = new THREE.Mesh(new THREE.BoxGeometry(1.12, 0.10, 1.38), oakMat);
  winSill.position.set(0.56, -0.05, 0);
  winSill.castShadow = true;
  winSill.receiveShadow = true;
  pantryWinGroup.add(winSill);

  // Window frame & night/day exterior backing pane
  const winBackdropMat = new THREE.MeshBasicMaterial({ color: 0xd9c298 });
  const winBackdrop = new THREE.Mesh(new THREE.PlaneGeometry(1.10, 1.18), winBackdropMat);
  winBackdrop.rotation.y = Math.PI / 2;
  winBackdrop.position.set(0.02, 0.64, 0);
  pantryWinGroup.add(winBackdrop);

  // Outer timber casing
  const frameTop = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.10, 1.32), darkWalnutMat);
  frameTop.position.set(0.08, 1.24, 0);
  const frameL = new THREE.Mesh(new THREE.BoxGeometry(0.16, 1.24, 0.10), darkWalnutMat);
  frameL.position.set(0.08, 0.62, -0.61);
  const frameR = new THREE.Mesh(new THREE.BoxGeometry(0.16, 1.24, 0.10), darkWalnutMat);
  frameR.position.set(0.08, 0.62, 0.61);
  pantryWinGroup.add(frameTop, frameL, frameR);

  // Hinged mullioned wooden casement sash (swings ajar inward when Sol pushes the wooden latch!)
  const casementPivot = new THREE.Group();
  casementPivot.position.set(0.10, 0.04, -0.54);
  const sashGlassMat = new THREE.MeshStandardMaterial({
    color: 0xcfe2ec,
    roughness: 0.14,
    metalness: 0.1,
    transparent: true,
    opacity: 0.34,
  });
  const sashGlass = new THREE.Mesh(new THREE.BoxGeometry(0.03, 1.12, 1.04), sashGlassMat);
  sashGlass.position.set(0, 0.58, 0.54);
  const sashMidV = new THREE.Mesh(new THREE.BoxGeometry(0.06, 1.16, 0.055), oakMat);
  sashMidV.position.set(0, 0.58, 0.54);
  const sashMidH = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.055, 1.08), oakMat);
  sashMidH.position.set(0, 0.58, 0.54);
  const sashEdge = new THREE.Mesh(new THREE.BoxGeometry(0.07, 1.16, 0.07), oakMat);
  sashEdge.position.set(0, 0.58, 1.06);
  casementPivot.add(sashGlass, sashMidV, sashMidH, sashEdge);
  pantryWinGroup.add(casementPivot);

  // Sculpted wooden slide-latch (`chiavistello di legno`) on the window sill right edge
  const latchBase = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.06, 0.24), darkWalnutMat);
  latchBase.position.set(0.18, 0.14, 0.28);
  const latchMat = new THREE.MeshStandardMaterial({
    color: 0xc99658,
    roughness: 0.58,
    emissive: 0x3b2208,
    emissiveIntensity: 0,
  });
  const latchBolt = new THREE.Mesh(new THREE.BoxGeometry(0.10, 0.065, 0.34), latchMat);
  latchBolt.position.set(0.22, 0.16, 0.16);
  const latchPeg = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.022, 0.12, 8), latchMat);
  latchPeg.rotation.z = Math.PI / 2;
  latchPeg.position.set(0.29, 0.16, 0.26);
  const latchPivot = new THREE.Group();
  latchPivot.add(latchBolt, latchPeg);
  pantryWinGroup.add(latchBase, latchPivot);

  // White linen window curtain (`tendina bianca`) that gently billows when latch opens!
  const curtainRod = new THREE.Mesh(new THREE.CylinderGeometry(0.012, 0.012, 1.38, 8), brassMat);
  curtainRod.rotation.x = Math.PI / 2;
  curtainRod.position.set(0.22, 1.24, 0);
  pantryWinGroup.add(curtainRod);

  const curtainMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0xf4eee2,
      roughness: 0.92,
      side: THREE.DoubleSide,
    }),
  );
  const curtainPanels: THREE.Group[] = [];
  [-0.36, 0.0, 0.36].forEach((cz, idx) => {
    const cp = new THREE.Group();
    cp.position.set(0.24, 1.22, cz);
    const cloth = new THREE.Mesh(
      new THREE.PlaneGeometry(0.36, idx === 1 ? 0.62 : 0.88, 3, 4),
      curtainMat,
    );
    cloth.rotation.y = Math.PI / 2;
    cloth.position.y = idx === 1 ? -0.31 : -0.44;
    cp.add(cloth);
    pantryWinGroup.add(cp);
    curtainPanels.push(cp);
  });

  group.add(pantryWinGroup);

  // ============================================================================
  // 7. BLOCKED MAIN KITCHEN DOOR (NORTH-CENTER) + 2022 COLLAPSED BEAMS + SKYLIGHT
  // ============================================================================
  const blockedDoorGroup = new THREE.Group();
  blockedDoorGroup.position.set(-1.15, 0, -hd + 0.02);

  const bFrame = new THREE.Mesh(new THREE.BoxGeometry(1.78, 2.74, 0.16), darkWalnutMat);
  bFrame.position.set(0, 1.37, 0.04);
  const bLeaf = new THREE.Mesh(new THREE.BoxGeometry(1.54, 2.60, 0.10), oakMat);
  bLeaf.position.set(0, 1.30, 0.08);
  const bKnob = new THREE.Mesh(new THREE.SphereGeometry(0.055, 10, 8), brassMat);
  bKnob.position.set(0.56, 1.12, 0.16);
  blockedDoorGroup.add(bFrame, bLeaf, bKnob);

  // 2022 Collapsed oak roof beams barricading the main door!
  const collapsedBeamsGroup = new THREE.Group();
  collapsedBeamsGroup.visible = false;
  const beamMat = new THREE.MeshStandardMaterial({ color: 0x352a24, roughness: 0.94 });
  const beam1 = new THREE.Mesh(new THREE.BoxGeometry(2.35, 0.24, 0.24), beamMat);
  beam1.position.set(0.05, 1.05, 0.34);
  beam1.rotation.z = 0.56;
  beam1.rotation.y = 0.12;
  beam1.castShadow = true;
  const beam2 = new THREE.Mesh(new THREE.BoxGeometry(2.20, 0.22, 0.22), beamMat);
  beam2.position.set(-0.12, 0.88, 0.48);
  beam2.rotation.z = -0.44;
  beam2.rotation.y = -0.14;
  beam2.castShadow = true;
  const beam3 = new THREE.Mesh(new THREE.BoxGeometry(1.65, 0.16, 0.20), beamMat);
  beam3.position.set(0.28, 0.22, 0.56);
  beam3.rotation.y = 0.22;
  beam3.rotation.z = 0.08;
  collapsedBeamsGroup.add(beam1, beam2, beam3);
  blockedDoorGroup.add(collapsedBeamsGroup);
  group.add(blockedDoorGroup);

  // Cracked Skylight blue-grey shafts & moonlit floor pool (2022 atmosphere)
  const skylightTex = createSkylightPoolTexture();
  const skylightShaftMat = new THREE.MeshBasicMaterial({
    map: skylightTex,
    color: 0x8bb6df,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    side: THREE.DoubleSide,
    depthWrite: false,
  });
  const skylightShaft = new THREE.Mesh(new THREE.PlaneGeometry(4.2, 5.4), skylightShaftMat);
  skylightShaft.position.set(-0.4, 2.35, -0.5);
  skylightShaft.rotation.x = -0.28;
  skylightShaft.rotation.y = 0.22;
  group.add(skylightShaft);

  const skylightPoolMat = new THREE.MeshBasicMaterial({
    map: skylightTex,
    color: 0x8eb8e2,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    polygonOffset: true,
    polygonOffsetFactor: -1,
  });
  const skylightPool = new THREE.Mesh(new THREE.PlaneGeometry(5.6, 4.8), skylightPoolMat);
  skylightPool.rotation.x = -Math.PI / 2;
  skylightPool.position.set(-0.2, 0.022, 0.15);
  group.add(skylightPool);

  const skylightLight = new THREE.PointLight(0x7caad9, 0.05, 13.5, 1.45);
  skylightLight.position.set(-0.3, 3.6, -0.2);
  group.add(skylightLight);

  // ============================================================================
  // 8. NORTH-EAST COUNTER, SHELVES, 2 HEAVY PRESERVES JARS & RECESSED DUMBWAITER
  // ============================================================================
  // Low North-East Prep Counter (`bancone`, topY 0.80)
  const neCounter = new THREE.Group();
  neCounter.position.set(1.78, 0, -4.28);
  const cBody = new THREE.Mesh(new THREE.BoxGeometry(2.04, 0.72, 1.06), oakMat);
  cBody.position.y = 0.36;
  cBody.castShadow = true;
  cBody.receiveShadow = true;
  const cTop = new THREE.Mesh(new THREE.BoxGeometry(2.12, 0.08, 1.16), butcherTopMat);
  cTop.position.y = 0.76;
  cTop.receiveShadow = true;
  neCounter.add(cBody, cTop);
  group.add(neCounter);

  // Mid Wall Shelf (topY 1.38) & High Preserves Shelf (topY 1.92)
  buildWallShelf(0.88, 1.38, -4.62, 1.18, 0.90, false);
  buildWallShelf(
    KITCHEN_JAR_SHELF_POS.x,
    KITCHEN_JAR_SHELF_Y,
    KITCHEN_JAR_SHELF_POS.z,
    1.38,
    0.92,
    false,
  );

  // 2 Heavy Glass Preserves Jars perched right beside the dumbwaiter's upper side opening!
  const jar1Rig = buildPreservesJar(0xc86b24); // Rich golden-amber peach preserves
  const jar2Rig = buildPreservesJar(0x6b2238); // Deep burgundy plum preserves
  const jar1Start = new THREE.Vector3(KITCHEN_JAR1_POS.x, KITCHEN_JAR_SHELF_Y, KITCHEN_JAR1_POS.z);
  const jar2Start = new THREE.Vector3(KITCHEN_JAR2_POS.x, KITCHEN_JAR_SHELF_Y, KITCHEN_JAR2_POS.z);
  jar1Rig.group.position.copy(jar1Start);
  jar2Rig.group.position.copy(jar2Start);
  group.add(jar1Rig.group, jar2Rig.group);

  // Recessed Manual Wooden Dumbwaiter Shaft (`montavivande manuale`) at x = 3.68, z = -4.54
  const dwGroup = new THREE.Group();
  dwGroup.position.set(KITCHEN_DUMBWAITER_X, 0, -hd + 0.04);

  // Recessed dark interior shaft backing
  const shaftBack = new THREE.Mesh(
    new THREE.BoxGeometry(1.16, 3.62, 0.08),
    new THREE.MeshStandardMaterial({ color: 0x18110c, roughness: 0.95 }),
  );
  shaftBack.position.set(0, 1.81, 0.06);
  dwGroup.add(shaftBack);

  // Solid wooden outer shaft frame posts & header lintel
  const postL = new THREE.Mesh(new THREE.BoxGeometry(0.18, 3.68, 0.86), darkWalnutMat);
  postL.position.set(-0.66, 1.84, 0.44);
  postL.castShadow = true;
  const postR = new THREE.Mesh(new THREE.BoxGeometry(0.18, 3.68, 0.86), darkWalnutMat);
  postR.position.set(0.66, 1.84, 0.44);
  postR.castShadow = true;
  const shaftHeader = new THREE.Mesh(new THREE.BoxGeometry(1.52, 0.24, 0.92), darkWalnutMat);
  shaftHeader.position.set(0, 3.66, 0.46);
  // Lower cabinet apron below mid-height serving bay
  const shaftLower = new THREE.Mesh(new THREE.BoxGeometry(1.24, 1.24, 0.80), oakMat);
  shaftLower.position.set(0, 0.62, 0.40);
  shaftLower.receiveShadow = true;
  // Mid-height serving bay sill trim
  const midSill = new THREE.Mesh(new THREE.BoxGeometry(1.36, 0.08, 0.92), butcherTopMat);
  midSill.position.set(0, 1.26, 0.46);
  dwGroup.add(postL, postR, shaftHeader, shaftLower, midSill);

  // Vertical wooden guide rails inside shaft
  [-0.54, 0.54].forEach((gx) => {
    const rail = new THREE.Mesh(new THREE.BoxGeometry(0.05, 3.44, 0.08), rustyIronMat);
    rail.position.set(gx, 1.82, 0.42);
    dwGroup.add(rail);
  });

  // Overhead grooved pulley wheel (`carrucola`) that visibly rotates during descent!
  const pulleyWheel = new THREE.Group();
  pulleyWheel.position.set(0, 3.38, 0.46);
  const wheelRim = new THREE.Mesh(new THREE.TorusGeometry(0.15, 0.032, 8, 18), rustyIronMat);
  const wheelHub = new THREE.Mesh(new THREE.CylinderGeometry(0.045, 0.045, 0.09, 10), brassMat);
  wheelHub.rotation.x = Math.PI / 2;
  const wheelSpoke1 = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.028, 0.03), rustyIronMat);
  const wheelSpoke2 = new THREE.Mesh(new THREE.BoxGeometry(0.028, 0.28, 0.03), rustyIronMat);
  pulleyWheel.add(wheelRim, wheelHub, wheelSpoke1, wheelSpoke2);
  dwGroup.add(pulleyWheel);

  // Main hoisting hemp rope descending from pulley to basket yoke
  const hoistRope = new THREE.Mesh(new THREE.CylinderGeometry(0.017, 0.017, 1.0, 8), ropeMat);
  hoistRope.position.set(0, 2.8, 0.46);
  dwGroup.add(hoistRope);

  // Cast-iron side counterweight rising as the basket descends!
  const counterweight = new THREE.Mesh(
    new THREE.CylinderGeometry(0.078, 0.088, 0.34, 12),
    rustyIronMat,
  );
  counterweight.position.set(0.42, 1.55, 0.22);
  dwGroup.add(counterweight);

  // Movable Wooden Dumbwaiter Basket (`cestello del montavivande`)
  const basketGroup = new THREE.Group();
  basketGroup.position.set(0, KITCHEN_DUMBWAITER_HIGH_Y, 0.48);

  // Sturdy walkable oak platform base (protrudes slightly forward once lowered so it reads as a clear step!)
  const basketBase = new THREE.Mesh(new THREE.BoxGeometry(1.14, 0.08, 0.94), butcherTopMat);
  basketBase.position.set(0, -0.04, 0.14);
  basketBase.castShadow = true;
  basketBase.receiveShadow = true;
  const basketBack = new THREE.Mesh(new THREE.BoxGeometry(1.12, 0.68, 0.06), oakMat);
  basketBack.position.set(0, 0.34, -0.30);
  const basketSideL = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.36, 0.84), oakMat);
  basketSideL.position.set(-0.54, 0.18, 0.08);
  const basketSideR = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.68, 0.84), oakMat);
  basketSideR.position.set(0.54, 0.34, 0.08);
  // Overhead forged iron suspension yoke bar
  const yokeBar = new THREE.Mesh(new THREE.BoxGeometry(1.14, 0.055, 0.06), rustyIronMat);
  yokeBar.position.set(0, 0.72, -0.02);
  const yokePostL = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.72, 0.05), rustyIronMat);
  yokePostL.position.set(-0.54, 0.36, -0.02);
  const yokePostR = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.72, 0.05), rustyIronMat);
  yokePostR.position.set(0.54, 0.36, -0.02);
  basketGroup.add(
    basketBase,
    basketBack,
    basketSideL,
    basketSideR,
    yokeBar,
    yokePostL,
    yokePostR,
  );
  dwGroup.add(basketGroup);
  group.add(dwGroup);

  // ============================================================================
  // 9. HIGH SERVICE EXIT WINDOW (`finestrella di servizio alta`) AT NORTH-EAST
  // ============================================================================
  const exitWinGroup = new THREE.Group();
  exitWinGroup.position.set(KITCHEN_EXIT_WINDOW_POS.x, KITCHEN_EXIT_WINDOW_Y, -hd + 0.04);

  // Deep sturdy walkable window sill (`topY = 2.08`)
  const exitSill = new THREE.Mesh(new THREE.BoxGeometry(1.36, 0.12, 0.96), stoneMat);
  exitSill.position.set(0, -0.06, 0.46);
  exitSill.castShadow = true;
  exitSill.receiveShadow = true;
  exitWinGroup.add(exitSill);

  // Carved window casing & moonlit night sky portal behind the twin sashes
  const exitFrameTop = new THREE.Mesh(new THREE.BoxGeometry(1.34, 0.12, 0.24), darkWalnutMat);
  exitFrameTop.position.set(0, 1.24, 0.10);
  const exitFrameL = new THREE.Mesh(new THREE.BoxGeometry(0.12, 1.24, 0.24), darkWalnutMat);
  exitFrameL.position.set(-0.61, 0.62, 0.10);
  const exitFrameR = new THREE.Mesh(new THREE.BoxGeometry(0.12, 1.24, 0.24), darkWalnutMat);
  exitFrameR.position.set(0.61, 0.62, 0.10);
  exitWinGroup.add(exitFrameTop, exitFrameL, exitFrameR);

  const nightPortalMat = new THREE.MeshBasicMaterial({ color: 0x192944 });
  const nightPortal = new THREE.Mesh(new THREE.PlaneGeometry(1.12, 1.18), nightPortalMat);
  nightPortal.position.set(0, 0.62, 0.03);
  exitWinGroup.add(nightPortal);

  // Twin hinged service window shutters/casements (swing wide open toward moonlit night when unlocked!)
  const exitGlassMat = new THREE.MeshStandardMaterial({
    color: 0xa4c8ea,
    roughness: 0.16,
    metalness: 0.1,
    transparent: true,
    opacity: 0.36,
  });
  const makeExitSash = (side: -1 | 1) => {
    const p = new THREE.Group();
    p.position.set(side * 0.54, 0.04, 0.14);
    const leafW = 0.54;
    const frame = new THREE.Mesh(new THREE.BoxGeometry(leafW, 1.14, 0.06), oakMat);
    frame.position.set(-side * (leafW / 2), 0.57, 0);
    const glass = new THREE.Mesh(new THREE.BoxGeometry(leafW - 0.10, 0.96, 0.08), exitGlassMat);
    glass.position.set(-side * (leafW / 2), 0.57, 0);
    p.add(frame, glass);
    exitWinGroup.add(p);
    return p;
  };
  const exitSashL = makeExitSash(-1);
  const exitSashR = makeExitSash(1);

  // Antique brass keyhole catch plate centered on the service window sill
  const exitLockMat = new THREE.MeshStandardMaterial({
    color: 0xd9aa52,
    roughness: 0.28,
    metalness: 0.88,
    emissive: 0x3b2608,
    emissiveIntensity: 0,
  });
  const exitLockPlate = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.12, 0.06), exitLockMat);
  exitLockPlate.position.set(0, 0.18, 0.20);
  exitWinGroup.add(exitLockPlate);

  // Luminous moonlight spill when exit window opens in 2022
  const exitMoonLight = new THREE.PointLight(0x9bcaff, 0.1, 7.5, 1.5);
  exitMoonLight.position.set(0, 0.72, 0.85);
  exitWinGroup.add(exitMoonLight);
  group.add(exitWinGroup);

  // ============================================================================
  // 10. WARM 1920 OVERHEAD KITCHEN LANTERN + 2022 COBWEBS
  // ============================================================================
  const kitchenWarmLight = new THREE.PointLight(0xffb866, 2.8, 12.0, 1.5);
  kitchenWarmLight.position.set(-0.6, 3.2, 0.8);
  group.add(kitchenWarmLight);

  const webCoords: Array<[number, number, number, number]> = [
    [-6.18, 3.45, -4.55, Math.PI / 4],
    [4.45, 3.45, -5.05, 0],
    [-6.18, 1.55, -1.65, Math.PI / 2],
  ];
  webCoords.forEach(([wx, wy, wz, ry]) => {
    const wMat = new THREE.MeshBasicMaterial({
      map: cobwebTex,
      transparent: true,
      opacity: 0,
      side: THREE.DoubleSide,
      depthWrite: false,
    });
    const web = new THREE.Mesh(new THREE.PlaneGeometry(1.15, 1.15), wMat);
    web.position.set(wx, wy, wz);
    web.rotation.y = ry;
    group.add(web);
    cobwebs.push(web);
  });

  // ============================================================================
  // ANIMATION & KINEMATIC STATE (Zero GC inside per-frame update!)
  // ============================================================================
  let latchOpenBlend = 0;
  let jar1T = 0;
  let jar2T = 0;
  let jar1Landed = false;
  let jar2Landed = false;
  let basketDescentT = 0;
  let descentStarted = false;
  let exitOpenBlend = 0;

  const nudgeCopperPots = (
    catX: number,
    catY: number,
    catZ: number,
    speed: number,
  ): boolean => {
    let hitAny = false;
    for (const p of copperPots) {
      if (p.cooldown > 0) continue;
      const d = Math.hypot(catX - p.worldX, catZ - p.worldZ);
      const dy = Math.abs(catY + 0.22 - p.worldY);
      if (d < 0.72 && dy < 0.65 && speed > 0.15) {
        const dir = catZ >= p.worldZ ? -1 : 1;
        p.angVel += dir * Math.min(4.6, 2.1 + speed * 0.75);
        p.cooldown = 0.48;
        hitAny = true;
      }
    }
    return hitAny;
  };

  const reset = () => {
    latchOpenBlend = 0;
    jar1T = 0;
    jar2T = 0;
    jar1Landed = false;
    jar2Landed = false;
    basketDescentT = 0;
    descentStarted = false;
    exitOpenBlend = 0;
    jar1Rig.group.position.copy(jar1Start);
    jar1Rig.group.rotation.set(0, 0, 0);
    jar2Rig.group.position.copy(jar2Start);
    jar2Rig.group.rotation.set(0, 0, 0);
    basketGroup.position.set(0, KITCHEN_DUMBWAITER_HIGH_Y, 0.48);
    pulleyWheel.rotation.z = 0;
    for (const p of copperPots) {
      p.angle = 0;
      p.angVel = 0;
      p.cooldown = 0;
      p.pivot.rotation.set(0, 0, 0);
    }
  };

  const update = (
    state: KitchenUpdateState,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    feedback: KitchenInteractionFeedback,
  ): KitchenUpdateResult => {
    const b = timelineBlend;
    const warmFactor = Math.max(0, 1 - b * 1.15);
    const moonPower = THREE.MathUtils.smoothstep(b, 0.12, 0.95);
    const is2022 = b >= 0.5;

    // 1. Floor, Walls, Copper Oxidation & Rusted Iron Crossfade
    floorMat.color.copy(FLOOR_KITCHEN_1920).lerp(FLOOR_KITCHEN_2022, b);
    floorMat.roughness = THREE.MathUtils.lerp(0.62, 0.84, b);
    wallMat.color.copy(WALL_KITCHEN_1920).lerp(WALL_KITCHEN_2022, b);
    copperMat.color.copy(COPPER_1920).lerp(COPPER_2022, b);
    copperMat.roughness = THREE.MathUtils.lerp(0.28, 0.74, b);
    copperMat.metalness = THREE.MathUtils.lerp(0.86, 0.42, b);
    rustyIronMat.color.copy(IRON_1920).lerp(IRON_RUST_2022, b);
    rustyIronMat.roughness = THREE.MathUtils.lerp(0.54, 0.88, b);
    dampFloorMat.opacity = moonPower * 0.28;

    // 2. Cast-iron stove firebox, light & rising kettle steam (1920 alive -> 2022 cold & silent)
    const flicker = 1 + Math.sin(elapsed * 7.8) * 0.08 + Math.sin(elapsed * 13.4) * 0.04;
    stoveLight.intensity = 4.4 * warmFactor * flicker;
    fireboxMat.emissiveIntensity = 2.2 * warmFactor * flicker;
    kitchenWarmLight.intensity = 2.8 * warmFactor;

    for (const s of steamWisps) {
      s.sprite.visible = warmFactor > 0.12;
      if (s.sprite.visible) {
        const t = (elapsed * 0.42 + s.phase) % 1;
        s.sprite.position.set(
          s.baseX + Math.sin(elapsed * 2.2 + s.phase * 6.2) * 0.07 * t,
          KITCHEN_STOVE_TOP_Y + 0.22 + t * 0.78,
          s.baseZ + Math.cos(elapsed * 1.9 + s.phase * 5.1) * 0.05 * t,
        );
        const sc = 0.14 + t * 0.34;
        s.sprite.scale.set(sc, sc, 1);
        (s.sprite.material as THREE.SpriteMaterial).opacity =
          Math.sin(t * Math.PI) * 0.32 * warmFactor;
      }
    }

    // 3. Soft Feathered Skylight Penumbra & Collapsed Beams over Main Door in 2056
    skylightShaftMat.opacity = moonPower * 0.09;
    skylightPoolMat.opacity = moonPower * 0.22;
    skylightLight.intensity = THREE.MathUtils.lerp(0.05, 4.0, moonPower);
    collapsedBeamsGroup.visible = is2022;

    // 4. Reactive Copper Pots damped pendulum swing
    for (const p of copperPots) {
      if (p.cooldown > 0) p.cooldown = Math.max(0, p.cooldown - dt);
      const accel = -26.0 * p.angle - 3.6 * p.angVel;
      p.angVel += accel * dt;
      p.angle += p.angVel * dt;
      p.pivot.rotation.z = p.angle * 0.72;
      p.pivot.rotation.x = p.angle * 0.38;
    }

    // 5. Window Latch, Casement Swing & Billowing White Curtain above Pantry
    latchOpenBlend = THREE.MathUtils.damp(
      latchOpenBlend,
      state.kitchenLatchOpened ? 1 : 0,
      7.5,
      dt,
    );
    const latchProximity = feedback.proximityTarget === 'kitchen_latch' ? 1 : 0;
    const latchPush = feedback.contactTarget === 'kitchen_latch' ? feedback.contactCharge : 0;
    latchMat.emissiveIntensity = latchProximity * (0.35 + Math.sin(elapsed * 5) * 0.12);
    latchPivot.position.z = latchOpenBlend * 0.18 + latchPush * 0.06;
    casementPivot.rotation.y = latchOpenBlend * 0.56 + (latchProximity > 0 && !state.kitchenLatchOpened ? Math.sin(elapsed * 5.2) * 0.015 : 0);
    winBackdropMat.color.setHex(is2022 ? 0x162742 : 0xe3c898);

    // White linen curtain flutters softly once the window latch is opened!
    curtainPanels.forEach((cp, idx) => {
      const draftAmp = state.kitchenLatchOpened ? (is2022 ? 0.28 : 0.22) : 0.02;
      const sway =
        Math.sin(elapsed * 3.1 + idx * 1.15) * draftAmp +
        Math.sin(elapsed * 5.7 + idx * 0.7) * draftAmp * 0.35;
      cp.rotation.z = state.kitchenLatchOpened ? 0.14 + sway : 0.02 + sway;
    });

    // 6. Pantry Iron Grate (Closed vs Collapsed onto Floor in 2022!) + Brass Key + Rain/Moss
    const grateCollapsed = is2022 && state.kitchenLatchOpened;
    if (grateCollapsed) {
      ironGratePivot.rotation.z = -Math.PI / 2 + 0.06;
      ironGratePivot.position.set(0.54, 0.05, 0.04);
      ironGratePivot.rotation.y = 0.14;
    } else {
      ironGratePivot.rotation.set(0, 0, 0);
      ironGratePivot.position.set(0.46, 0.04, 0);
    }
    dampAftermathGroup.visible = grateCollapsed;
    if (grateCollapsed) {
      for (const d of rainDrops) {
        const t = (elapsed * d.speed + d.phase) % 1;
        d.mesh.position.set(d.x, 1.92 - t * 1.88, d.z);
      }
    }

    // Brass key inside pantry (hidden once Nyx carries it in her mouth or unlocks exit window!)
    const showPantryKey = !state.hasKitchenKey && !state.doorUnlocked;
    pantryBrassKey.visible = showPantryKey;
    keyGlintLight.intensity = showPantryKey ? (is2022 ? 0.95 : 0.42) : 0;
    if (showPantryKey) {
      pantryBrassKey.rotation.z = 0.32 + Math.sin(elapsed * 2.6) * 0.05;
    }

    // 7. Two Heavy Preserves Jars + Dumbwaiter Pulley & Mid-Height Descent
    let jar1JustLanded = false;
    let jar2JustLanded = false;
    let dumbwaiterJustStartedDescent = false;

    const targetBasketY =
      state.kitchenJar1Dropped && state.kitchenJar2Dropped
        ? KITCHEN_DUMBWAITER_MID_Y
        : state.kitchenJar1Dropped
          ? KITCHEN_DUMBWAITER_HIGH_Y - 0.06
          : KITCHEN_DUMBWAITER_HIGH_Y;

    // Wait for Jar 2 to land inside basket before starting the pulley descent (or jump straight to mid in 2022!)
    if (state.kitchenJar1Dropped) {
      if (!jar1Landed) {
        jar1T = Math.min(1, jar1T + dt * 2.35);
        if (jar1T >= 1) {
          jar1Landed = true;
          jar1JustLanded = true;
        }
      }
    } else {
      jar1T = 0;
      jar1Landed = false;
    }

    if (state.kitchenJar2Dropped) {
      if (!jar2Landed) {
        jar2T = Math.min(1, jar2T + dt * 2.35);
        if (jar2T >= 1) {
          jar2Landed = true;
          jar2JustLanded = true;
        }
      }
    } else {
      jar2T = 0;
      jar2Landed = false;
    }

    if (state.kitchenJar1Dropped && state.kitchenJar2Dropped && (jar2Landed || is2022)) {
      if (!descentStarted) {
        descentStarted = true;
        if (!is2022) {
          dumbwaiterJustStartedDescent = true;
        }
      }
      basketDescentT = is2022 ? 1 : Math.min(1, basketDescentT + dt * 0.92);
    } else {
      descentStarted = false;
      basketDescentT = 0;
    }

    // Smooth easeInOutCubic descent from high shaft to mid-wall height!
    const smoothDescent =
      basketDescentT < 0.5
        ? 4 * basketDescentT * basketDescentT * basketDescentT
        : 1 - Math.pow(-2 * basketDescentT + 2, 3) / 2;
    const basketY =
      state.kitchenJar1Dropped && state.kitchenJar2Dropped
        ? THREE.MathUtils.lerp(KITCHEN_DUMBWAITER_HIGH_Y - 0.06, KITCHEN_DUMBWAITER_MID_Y, smoothDescent)
        : THREE.MathUtils.damp(basketGroup.position.y, targetBasketY, 7.5, dt);

    basketGroup.position.y = basketY;
    // Slight forward protrusion at mid-height so it visually reads as an unmistakable solid step!
    basketGroup.position.z = THREE.MathUtils.lerp(0.48, 0.58, smoothDescent);

    // Sync pulley wheel rotation, hoist rope stretch & rising iron counterweight
    const dropDist = KITCHEN_DUMBWAITER_HIGH_Y - basketY;
    pulleyWheel.rotation.z = -dropDist * 5.2;
    const ropeTop = 3.38;
    const ropeBot = basketY + 0.72;
    const ropeLen = Math.max(0.15, ropeTop - ropeBot);
    hoistRope.scale.y = ropeLen;
    hoistRope.position.y = ropeBot + ropeLen / 2;
    counterweight.position.y = 1.48 + dropDist * 1.45;

    // Position Jar 1 (either perched on shelf with subtle proximity wobble, arcing into basket, or resting inside basket!)
    const j1RestInBasketX = KITCHEN_DUMBWAITER_X - 0.28;
    const j1RestInBasketZ = -hd + 0.04 + basketGroup.position.z - 0.14;
    if (!state.kitchenJar1Dropped) {
      const wobble =
        feedback.proximityTarget === 'kitchen_jar_1' ? Math.sin(elapsed * 7.5) * 0.035 : 0;
      const push = feedback.contactTarget === 'kitchen_jar_1' ? feedback.contactCharge : 0;
      jar1Rig.group.position.set(jar1Start.x + push * 0.10, jar1Start.y, jar1Start.z);
      jar1Rig.group.rotation.set(0, 0, -push * 0.22 + wobble);
    } else if (!jar1Landed) {
      const t = jar1T;
      jar1Rig.group.position.set(
        THREE.MathUtils.lerp(jar1Start.x, j1RestInBasketX, t),
        THREE.MathUtils.lerp(jar1Start.y, basketY, t) + Math.sin(t * Math.PI) * 0.26,
        THREE.MathUtils.lerp(jar1Start.z, j1RestInBasketZ, t),
      );
      jar1Rig.group.rotation.set(0, 0, -Math.sin(t * Math.PI) * 0.55);
    } else {
      jar1Rig.group.position.set(j1RestInBasketX, basketY + 0.01, j1RestInBasketZ);
      jar1Rig.group.rotation.set(0, 0.2, 0);
    }

    // Position Jar 2
    const j2RestInBasketX = KITCHEN_DUMBWAITER_X + 0.28;
    const j2RestInBasketZ = -hd + 0.04 + basketGroup.position.z - 0.16;
    if (!state.kitchenJar2Dropped) {
      const wobble =
        feedback.proximityTarget === 'kitchen_jar_2' ? Math.sin(elapsed * 7.2 + 1) * 0.035 : 0;
      const push = feedback.contactTarget === 'kitchen_jar_2' ? feedback.contactCharge : 0;
      jar2Rig.group.position.set(jar2Start.x + push * 0.10, jar2Start.y, jar2Start.z);
      jar2Rig.group.rotation.set(0, 0, -push * 0.22 + wobble);
    } else if (!jar2Landed) {
      const t = jar2T;
      jar2Rig.group.position.set(
        THREE.MathUtils.lerp(jar2Start.x, j2RestInBasketX, t),
        THREE.MathUtils.lerp(jar2Start.y, basketY, t) + Math.sin(t * Math.PI) * 0.28,
        THREE.MathUtils.lerp(jar2Start.z, j2RestInBasketZ, t),
      );
      jar2Rig.group.rotation.set(0, 0, -Math.sin(t * Math.PI) * 0.58);
    } else {
      jar2Rig.group.position.set(j2RestInBasketX, basketY + 0.01, j2RestInBasketZ);
      jar2Rig.group.rotation.set(0, -0.3, 0);
    }

    // 8. High Service Exit Window Lock & Twin Casements Opening to Moonlit Night
    exitOpenBlend = THREE.MathUtils.damp(exitOpenBlend, state.doorUnlocked ? 1 : 0, 4.8, dt);
    exitSashL.rotation.y = exitOpenBlend * 1.55;
    exitSashR.rotation.y = -exitOpenBlend * 1.55;
    const exitProx = feedback.proximityTarget === 'kitchen_window_unlock' ? 1 : 0;
    exitLockMat.emissiveIntensity =
      !state.doorUnlocked && exitProx > 0 ? 0.5 + Math.sin(elapsed * 5.4) * 0.16 : 0;
    nightPortalMat.color.setHex(
      state.doorUnlocked ? 0x6ca4e2 : is2022 ? 0x1b3052 : 0x564638,
    );
    exitMoonLight.intensity = state.doorUnlocked
      ? 4.6 + Math.sin(elapsed * 2.2) * 0.3
      : is2022
        ? 0.85
        : 0.08;

    return {
      jar1JustLanded,
      jar2JustLanded,
      dumbwaiterJustStartedDescent,
      dumbwaiterDescended: smoothDescent >= 0.85,
    };
  };

  return {
    group,
    floorMat,
    wallMat,
    ageableMaterials,
    cobwebs,
    nudgeCopperPots,
    update,
    reset,
  };
}
