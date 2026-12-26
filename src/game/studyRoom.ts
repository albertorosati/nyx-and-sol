import * as THREE from 'three';
import { AgeableMaterialTarget } from './puzzleProps';
import { CatId, LadderStop, PuzzleInteractId, RoomBlueprint, Vec2, WallBox } from './types';

export const STUDY_WIDTH = 12.6;
export const STUDY_DEPTH = 10.4;
export const STUDY_BAY_TOP_Y = 2.04;
export const STUDY_BOOKCASE_Z = -4.55;
export const STUDY_RAIL_Z = -3.22;
export const STUDY_DESK_POS: Vec2 = { x: 0.2, z: 1.25 };
export const STUDY_DESK_TOP_Y = 0.74;
export const STUDY_DOOR_POS: Vec2 = { x: STUDY_WIDTH / 2 - 0.72, z: -1.65 };
export const STUDY_ROPE_POS: Vec2 = { x: -1.35, z: STUDY_RAIL_Z + 0.06 };
export const STUDY_STOOL_POS: Vec2 = { x: -4.82, z: -2.62 };

export const LADDER_STOP_X: Record<LadderStop, number> = {
  left: -3.36,
  center: 0.0,
  right: 3.36,
};

export interface StudyPlatformBox {
  x: number;
  z: number;
  w: number;
  d: number;
  topY: number;
}

export interface StudyColliderBox {
  x: number;
  z: number;
  w: number;
  d: number;
  maxY: number;
}

/** Walkable 3-step ladder platforms synced dynamically to whichever stop the ladder rests at */
export function getStudyLadderPlatforms(stop: LadderStop): StudyPlatformBox[] {
  const lx = LADDER_STOP_X[stop];
  return [
    { x: lx, z: -3.26, w: 1.08, d: 0.72, topY: 0.54 },
    { x: lx, z: -3.58, w: 1.08, d: 0.72, topY: 1.08 },
    { x: lx, z: -3.9, w: 1.08, d: 0.74, topY: 1.6 },
  ];
}

/** Walkable upper platforms of the 3 bookcase bays + Destra-Centro cornice + desk + chair + Sinistra footstool */
export function getStudyStaticPlatforms(): StudyPlatformBox[] {
  return [
    // Three bookcase bay tops (Sinistra, Centro, Destra)
    { x: LADDER_STOP_X.left, z: STUDY_BOOKCASE_Z, w: 2.68, d: 1.16, topY: STUDY_BAY_TOP_Y },
    { x: LADDER_STOP_X.center, z: STUDY_BOOKCASE_Z, w: 2.68, d: 1.16, topY: STUDY_BAY_TOP_Y },
    { x: LADDER_STOP_X.right, z: STUDY_BOOKCASE_Z, w: 2.68, d: 1.16, topY: STUDY_BAY_TOP_Y },
    // Continuous carved upper cornice ledge bridging Destra <-> Centro for agile feline leaps
    { x: 1.68, z: -4.16, w: 1.82, d: 0.74, topY: STUDY_BAY_TOP_Y },
    // Central wooden study desk & leather reading chair
    { x: STUDY_DESK_POS.x, z: STUDY_DESK_POS.z, w: 2.26, d: 1.18, topY: STUDY_DESK_TOP_Y },
    { x: 0.22, z: 2.26, w: 0.86, d: 0.82, topY: 0.46 },
    // Reading footstool tucked right below the left flank of Sinistra bay (both eras)
    { x: STUDY_STOOL_POS.x, z: STUDY_STOOL_POS.z, w: 0.92, d: 0.84, topY: 0.48 },
  ];
}

/** 2022-only moisture-warped sagging shelves protruding from Sinistra bay above the footstool (climbable ONLY by Nyx!) */
export function getStudySaggingPlatforms(catId: CatId): StudyPlatformBox[] {
  if (catId !== 'nyx') return [];
  return [
    { x: -4.52, z: -3.44, w: 0.98, d: 0.84, topY: 1.02 },
    { x: -4.22, z: -4.04, w: 0.98, d: 0.84, topY: 1.54 },
  ];
}

/** Solid furniture & bay-divider colliders for Room 2 (1920 folio stack blocks Destra-Centro cornice until 2022) */
export function getStudySolidColliders(catId: CatId): StudyColliderBox[] {
  const boxes: StudyColliderBox[] = [
    // Main bookcase lower hull below bayTopY
    { x: 0, z: STUDY_BOOKCASE_Z - 0.08, w: 10.4, d: 0.96, maxY: STUDY_BAY_TOP_Y - 0.16 },
    // Left walnut pilaster dividing Sinistra | Centro (solid forward in both eras so Sinistra uses the 2022 sagging shelves)
    { x: -1.68, z: STUDY_BOOKCASE_Z + 0.02, w: 0.46, d: 1.24, maxY: 4.1 },
    // Right walnut pilaster pushed back against North wall so the front cornice walkway at z = -4.16 is clear!
    { x: 1.68, z: -4.88, w: 0.44, d: 0.44, maxY: 4.1 },
    // Central wooden study desk lower hull
    { x: STUDY_DESK_POS.x, z: STUDY_DESK_POS.z, w: 2.18, d: 1.1, maxY: STUDY_DESK_TOP_Y - 0.16 },
  ];

  // In 1920, antique leather folio boxes neatly stacked on the cornice keep Sol from skipping the rope mechanism
  if (catId === 'sol') {
    boxes.push({ x: 1.68, z: -4.12, w: 0.72, d: 0.84, maxY: 3.1 });
  }
  return boxes;
}

export function createStudyBlueprint(): RoomBlueprint {
  const width = STUDY_WIDTH;
  const depth = STUDY_DEPTH;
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
    title: 'Lo Studio',
    width,
    depth,
    spawnSol: { x: -2.05, z: 2.55 },
    spawnNyx: { x: 2.35, z: 2.55 },
    doorPos: { ...STUDY_DOOR_POS },
    walls,
    // Unused Room 1 fields populated safely for shared RoomBlueprint interface compatibility
    bookshelfPos: { x: LADDER_STOP_X.left, z: STUDY_BOOKCASE_Z },
    bookshelfTopY: STUDY_BAY_TOP_Y,
    sideTablePos: { ...STUDY_DESK_POS },
    sideTableTopY: STUDY_DESK_TOP_Y,
    waterPuddlePos: { x: 0, z: 0 },
    chestPos: { ...STUDY_DESK_POS },
    chestTopY: STUDY_DESK_TOP_Y,
    woodenBoxLandPos: { x: 0, z: 0 },
    brassKeyPos: { x: 0, z: 0 },
    drawerLedges: [],
  };
}

/** Procedural Roman-numeral antique brass & ivory clock dial */
function createClockDialTexture(maxAnisotropy: number): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 512;
  const ctx = c.getContext('2d')!;

  const cx = 256;
  const cy = 256;
  const grad = ctx.createRadialGradient(cx, cy, 20, cx, cy, 240);
  grad.addColorStop(0, '#f4e7c8');
  grad.addColorStop(0.76, '#dfd0ab');
  grad.addColorStop(1, '#b8a074');
  ctx.fillStyle = grad;
  ctx.beginPath();
  ctx.arc(cx, cy, 246, 0, Math.PI * 2);
  ctx.fill();

  // Outer brass chapter ring
  ctx.strokeStyle = '#3c2916';
  ctx.lineWidth = 8;
  ctx.beginPath();
  ctx.arc(cx, cy, 224, 0, Math.PI * 2);
  ctx.stroke();

  ctx.lineWidth = 3;
  ctx.beginPath();
  ctx.arc(cx, cy, 168, 0, Math.PI * 2);
  ctx.stroke();

  // Minute ticks
  for (let i = 0; i < 60; i++) {
    const a = (i / 60) * Math.PI * 2 - Math.PI / 2;
    const isHour = i % 5 === 0;
    const r0 = isHour ? 206 : 214;
    const r1 = 222;
    ctx.strokeStyle = '#2b1c10';
    ctx.lineWidth = isHour ? 4.5 : 2;
    ctx.beginPath();
    ctx.moveTo(cx + Math.cos(a) * r0, cy + Math.sin(a) * r0);
    ctx.lineTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1);
    ctx.stroke();
  }

  // Roman numerals
  const romans = ['XII', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI'];
  ctx.fillStyle = '#24170d';
  ctx.font = 'bold 34px Georgia, serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  romans.forEach((txt, idx) => {
    const a = (idx / 12) * Math.PI * 2 - Math.PI / 2;
    const r = 191;
    ctx.save();
    ctx.translate(cx + Math.cos(a) * r, cy + Math.sin(a) * r);
    ctx.fillText(txt, 0, 0);
    ctx.restore();
  });

  // Inner filigree star
  ctx.strokeStyle = 'rgba(72, 48, 22, 0.35)';
  ctx.lineWidth = 2;
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2;
    ctx.beginPath();
    ctx.moveTo(cx, cy);
    ctx.lineTo(cx + Math.cos(a) * 125, cy + Math.sin(a) * 125);
    ctx.stroke();
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = maxAnisotropy;
  return tex;
}

/** Procedural antique open notebook parchment texture with ink clockwork sketches */
function createOpenNotebookTexture(maxAnisotropy: number): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 384;
  const ctx = c.getContext('2d')!;

  ctx.fillStyle = '#e7d8b8';
  ctx.fillRect(0, 0, 512, 384);

  // Subtle center spine crease shadow
  const spine = ctx.createLinearGradient(220, 0, 292, 0);
  spine.addColorStop(0, 'rgba(70, 48, 28, 0)');
  spine.addColorStop(0.5, 'rgba(55, 36, 18, 0.42)');
  spine.addColorStop(1, 'rgba(70, 48, 28, 0)');
  ctx.fillStyle = spine;
  ctx.fillRect(220, 0, 72, 384);

  // Handwritten ink notes on left page
  ctx.strokeStyle = 'rgba(42, 30, 22, 0.72)';
  ctx.lineWidth = 3;
  for (let row = 0; row < 11; row++) {
    const y = 44 + row * 28;
    const len = 145 + ((row * 37) % 45);
    ctx.beginPath();
    ctx.moveTo(34, y);
    ctx.bezierCurveTo(75, y - 3, 120, y + 3, 34 + len, y);
    ctx.stroke();
  }

  // Right page: sketched bookcase & circled red volume clue
  ctx.strokeStyle = 'rgba(48, 34, 24, 0.78)';
  ctx.lineWidth = 3.5;
  ctx.strokeRect(298, 62, 168, 128);
  for (let i = 0; i < 6; i++) {
    ctx.strokeRect(310 + i * 24, 96, 18, 86);
  }
  // Crimson highlight on the secret book in the sketch
  ctx.fillStyle = 'rgba(176, 36, 36, 0.85)';
  ctx.fillRect(382, 98, 16, 82);
  ctx.strokeStyle = 'rgba(76, 164, 245, 0.9)';
  ctx.lineWidth = 4;
  ctx.beginPath();
  ctx.arc(390, 140, 34, 0, Math.PI * 2);
  ctx.stroke();

  // Pendulum sketch underneath
  ctx.strokeStyle = 'rgba(42, 30, 22, 0.68)';
  ctx.lineWidth = 3;
  ctx.beginPath();
  ctx.moveTo(382, 224);
  ctx.lineTo(382, 314);
  ctx.stroke();
  ctx.beginPath();
  ctx.arc(382, 326, 18, 0, Math.PI * 2);
  ctx.stroke();

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = maxAnisotropy;
  return tex;
}

/** Procedural cracked glass pane overlay visible on the Study window in 2022 */
function createCrackedGlassTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 512;
  const ctx = c.getContext('2d')!;
  ctx.clearRect(0, 0, 512, 512);

  // Subtle frosty dust haze
  const haze = ctx.createRadialGradient(256, 256, 40, 256, 256, 280);
  haze.addColorStop(0, 'rgba(190, 218, 250, 0.08)');
  haze.addColorStop(1, 'rgba(145, 178, 220, 0.24)');
  ctx.fillStyle = haze;
  ctx.fillRect(0, 0, 512, 512);

  // Spiderweb glass crack originating upper-left
  const ox = 165;
  const oy = 175;
  ctx.strokeStyle = 'rgba(220, 240, 255, 0.78)';
  ctx.lineWidth = 2.4;
  const rays = [
    [0, 35],
    [120, 0],
    [350, 55],
    [490, 235],
    [390, 465],
    [195, 505],
    [35, 365],
  ];
  rays.forEach(([tx, ty]) => {
    ctx.beginPath();
    ctx.moveTo(ox, oy);
    const mx = (ox + tx) * 0.5 + ((tx - oy) % 25);
    const my = (oy + ty) * 0.5 - ((ty - ox) % 20);
    ctx.lineTo(mx, my);
    ctx.lineTo(tx, ty);
    ctx.stroke();
  });

  // Concentric stress fractures
  ctx.lineWidth = 1.6;
  ctx.strokeStyle = 'rgba(210, 234, 255, 0.52)';
  [48, 96, 152].forEach((r) => {
    ctx.beginPath();
    ctx.arc(ox, oy, r, 0.2, Math.PI * 1.65);
    ctx.stroke();
  });

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

export interface StudyRoomRig {
  group: THREE.Group;
  ageableMaterials: AgeableMaterialTarget[];
  deskLampLight: THREE.PointLight;
  sconceLights: THREE.PointLight[];
  moonLights: THREE.PointLight[];
  moonShaftMats: THREE.MeshBasicMaterial[];
  moonPoolMats: THREE.MeshBasicMaterial[];
  crackedGlassMat: THREE.MeshBasicMaterial;
  cobwebs: THREE.Mesh[];
  walnutMat: THREE.MeshStandardMaterial;
  pilasterMat: THREE.MeshStandardMaterial;
  emitRopeFiberBurst: (intensity?: number) => void;
  triggerNotebookEchoArc: () => void;
  triggerBookReleasePulse: () => void;
  triggerClockChimeGlow: () => void;
  update: (
    state: {
      ladderStop: LadderStop;
      ropeCut: boolean;
      notebookRead: boolean;
      redBookDropped: boolean;
      counterweightFreed: boolean;
      doorUnlocked: boolean;
    },
    timelineBlend: number,
    elapsed: number,
    dt: number,
    feedback?: {
      proximityTarget: PuzzleInteractId | null;
      contactTarget: PuzzleInteractId | null;
      contactCharge: number;
      ropeFray: number;
      ropeScratching: boolean;
    },
  ) => {
    redBookJustLanded: boolean;
    counterweightJustDropped: boolean;
  };
  reset: (initialStop?: LadderStop, ropeCut?: boolean) => void;
}

/**
 * Complete handcrafted 3D Study Room ("Stanza 2: Lo Studio") with:
 * - Cutaway Victorian Study diorama shell (with clean East exit doorway opening)
 * - Tall West cracked Victorian window + 2022 moonlight beams & cobwebs
 * - Grand 3-bay North library bookcase (Sinistra / Centro / Destra) + brass floor rail
 * - Recessed wall pendulum clock (pendola) above Centro bay + snagged 2022 brass counterweight
 * - Sliding wooden library ladder on brass wheels (rolls smoothly in 1920, rusted & jammed in 2022)
 * - Central mahogany study desk with glowing green-shaded brass banker's lamp
 * - 3-step spatial-temporal puzzle props: Moonlit Notebook (Sinistra), Highlighted Red Book (Destra),
 *   and Brass Counterweight (Centro)
 */
export function buildStudyRoomRig(
  maxAnisotropy: number,
  contactShadowTex: THREE.CanvasTexture,
  glowTex: THREE.CanvasTexture,
  moonPoolTex: THREE.CanvasTexture,
  cobwebTex: THREE.CanvasTexture,
): StudyRoomRig {
  const group = new THREE.Group();
  const hw = STUDY_WIDTH / 2;
  const hd = STUDY_DEPTH / 2;
  const wallH = 4.15;

  const ageableMaterials: AgeableMaterialTarget[] = [];
  const registerAgeable = (mat: THREE.MeshStandardMaterial) => {
    ageableMaterials.push({
      mat,
      baseColor: mat.color.clone(),
      baseRoughness: mat.roughness,
    });
    return mat;
  };

  // Core Victorian Study materials
  const walnutMat = new THREE.MeshStandardMaterial({
    color: 0x2c1a11,
    roughness: 0.6,
    metalness: 0.08,
  });
  const darkBaseMat = new THREE.MeshStandardMaterial({
    color: 0x120c09,
    roughness: 0.78,
    metalness: 0.06,
  });
  const pilasterMat = new THREE.MeshStandardMaterial({
    color: 0x3b2d24,
    roughness: 0.78,
    metalness: 0.08,
  });
  const warmOakMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0x4c2d1b,
      roughness: 0.56,
      metalness: 0.08,
    }),
  );
  const darkOakMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0x321c10,
      roughness: 0.64,
      metalness: 0.08,
    }),
  );
  const brassMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0xc59a47,
      roughness: 0.28,
      metalness: 0.88,
    }),
  );

  // 1. Diorama Base Plinth & Cutaway Curbs (splitting East curb cleanly around the East Exit Door!)
  const plinthSlab = new THREE.Mesh(
    new THREE.BoxGeometry(STUDY_WIDTH + 1.12, 0.56, STUDY_DEPTH + 1.12),
    darkBaseMat,
  );
  plinthSlab.position.set(0, -0.29, 0);
  plinthSlab.receiveShadow = true;
  group.add(plinthSlab);

  const plinthTrim = new THREE.Mesh(
    new THREE.BoxGeometry(STUDY_WIDTH + 1.24, 0.075, STUDY_DEPTH + 1.24),
    walnutMat,
  );
  plinthTrim.position.set(0, -0.04, 0);
  group.add(plinthTrim);

  // South low cutaway curb
  const southCurb = new THREE.Mesh(new THREE.BoxGeometry(STUDY_WIDTH + 0.65, 0.28, 0.34), walnutMat);
  southCurb.position.set(0, 0.14, hd + 0.17);
  southCurb.receiveShadow = true;
  const southCap = new THREE.Mesh(new THREE.BoxGeometry(STUDY_WIDTH + 0.72, 0.06, 0.4), pilasterMat);
  southCap.position.set(0, 0.3, hd + 0.17);
  group.add(southCurb, southCap);

  // East low cutaway curb split around the East Exit Door (door centered at z = -1.65, width ~2.5)
  const eastNorthLen = 2.4;
  const eastNorthZ = -hd + eastNorthLen / 2;
  const eastCurbN = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.28, eastNorthLen), walnutMat);
  eastCurbN.position.set(hw + 0.17, 0.14, eastNorthZ);
  const eastCapN = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.06, eastNorthLen + 0.04), pilasterMat);
  eastCapN.position.set(hw + 0.17, 0.3, eastNorthZ);

  const eastSouthStart = STUDY_DOOR_POS.z + 1.38; // -0.27
  const eastSouthLen = hd + 0.28 - eastSouthStart;
  const eastSouthZ = eastSouthStart + eastSouthLen / 2;
  const eastCurbS = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.28, eastSouthLen), walnutMat);
  eastCurbS.position.set(hw + 0.17, 0.14, eastSouthZ);
  const eastCapS = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.06, eastSouthLen + 0.06), pilasterMat);
  eastCapS.position.set(hw + 0.17, 0.3, eastSouthZ);
  group.add(eastCurbN, eastCapN, eastCurbS, eastCapS);

  // North & West wall crown cornices + dado wainscoting
  const northCornice = new THREE.Mesh(new THREE.BoxGeometry(STUDY_WIDTH + 0.5, 0.26, 0.3), walnutMat);
  northCornice.position.set(0, wallH - 0.13, -hd + 0.1);
  const westCornice = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.24, STUDY_DEPTH + 0.12), walnutMat);
  westCornice.position.set(-hw + 0.12, wallH - 0.12, 0);
  const westDado = new THREE.Mesh(new THREE.BoxGeometry(0.1, 1.05, STUDY_DEPTH - 0.3), walnutMat);
  westDado.position.set(-hw + 0.05, 0.525, 0);
  const westRail = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.08, STUDY_DEPTH - 0.24), walnutMat);
  westRail.position.set(-hw + 0.07, 1.08, 0);
  group.add(northCornice, westCornice, westDado, westRail);

  // Subtle antique brass perimeter floor inlay
  const inset = 1.05;
  const inlayMat = new THREE.MeshStandardMaterial({
    color: 0x6b4d28,
    roughness: 0.44,
    metalness: 0.68,
    polygonOffset: true,
    polygonOffsetFactor: -1,
  });
  [
    [0, hd - inset, STUDY_WIDTH - inset * 2, 0.06],
    [-hw + inset, 0, 0.06, STUDY_DEPTH - inset * 2],
    [hw - inset, 1.85, 0.06, 4.4],
  ].forEach(([sx, sz, sw, sd]) => {
    const strip = new THREE.Mesh(new THREE.PlaneGeometry(sw, sd), inlayMat);
    strip.rotation.x = -Math.PI / 2;
    strip.position.set(sx, 0.012, sz);
    group.add(strip);
  });

  // 2. Tall Cracked Victorian Study Window on the West Wall (z = 0.25)
  const winZ = 0.25;
  const winW = 2.35;
  const winH = 2.55;
  const winSillY = 1.12;
  const westWindowGroup = new THREE.Group();
  westWindowGroup.position.set(-hw + 0.06, 0, winZ);
  westWindowGroup.rotation.y = Math.PI / 2;

  const winFrameOuter = new THREE.Mesh(new THREE.BoxGeometry(winW + 0.34, winH + 0.32, 0.22), walnutMat);
  winFrameOuter.position.set(0, winSillY + winH / 2, -0.02);
  westWindowGroup.add(winFrameOuter);

  // Night-sky / warm-dusk window glass backing
  const skyPane1920 = new THREE.Color(0x523926);
  const skyPane2022 = new THREE.Color(0x162b4f);
  const skyPaneMat = new THREE.MeshStandardMaterial({
    color: skyPane1920.clone(),
    emissive: 0x3b2616,
    emissiveIntensity: 0.65,
    roughness: 0.25,
    metalness: 0.12,
  });
  const skyPane = new THREE.Mesh(new THREE.PlaneGeometry(winW, winH), skyPaneMat);
  skyPane.position.set(0, winSillY + winH / 2, 0.1);
  westWindowGroup.add(skyPane);

  // Cracked glass overlay (appears crisply in 2022!)
  const crackedGlassMat = new THREE.MeshBasicMaterial({
    map: createCrackedGlassTexture(),
    transparent: true,
    opacity: 0,
    depthWrite: false,
  });
  const crackedGlass = new THREE.Mesh(new THREE.PlaneGeometry(winW - 0.06, winH - 0.06), crackedGlassMat);
  crackedGlass.position.set(0, winSillY + winH / 2, 0.115);
  westWindowGroup.add(crackedGlass);

  // Mullion grid + deep window sill
  [-winW * 0.18, winW * 0.18].forEach((mx) => {
    const mullionV = new THREE.Mesh(new THREE.BoxGeometry(0.06, winH, 0.14), walnutMat);
    mullionV.position.set(mx, winSillY + winH / 2, 0.12);
    westWindowGroup.add(mullionV);
  });
  [winSillY + winH * 0.36, winSillY + winH * 0.7].forEach((my) => {
    const mullionH = new THREE.Mesh(new THREE.BoxGeometry(winW, 0.06, 0.14), walnutMat);
    mullionH.position.set(0, my, 0.12);
    westWindowGroup.add(mullionH);
  });
  const sillMesh = new THREE.Mesh(new THREE.BoxGeometry(winW + 0.44, 0.1, 0.34), walnutMat);
  sillMesh.position.set(0, winSillY - 0.04, 0.08);
  westWindowGroup.add(sillMesh);
  group.add(westWindowGroup);

  // Cool 2022 moonlight beams & pools pouring from the West cracked window + onto Sinistra notebook
  const moonLights: THREE.PointLight[] = [];
  const moonShaftMats: THREE.MeshBasicMaterial[] = [];
  const moonPoolMats: THREE.MeshBasicMaterial[] = [];

  const westMoonBounce = new THREE.PointLight(0x7eb8ff, 0.1, 14.0, 1.4);
  westMoonBounce.position.set(-hw + 1.8, 2.6, winZ);
  group.add(westMoonBounce);
  moonLights.push(westMoonBounce);

  const westShaftMat = new THREE.MeshBasicMaterial({
    map: moonPoolTex,
    color: 0x99ccff,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    side: THREE.DoubleSide,
    depthWrite: false,
  });
  const westShaft = new THREE.Mesh(new THREE.PlaneGeometry(winW * 0.96, 4.5), westShaftMat);
  westShaft.position.set(-hw + 1.85, 1.65, winZ);
  westShaft.rotation.order = 'YXZ';
  westShaft.rotation.y = Math.PI / 2;
  westShaft.rotation.x = -0.68;
  group.add(westShaft);
  moonShaftMats.push(westShaftMat);

  const westPoolMat = new THREE.MeshBasicMaterial({
    map: moonPoolTex,
    color: 0xaad4ff,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    polygonOffset: true,
    polygonOffsetFactor: -1,
  });
  const westPool = new THREE.Mesh(new THREE.PlaneGeometry(3.2, 2.7), westPoolMat);
  westPool.rotation.x = -Math.PI / 2;
  westPool.position.set(-hw + 2.75, 0.022, winZ);
  group.add(westPool);
  moonPoolMats.push(westPoolMat);

  // Dedicated subtle moonlight spotlight kissing the Sinistra open notebook in 2022
  const notebookMoonLight = new THREE.PointLight(0x88c8ff, 0.05, 5.2, 1.6);
  notebookMoonLight.position.set(LADDER_STOP_X.left, STUDY_BAY_TOP_Y + 0.95, STUDY_BOOKCASE_Z + 0.45);
  group.add(notebookMoonLight);
  moonLights.push(notebookMoonLight);

  // 3. Grand 3-Bay Library Bookcase along the North Wall (Sinistra / Centro / Destra)
  const bookcaseGroup = new THREE.Group();
  const bcZ = STUDY_BOOKCASE_Z;
  const bcD = 1.06;
  const bcW = 10.45;

  // Solid mahogany backing panel
  const bcBack = new THREE.Mesh(new THREE.BoxGeometry(bcW, STUDY_BAY_TOP_Y + 0.02, 0.14), darkOakMat);
  bcBack.position.set(0, STUDY_BAY_TOP_Y / 2, bcZ - bcD / 2 + 0.07);
  bcBack.receiveShadow = true;
  bookcaseGroup.add(bcBack);

  // Plinth base & continuous top shelf molding cap (at exact STUDY_BAY_TOP_Y = 2.04!)
  const bcPlinth = new THREE.Mesh(new THREE.BoxGeometry(bcW + 0.16, 0.16, bcD + 0.1), darkOakMat);
  bcPlinth.position.set(0, 0.08, bcZ);
  bcPlinth.receiveShadow = true;
  bcPlinth.castShadow = true;
  bookcaseGroup.add(bcPlinth);

  const bcTopShelf = new THREE.Mesh(new THREE.BoxGeometry(bcW + 0.22, 0.09, bcD + 0.16), warmOakMat);
  bcTopShelf.position.set(0, STUDY_BAY_TOP_Y - 0.045, bcZ + 0.02);
  bcTopShelf.receiveShadow = true;
  bcTopShelf.castShadow = true;
  bookcaseGroup.add(bcTopShelf);

  // 3 interior horizontal book shelves across all 3 bays
  [0.54, 1.04, 1.52].forEach((sy) => {
    const shelf = new THREE.Mesh(new THREE.BoxGeometry(bcW - 0.12, 0.055, bcD - 0.08), warmOakMat);
    shelf.position.set(0, sy, bcZ);
    shelf.receiveShadow = true;
    shelf.castShadow = true;
    bookcaseGroup.add(shelf);
  });

  // 4 Grand Carved Walnut Columns/Pilasters framing Sinistra | Centro | Destra bays
  // Right inner pilaster (+1.68) sits recessed near the wall so the front cornice walkway stays clear for Nyx!
  [-5.04, -1.68, 1.68, 5.04].forEach((px, idx) => {
    const isOuter = idx === 0 || idx === 3;
    const isRightInner = idx === 2;
    const colH = isOuter ? 3.85 : 3.72;
    const colD = isRightInner ? 0.44 : bcD + 0.18;
    const colZ = isRightInner ? -4.88 : bcZ + 0.04;
    const col = new THREE.Mesh(new THREE.BoxGeometry(0.42, colH, colD), darkOakMat);
    col.position.set(px, colH / 2, colZ);
    col.castShadow = true;
    col.receiveShadow = true;
    bookcaseGroup.add(col);

    // Sculpted brass accent bands & carved capitals on each pilaster
    const cap = new THREE.Mesh(new THREE.BoxGeometry(0.52, 0.16, colD + 0.08), warmOakMat);
    cap.position.set(px, STUDY_BAY_TOP_Y + 0.02, colZ + 0.01);
    bookcaseGroup.add(cap);

    const brassTrim = new THREE.Mesh(new THREE.BoxGeometry(0.46, 0.04, colD + 0.04), brassMat);
    brassTrim.position.set(px, STUDY_BAY_TOP_Y - 0.12, colZ + 0.01);
    bookcaseGroup.add(brassTrim);

    // Subtle upper arch molding above Sinistra and Destra bays
    if (!isOuter) {
      const finial = new THREE.Mesh(new THREE.SphereGeometry(0.11, 10, 8), brassMat);
      finial.position.set(px, colH + 0.08, isRightInner ? colZ + 0.1 : bcZ + 0.25);
      bookcaseGroup.add(finial);
    }
  });

  // Continuous carved walnut upper cornice ledge bridging Destra <-> Centro (walkable walkway for Nyx in 2022!)
  const corniceLedge = new THREE.Mesh(new THREE.BoxGeometry(1.92, 0.11, 0.72), warmOakMat);
  corniceLedge.position.set(1.68, STUDY_BAY_TOP_Y - 0.055, -4.16);
  corniceLedge.castShadow = true;
  corniceLedge.receiveShadow = true;
  bookcaseGroup.add(corniceLedge);

  const corniceLip = new THREE.Mesh(new THREE.BoxGeometry(1.96, 0.045, 0.08), brassMat);
  corniceLip.position.set(1.68, STUDY_BAY_TOP_Y - 0.022, -3.81);
  bookcaseGroup.add(corniceLip);

  [1.06, 1.68, 2.3].forEach((cx) => {
    const corbel = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.24, 0.42), darkOakMat);
    corbel.position.set(cx, STUDY_BAY_TOP_Y - 0.2, -4.24);
    corbel.castShadow = true;
    bookcaseGroup.add(corbel);
  });

  // 1920-only neat stack of antique leather folio boxes resting on the cornice bridge (gone/collapsed by 2022)
  const corniceBlockerGroup = new THREE.Group();
  corniceBlockerGroup.position.set(1.68, STUDY_BAY_TOP_Y, -4.12);
  const folioMat1 = new THREE.MeshStandardMaterial({ color: 0x5c241b, roughness: 0.66 });
  const folioMat2 = new THREE.MeshStandardMaterial({ color: 0x26402f, roughness: 0.7 });
  const folio1 = new THREE.Mesh(new THREE.BoxGeometry(0.58, 0.26, 0.56), folioMat1);
  folio1.position.y = 0.13;
  folio1.castShadow = true;
  const folio2 = new THREE.Mesh(new THREE.BoxGeometry(0.48, 0.22, 0.48), folioMat2);
  folio2.position.set(0.02, 0.37, -0.02);
  folio2.rotation.y = 0.16;
  folio2.castShadow = true;
  const folio3 = new THREE.Mesh(new THREE.BoxGeometry(0.36, 0.18, 0.38), folioMat1);
  folio3.position.set(-0.02, 0.57, 0.01);
  folio3.rotation.y = -0.22;
  folio3.castShadow = true;
  const folioClasp = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.04, 0.58), brassMat);
  folioClasp.position.set(0, 0.13, 0);
  corniceBlockerGroup.add(folio1, folio2, folio3, folioClasp);
  bookcaseGroup.add(corniceBlockerGroup);

  // 2022-only 2 Moisture-Warped Protruding Shelves + Tilted Antique Book Stacks on Left Flank of Sinistra
  // Forms a natural climbable cat parkour directly above the reading footstool!
  const saggingShelvesGroup = new THREE.Group();
  const dampWoodMat = new THREE.MeshStandardMaterial({
    color: 0x3b3532,
    roughness: 0.9,
    metalness: 0.04,
  });
  const saggingSpecs = [
    { x: -4.52, z: -3.44, topY: 1.02, tiltZ: 0.055, bookCol: 0x542b24 },
    { x: -4.22, z: -4.04, topY: 1.54, tiltZ: -0.045, bookCol: 0x283c32 },
  ];
  saggingSpecs.forEach((sp, idx) => {
    const sg = new THREE.Group();
    sg.position.set(sp.x, sp.topY, sp.z);

    // Protruding warped wooden plank anchored into the bookcase left flank
    const plank = new THREE.Mesh(new THREE.BoxGeometry(0.92, 0.075, 0.78), dampWoodMat);
    plank.position.set(0, -0.042, 0);
    plank.rotation.z = sp.tiltZ;
    plank.castShadow = true;
    plank.receiveShadow = true;
    sg.add(plank);

    // Heavy wooden shelf bracket underside
    const brace = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.22, 0.54), darkOakMat);
    brace.position.set(0.28, -0.17, -0.04);
    sg.add(brace);

    // Stacked flat leather volumes stabilizing the protruding shelf top
    const volMat1 = new THREE.MeshStandardMaterial({ color: sp.bookCol, roughness: 0.84 });
    const volMat2 = new THREE.MeshStandardMaterial({ color: 0x4c3a2a, roughness: 0.86 });
    const volA = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.07, 0.44), volMat1);
    volA.position.set(-0.1, -0.035, 0.06);
    volA.rotation.y = idx === 0 ? 0.14 : -0.18;
    volA.castShadow = true;
    volA.receiveShadow = true;
    const volB = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.055, 0.34), volMat2);
    volB.position.set(0.18, -0.028, -0.12);
    volB.rotation.y = idx === 0 ? -0.22 : 0.12;
    volB.castShadow = true;
    sg.add(volA, volB);

    saggingShelvesGroup.add(sg);
  });
  saggingShelvesGroup.visible = false;
  bookcaseGroup.add(saggingShelvesGroup);

  // Warm upper wall wainscoting behind Sinistra & Destra bay tops
  [LADDER_STOP_X.left, LADDER_STOP_X.right].forEach((bx) => {
    const backPanel = new THREE.Mesh(new THREE.BoxGeometry(2.94, 1.75, 0.14), walnutMat);
    backPanel.position.set(bx, STUDY_BAY_TOP_Y + 0.88, -hd + 0.08);
    backPanel.receiveShadow = true;
    bookcaseGroup.add(backPanel);

    const archTrim = new THREE.Mesh(
      new THREE.TorusGeometry(1.18, 0.055, 8, 22, Math.PI),
      warmOakMat,
    );
    archTrim.position.set(bx, STUDY_BAY_TOP_Y + 0.52, -hd + 0.16);
    bookcaseGroup.add(archTrim);
  });

  // Rich instanced leather-bound Victorian books filling all 3 bays x 4 shelf rows!
  const bookGeo = new THREE.BoxGeometry(0.085, 0.34, 0.32);
  const bookMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0xffffff,
      roughness: 0.72,
      metalness: 0.06,
    }),
  );
  const bookPalette = [
    new THREE.Color(0x5b201c), // burgundy leather
    new THREE.Color(0x213b2c), // forest emerald
    new THREE.Color(0x23324a), // midnight navy
    new THREE.Color(0x6b4724), // saddle tan
    new THREE.Color(0x47281e), // dark chestnut
    new THREE.Color(0x7c5a2c), // ochre buckram
  ];
  const shelfRows = [0.16, 0.57, 1.07, 1.55];
  const bayCenters = [LADDER_STOP_X.left, LADDER_STOP_X.center, LADDER_STOP_X.right];
  const bookTransforms: { x: number; y: number; z: number; sx: number; sy: number; rz: number; color: THREE.Color }[] = [];

  let seed = 17;
  const nextRand = () => {
    seed = (seed * 16807) % 2147483647;
    return (seed - 1) / 2147483646;
  };

  for (const bx of bayCenters) {
    for (const sy of shelfRows) {
      let curX = bx - 1.32;
      while (curX < bx + 1.24) {
        const gap = nextRand() < 0.12 ? 0.16 : 0;
        curX += gap;
        if (curX >= bx + 1.22) break;
        const thickness = 0.78 + nextRand() * 0.55;
        const heightScale = 0.74 + nextRand() * 0.32;
        const tilt = nextRand() < 0.08 ? (nextRand() - 0.5) * 0.22 : 0;
        const c = bookPalette[Math.floor(nextRand() * bookPalette.length)];
        bookTransforms.push({
          x: curX + thickness * 0.045,
          y: sy + (0.34 * heightScale) / 2,
          z: bcZ + 0.18 + (nextRand() - 0.5) * 0.05,
          sx: thickness,
          sy: heightScale,
          rz: tilt,
          color: c,
        });
        curX += thickness * 0.095 + 0.008;
      }
    }
  }

  const bookInstanced = new THREE.InstancedMesh(bookGeo, bookMat, bookTransforms.length);
  bookInstanced.castShadow = true;
  bookInstanced.receiveShadow = true;
  const dummy = new THREE.Object3D();
  bookTransforms.forEach((b, i) => {
    dummy.position.set(b.x, b.y, b.z);
    dummy.rotation.set(0, 0, b.rz);
    dummy.scale.set(b.sx, b.sy, 1);
    dummy.updateMatrix();
    bookInstanced.setMatrixAt(i, dummy.matrix);
    bookInstanced.setColorAt(i, b.color);
  });
  bookInstanced.instanceMatrix.needsUpdate = true;
  if (bookInstanced.instanceColor) bookInstanced.instanceColor.needsUpdate = true;
  bookInstanced.computeBoundingSphere();
  bookcaseGroup.add(bookInstanced);

  // 4. Continuous Gleaming Brass Floor Rail & Upper Guide Rod + 3 Brass Stop Medallions
  const railLength = 9.4;
  const floorRailMat = new THREE.MeshStandardMaterial({
    color: 0xd4a64c,
    roughness: 0.24,
    metalness: 0.9,
  });
  const floorRail = new THREE.Mesh(
    new THREE.CylinderGeometry(0.032, 0.032, railLength, 12),
    floorRailMat,
  );
  floorRail.rotation.z = Math.PI / 2;
  floorRail.position.set(0, 0.036, STUDY_RAIL_Z);
  floorRail.receiveShadow = true;
  bookcaseGroup.add(floorRail);

  const railBed = new THREE.Mesh(new THREE.BoxGeometry(railLength + 0.2, 0.022, 0.14), darkOakMat);
  railBed.position.set(0, 0.011, STUDY_RAIL_Z);
  bookcaseGroup.add(railBed);

  // Upper brass ladder guide rod across the face of the bookcase
  const upperRail = new THREE.Mesh(
    new THREE.CylinderGeometry(0.026, 0.026, railLength, 12),
    floorRailMat,
  );
  upperRail.rotation.z = Math.PI / 2;
  upperRail.position.set(0, 1.94, bcZ + bcD / 2 + 0.11);
  bookcaseGroup.add(upperRail);

  // Brass rail end caps & 3 subtle stop markers at Sinistra / Centro / Destra
  [-railLength / 2, railLength / 2].forEach((ex) => {
    const cap = new THREE.Mesh(new THREE.SphereGeometry(0.055, 10, 8), floorRailMat);
    cap.position.set(ex, 0.045, STUDY_RAIL_Z);
    const upCap = new THREE.Mesh(new THREE.SphereGeometry(0.048, 10, 8), floorRailMat);
    upCap.position.set(ex, 1.94, bcZ + bcD / 2 + 0.11);
    bookcaseGroup.add(cap, upCap);
  });

  bayCenters.forEach((bx) => {
    const stopDisc = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.12, 0.016, 16), brassMat);
    stopDisc.position.set(bx, 0.014, STUDY_RAIL_Z + 0.2);
    bookcaseGroup.add(stopDisc);
  });

  // 4B. Realistic Gravity Counterweight Pulley at Right End (+4.92) + Taut Hemp Tether Rope at Left Base of Centro
  const pulleyX = 4.92;
  const pulleyZ = bcZ + bcD / 2 + 0.11; // -3.91
  const pulleyY = 1.94;
  const pulleyGroup = new THREE.Group();

  const pulleyBracket = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.16, 0.24), darkOakMat);
  pulleyBracket.position.set(pulleyX - 0.06, pulleyY + 0.04, pulleyZ);
  pulleyBracket.castShadow = true;
  pulleyGroup.add(pulleyBracket);

  const pulleySheave = new THREE.Group();
  pulleySheave.position.set(pulleyX + 0.04, pulleyY, pulleyZ);
  const sheaveWheel = new THREE.Mesh(new THREE.CylinderGeometry(0.125, 0.125, 0.045, 20), brassMat);
  sheaveWheel.rotation.x = Math.PI / 2;
  const sheaveRim = new THREE.Mesh(new THREE.TorusGeometry(0.125, 0.018, 8, 20), brassMat);
  const sheaveSpoke = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.025, 0.052), darkOakMat);
  pulleySheave.add(sheaveWheel, sheaveRim, sheaveSpoke);
  pulleyGroup.add(pulleySheave);

  const cableMat = new THREE.MeshStandardMaterial({
    color: 0x8f7754,
    roughness: 0.78,
    metalness: 0.18,
  });
  // Horizontal cable connecting ladder's right upper hook to the right pulley wheel
  const horizCable = new THREE.Mesh(new THREE.CylinderGeometry(0.013, 0.013, 1.0, 8), cableMat);
  horizCable.rotation.z = Math.PI / 2;
  horizCable.position.set(pulleyX - 0.5, pulleyY + 0.08, pulleyZ);
  pulleyGroup.add(horizCable);

  // Vertical cable dropping from pulley wheel to the heavy hanging brass counterweight
  const vertCable = new THREE.Mesh(new THREE.CylinderGeometry(0.013, 0.013, 1.0, 8), cableMat);
  vertCable.position.set(pulleyX + 0.15, 1.4, pulleyZ);
  pulleyGroup.add(vertCable);

  // Heavy cylindrical brass pulley counterweight (pulls ladder from Centro -> Destra via gravity!)
  const pulleyWeightGroup = new THREE.Group();
  pulleyWeightGroup.position.set(pulleyX + 0.15, 1.66, pulleyZ);
  const pwBody = new THREE.Mesh(new THREE.CylinderGeometry(0.135, 0.145, 0.44, 18), brassMat);
  pwBody.castShadow = true;
  pwBody.receiveShadow = true;
  const pwCap = new THREE.Mesh(new THREE.CylinderGeometry(0.09, 0.135, 0.08, 16), brassMat);
  pwCap.position.y = 0.26;
  const pwEye = new THREE.Mesh(new THREE.TorusGeometry(0.042, 0.012, 8, 14), brassMat);
  pwEye.position.y = 0.33;
  const pwBand = new THREE.Mesh(new THREE.CylinderGeometry(0.149, 0.149, 0.055, 18), darkOakMat);
  pulleyWeightGroup.add(pwBody, pwCap, pwEye, pwBand);
  pulleyGroup.add(pulleyWeightGroup);
  bookcaseGroup.add(pulleyGroup);

  // Taut Hemp Tether Rope tied to a low brass floor cleat at STUDY_ROPE_POS (-1.35, -3.16)
  const ropeGroup = new THREE.Group();
  const cleatBase = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.13, 0.06, 14), brassMat);
  cleatBase.position.set(STUDY_ROPE_POS.x, 0.03, STUDY_ROPE_POS.z);
  const cleatPost = new THREE.Mesh(new THREE.CylinderGeometry(0.036, 0.044, 0.24, 10), brassMat);
  cleatPost.position.set(STUDY_ROPE_POS.x, 0.15, STUDY_ROPE_POS.z);
  cleatPost.castShadow = true;
  const cleatRing = new THREE.Mesh(new THREE.TorusGeometry(0.068, 0.018, 8, 16), brassMat);
  cleatRing.position.set(STUDY_ROPE_POS.x + 0.04, 0.24, STUDY_ROPE_POS.z);
  cleatRing.rotation.y = Math.PI / 2;
  ropeGroup.add(cleatBase, cleatPost, cleatRing);

  const hempMat = new THREE.MeshStandardMaterial({
    color: 0xc29e65,
    roughness: 0.92,
    metalness: 0.02,
    emissive: 0x7c541c,
    emissiveIntensity: 0.06,
  });
  const ropeAnchorA = new THREE.Vector3(STUDY_ROPE_POS.x + 0.05, 0.24, STUDY_ROPE_POS.z);
  const ropeAnchorB = new THREE.Vector3(-0.46, 0.24, STUDY_RAIL_Z);
  const ropeMid = ropeAnchorA.clone().lerp(ropeAnchorB, 0.5);
  const ropeSpanLen = ropeAnchorA.distanceTo(ropeAnchorB);
  const ropeYaw = Math.atan2(ropeAnchorB.z - ropeAnchorA.z, ropeAnchorB.x - ropeAnchorA.x);

  const tautRopeHolder = new THREE.Group();
  tautRopeHolder.position.copy(ropeMid);
  tautRopeHolder.rotation.y = -ropeYaw;

  const tautRopeMesh = new THREE.Mesh(
    new THREE.CylinderGeometry(0.028, 0.028, ropeSpanLen, 10),
    hempMat,
  );
  tautRopeMesh.rotation.z = Math.PI / 2;
  tautRopeMesh.castShadow = true;
  tautRopeHolder.add(tautRopeMesh);

  // Knot wrapping the brass cleat & ladder carriage
  const knotA = new THREE.Mesh(new THREE.SphereGeometry(0.044, 8, 8), hempMat);
  knotA.position.set(-ropeSpanLen / 2 + 0.03, 0, 0);
  const knotB = new THREE.Mesh(new THREE.SphereGeometry(0.044, 8, 8), hempMat);
  knotB.position.set(ropeSpanLen / 2 - 0.03, 0, 0);
  tautRopeHolder.add(knotA, knotB);

  // Bristling frayed hemp strands that fan outward progressively as Sol scratches the rope!
  const frayTufts: THREE.Mesh[] = [];
  for (let i = 0; i < 10; i++) {
    const strand = new THREE.Mesh(new THREE.ConeGeometry(0.011, 0.14, 5), hempMat);
    const angle = (i / 10) * Math.PI * 2;
    const xOff = ((i % 3) - 1) * 0.06;
    strand.position.set(xOff, Math.sin(angle) * 0.025, Math.cos(angle) * 0.025);
    strand.rotation.set(Math.cos(angle) * 1.05, 0, -Math.sin(angle) * 1.05 + (i % 2 === 0 ? 0.35 : -0.35));
    strand.scale.setScalar(0.001);
    tautRopeHolder.add(strand);
    frayTufts.push(strand);
  }

  // Subtle warm edge-glint sprite visible ONLY when Sol approaches the taut rope (world-only cue!)
  const ropeGlintMat = new THREE.SpriteMaterial({
    map: glowTex,
    color: 0xffd58a,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });
  const ropeGlint = new THREE.Sprite(ropeGlintMat);
  ropeGlint.position.set(0, 0.05, 0);
  ropeGlint.scale.set(0.68, 0.36, 1);
  tautRopeHolder.add(ropeGlint);
  ropeGroup.add(tautRopeHolder);

  // Snapped slack rope stubs resting on the floor once ropeCut === true
  const snappedStubA = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.014, 0.36, 8), hempMat);
  snappedStubA.position.set(STUDY_ROPE_POS.x + 0.14, 0.05, STUDY_ROPE_POS.z + 0.12);
  snappedStubA.rotation.set(0.45, 0.3, 1.38);
  snappedStubA.visible = false;
  ropeGroup.add(snappedStubA);

  // Pool of flying hemp fiber particles spawned on every claw scratch stroke!
  interface RopeFiberParticle {
    mesh: THREE.Mesh;
    vx: number;
    vy: number;
    vz: number;
    age: number;
    maxAge: number;
  }
  const fiberGeo = new THREE.BoxGeometry(0.065, 0.012, 0.012);
  const fiberParticles: RopeFiberParticle[] = [];
  const emitRopeFiberBurst = (intensity = 1) => {
    const count = Math.round(5 + intensity * 4);
    for (let i = 0; i < count; i++) {
      const mat = new THREE.MeshBasicMaterial({
        color: i % 2 === 0 ? 0xd8b475 : 0xf0d6a2,
        transparent: true,
        opacity: 0.95,
      });
      const m = new THREE.Mesh(fiberGeo, mat);
      m.position.set(
        ropeMid.x + (Math.random() - 0.5) * 0.18,
        ropeMid.y + (Math.random() - 0.5) * 0.06,
        ropeMid.z + (Math.random() - 0.5) * 0.08,
      );
      m.rotation.set(Math.random() * Math.PI, Math.random() * Math.PI, Math.random() * Math.PI);
      ropeGroup.add(m);
      const a = Math.random() * Math.PI * 2;
      const spd = 0.7 + Math.random() * 1.15 * intensity;
      fiberParticles.push({
        mesh: m,
        vx: Math.cos(a) * spd,
        vy: 0.9 + Math.random() * 1.25 * intensity,
        vz: Math.sin(a) * spd + 0.35,
        age: 0,
        maxAge: 0.42 + Math.random() * 0.24,
      });
    }
  };

  bookcaseGroup.add(ropeGroup);

  group.add(bookcaseGroup);

  // 5. Recessed Grand Wall Pendulum Clock ("Pendola") above Centro Bay + Brass Counterweight
  const clockGroup = new THREE.Group();
  clockGroup.position.set(LADDER_STOP_X.center, STUDY_BAY_TOP_Y, -hd + 0.22);

  // Sculpted dark walnut clock casing recessed above Centro bay
  const clockBody = new THREE.Mesh(new THREE.BoxGeometry(1.56, 1.72, 0.34), darkOakMat);
  clockBody.position.set(0, 0.9, 0.02);
  clockBody.castShadow = true;
  clockBody.receiveShadow = true;
  clockGroup.add(clockBody);

  const clockCrown = new THREE.Mesh(new THREE.BoxGeometry(1.82, 0.2, 0.44), warmOakMat);
  clockCrown.position.set(0, 1.82, 0.06);
  clockCrown.castShadow = true;
  clockGroup.add(clockCrown);

  const clockArch = new THREE.Mesh(new THREE.TorusGeometry(0.68, 0.09, 10, 24, Math.PI), warmOakMat);
  clockArch.position.set(0, 1.76, 0.12);
  clockGroup.add(clockArch);

  // Clock dial & brass bezel
  const dialTex = createClockDialTexture(maxAnisotropy);
  const dialMat = new THREE.MeshStandardMaterial({
    map: dialTex,
    roughness: 0.42,
    metalness: 0.08,
    emissive: 0xffe2a4,
    emissiveIntensity: 0.06,
  });
  const dialMesh = new THREE.Mesh(new THREE.CircleGeometry(0.46, 32), dialMat);
  dialMesh.position.set(0, 1.24, 0.21);
  clockGroup.add(dialMesh);

  const dialBezel = new THREE.Mesh(new THREE.TorusGeometry(0.47, 0.045, 10, 32), brassMat);
  dialBezel.position.set(0, 1.24, 0.21);
  clockGroup.add(dialBezel);

  // Clock hands
  const handMat = new THREE.MeshStandardMaterial({ color: 0x16110d, roughness: 0.4, metalness: 0.65 });
  const hourPivot = new THREE.Group();
  hourPivot.position.set(0, 1.24, 0.23);
  const hourHand = new THREE.Mesh(new THREE.BoxGeometry(0.032, 0.25, 0.015), handMat);
  hourHand.position.y = 0.1;
  hourPivot.add(hourHand);
  clockGroup.add(hourPivot);

  const minPivot = new THREE.Group();
  minPivot.position.set(0, 1.24, 0.24);
  const minHand = new THREE.Mesh(new THREE.BoxGeometry(0.022, 0.36, 0.015), handMat);
  minHand.position.y = 0.14;
  minPivot.add(minHand);
  clockGroup.add(minPivot);

  // Recessed pendulum window & swinging brass pendulum bob
  const pendWell = new THREE.Mesh(
    new THREE.BoxGeometry(0.62, 0.68, 0.12),
    new THREE.MeshStandardMaterial({ color: 0x110b08, roughness: 0.94 }),
  );
  pendWell.position.set(0, 0.42, 0.15);
  clockGroup.add(pendWell);

  const pendulumPivot = new THREE.Group();
  pendulumPivot.position.set(0, 0.74, 0.2);
  const pendRod = new THREE.Mesh(new THREE.CylinderGeometry(0.012, 0.012, 0.48, 8), brassMat);
  pendRod.position.y = -0.24;
  const pendBob = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.11, 0.04, 20), brassMat);
  pendBob.rotation.x = Math.PI / 2;
  pendBob.position.y = -0.48;
  pendulumPivot.add(pendRod, pendBob);
  clockGroup.add(pendulumPivot);

  // Warm golden chime halo on the clock face when Step 3 unlocks the room
  const clockGlowMat = new THREE.SpriteMaterial({
    map: glowTex,
    color: 0xffd278,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });
  const clockGlow = new THREE.Sprite(clockGlowMat);
  clockGlow.position.set(0, 1.24, 0.34);
  clockGlow.scale.set(2.2, 2.2, 1);
  clockGroup.add(clockGlow);

  const clockChimeLight = new THREE.PointLight(0xffcb68, 0, 8.5, 1.5);
  clockChimeLight.position.set(0, 1.24, 0.65);
  clockGroup.add(clockChimeLight);
  group.add(clockGroup);

  // Brass Counterweight (Step 3 target at Centro bay!)
  const cwGroup = new THREE.Group();
  const cwX = LADDER_STOP_X.center;
  const cwZ = STUDY_BOOKCASE_Z + 0.58; // Front face of Centro bay (-3.97)
  cwGroup.position.set(cwX, 0, cwZ);

  // Protruding warped wooden catch molding that snags the counterweight in 2022!
  const snagLedgeMat = new THREE.MeshStandardMaterial({
    color: 0x453932,
    roughness: 0.88,
  });
  const snagLedge = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.06, 0.24), snagLedgeMat);
  snagLedge.position.set(0.16, STUDY_BAY_TOP_Y - 0.06, 0.04);
  snagLedge.rotation.z = -0.22;
  cwGroup.add(snagLedge);

  // Brass chain running from clock underside down to counterweight
  const chainMat = new THREE.MeshStandardMaterial({
    color: 0xb68b40,
    roughness: 0.35,
    metalness: 0.86,
  });
  const chainMesh = new THREE.Mesh(new THREE.CylinderGeometry(0.014, 0.014, 1.0, 8), chainMat);
  chainMesh.position.set(0, 2.5, 0);
  cwGroup.add(chainMesh);

  // Heavy cylindrical brass clock counterweight with finial cap & subtle glint
  const cwBodyPivot = new THREE.Group();
  const cwMetalMat = new THREE.MeshStandardMaterial({
    color: 0xd6a94e,
    roughness: 0.26,
    metalness: 0.88,
    emissive: 0x5c3e10,
    emissiveIntensity: 0.16,
  });
  const cwCyl = new THREE.Mesh(new THREE.CylinderGeometry(0.095, 0.095, 0.38, 16), cwMetalMat);
  cwCyl.castShadow = true;
  const cwCapTop = new THREE.Mesh(new THREE.ConeGeometry(0.095, 0.09, 16), cwMetalMat);
  cwCapTop.position.y = 0.235;
  const cwCapBot = new THREE.Mesh(new THREE.ConeGeometry(0.095, 0.09, 16), cwMetalMat);
  cwCapBot.rotation.x = Math.PI;
  cwCapBot.position.y = -0.235;
  const cwRing = new THREE.Mesh(new THREE.TorusGeometry(0.042, 0.012, 8, 14), cwMetalMat);
  cwRing.position.y = 0.3;

  const cwGlowMat = new THREE.SpriteMaterial({
    map: glowTex,
    color: 0xffd780,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });
  const cwGlow = new THREE.Sprite(cwGlowMat);
  cwGlow.scale.set(0.92, 0.92, 1);

  cwBodyPivot.add(cwCyl, cwCapTop, cwCapBot, cwRing, cwGlow);
  cwBodyPivot.position.set(0, 2.66, 0);
  cwGroup.add(cwBodyPivot);
  group.add(cwGroup);

  // 6. Sliding Wooden Library Ladder on Brass Wheels (Core Spatial Mechanic!)
  const ladderGroup = new THREE.Group();
  const ladderWood1920 = new THREE.Color(0x633b22);
  const ladderWood2022 = new THREE.Color(0x47423e);
  const ladderWoodMat = new THREE.MeshStandardMaterial({
    color: ladderWood1920.clone(),
    roughness: 0.58,
    metalness: 0.06,
  });

  const wheelBrass1920 = new THREE.Color(0xd9ae52);
  const wheelRust2022 = new THREE.Color(0x7c3e20); // Corroded seized rust in 2022!
  const ladderMetalMat = new THREE.MeshStandardMaterial({
    color: wheelBrass1920.clone(),
    roughness: 0.26,
    metalness: 0.88,
  });

  // Two sturdy slanted side rails extending cleanly from floor rail (z = -3.22, y = 0.08) to upper rail (z = -3.96, y = 1.98)
  const railVec = new THREE.Vector3(0, 1.92, -0.76);
  const railLen = railVec.length();
  const railPitch = Math.atan2(0.76, 1.92); // tilts back cleanly toward bookcase

  [-0.46, 0.46].forEach((sx) => {
    const rail = new THREE.Mesh(new THREE.BoxGeometry(0.085, railLen + 0.14, 0.11), ladderWoodMat);
    rail.position.set(sx, 1.02, -3.59);
    rail.rotation.x = -railPitch;
    rail.castShadow = true;
    rail.receiveShadow = true;
    ladderGroup.add(rail);

    // Upper brass rail hook clasping the upper guide rod
    const hook = new THREE.Mesh(new THREE.TorusGeometry(0.065, 0.022, 8, 16, Math.PI * 1.35), ladderMetalMat);
    hook.rotation.y = Math.PI / 2;
    hook.position.set(sx, 1.94, bcZ + bcD / 2 + 0.11);
    ladderGroup.add(hook);
  });

  // 3 Wide, Comfortable Wooden Treads matching getStudyLadderPlatforms() exact Y & Z!
  const stepSpecs = [
    { y: 0.54, z: -3.26 },
    { y: 1.08, z: -3.58 },
    { y: 1.6, z: -3.9 },
  ];
  stepSpecs.forEach((s) => {
    const tread = new THREE.Mesh(new THREE.BoxGeometry(0.98, 0.06, 0.34), ladderWoodMat);
    tread.position.set(0, s.y - 0.03, s.z);
    tread.castShadow = true;
    tread.receiveShadow = true;
    ladderGroup.add(tread);

    // Subtle brass anti-slip lip on front edge of each step
    const lip = new THREE.Mesh(new THREE.BoxGeometry(0.92, 0.02, 0.035), ladderMetalMat);
    lip.position.set(0, s.y - 0.005, s.z + 0.16);
    ladderGroup.add(lip);
  });

  // Bottom rolling brass wheel carriage riding along the brass floor rail
  const wheelMeshes: THREE.Mesh[] = [];
  [-0.46, 0.46].forEach((sx) => {
    const bracket = new THREE.Mesh(new THREE.BoxGeometry(0.11, 0.14, 0.16), ladderMetalMat);
    bracket.position.set(sx, 0.11, STUDY_RAIL_Z);
    ladderGroup.add(bracket);

    const wheel = new THREE.Mesh(new THREE.CylinderGeometry(0.075, 0.075, 0.048, 16), ladderMetalMat);
    wheel.rotation.x = Math.PI / 2;
    wheel.position.set(sx, 0.075, STUDY_RAIL_Z);
    wheel.castShadow = true;
    ladderGroup.add(wheel);
    wheelMeshes.push(wheel);
  });

  // Subtle floor shadow grounding the ladder carriage
  const ladderShadow = new THREE.Mesh(
    new THREE.PlaneGeometry(1.36, 0.92),
    new THREE.MeshBasicMaterial({
      map: contactShadowTex,
      transparent: true,
      opacity: 0.5,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    }),
  );
  ladderShadow.rotation.x = -Math.PI / 2;
  ladderShadow.position.set(0, 0.018, STUDY_RAIL_Z - 0.1);
  ladderGroup.add(ladderShadow);
  group.add(ladderGroup);

  // 7. Step 1 Prop: Open Antique Notebook atop Sinistra Bay (x = -3.36, y = 2.04)
  const notebookGroup = new THREE.Group();
  notebookGroup.position.set(LADDER_STOP_X.left, STUDY_BAY_TOP_Y, STUDY_BOOKCASE_Z + 0.08);
  notebookGroup.rotation.y = 0.24;

  const coverMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x422216, roughness: 0.72 }),
  );
  const pageMat = new THREE.MeshStandardMaterial({
    map: createOpenNotebookTexture(maxAnisotropy),
    roughness: 0.78,
    emissive: 0x3b6ca8,
    emissiveIntensity: 0.12,
  });

  const nbCover = new THREE.Mesh(new THREE.BoxGeometry(0.64, 0.032, 0.44), coverMat);
  nbCover.position.y = 0.016;
  nbCover.castShadow = true;
  nbCover.receiveShadow = true;

  const nbPages = new THREE.Mesh(new THREE.BoxGeometry(0.58, 0.036, 0.39), pageMat);
  nbPages.position.y = 0.036;
  nbPages.castShadow = true;

  // Articulated loose parchment page corner flap that flutters subtly when Nyx approaches or steps across!
  const pageFlapPivot = new THREE.Group();
  pageFlapPivot.position.set(0, 0.056, 0);
  const pageFlap = new THREE.Mesh(
    new THREE.BoxGeometry(0.27, 0.008, 0.36),
    new THREE.MeshStandardMaterial({
      color: 0xf1e4c6,
      roughness: 0.8,
      emissive: 0x5c9be0,
      emissiveIntensity: 0.16,
    }),
  );
  pageFlap.position.set(0.135, 0, 0);
  pageFlapPivot.add(pageFlap);

  // Soft moonlit shimmer above the open notebook in 2022
  const nbGlowMat = new THREE.SpriteMaterial({
    map: glowTex,
    color: 0x9cd8ff,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });
  const nbGlow = new THREE.Sprite(nbGlowMat);
  nbGlow.position.set(0, 0.26, 0);
  nbGlow.scale.set(0.86, 0.86, 1);

  notebookGroup.add(nbCover, nbPages, pageFlapPivot, nbGlow);
  group.add(notebookGroup);

  // Azure Echo Arc flying from Sinistra notebook -> Destra red book when Step 1 triggers!
  const echoArcCurve = new THREE.QuadraticBezierCurve3(
    new THREE.Vector3(LADDER_STOP_X.left, STUDY_BAY_TOP_Y + 0.26, STUDY_BOOKCASE_Z + 0.15),
    new THREE.Vector3(0, STUDY_BAY_TOP_Y + 1.48, STUDY_BOOKCASE_Z + 0.95),
    new THREE.Vector3(LADDER_STOP_X.right, STUDY_BAY_TOP_Y + 0.28, STUDY_BOOKCASE_Z + 0.15),
  );
  const echoArcMat = new THREE.MeshBasicMaterial({
    color: 0x7fd2ff,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });
  const echoArcMesh = new THREE.Mesh(
    new THREE.TubeGeometry(echoArcCurve, 36, 0.03, 6, false),
    echoArcMat,
  );
  echoArcMesh.visible = false;
  group.add(echoArcMesh);

  const echoOrbMat = new THREE.SpriteMaterial({
    map: glowTex,
    color: 0xb6e6ff,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });
  const echoOrb = new THREE.Sprite(echoOrbMat);
  echoOrb.scale.set(0.9, 0.9, 1);
  echoOrb.visible = false;
  group.add(echoOrb);

  // 8. Step 2 Prop: Row of Books + Secret Highlighted Red Book atop Destra Bay (x = +3.36, y = 2.04)
  const destraBooksGroup = new THREE.Group();
  destraBooksGroup.position.set(LADDER_STOP_X.right, STUDY_BAY_TOP_Y, STUDY_BOOKCASE_Z - 0.02);

  // Decorative wooden bookends + 5 matching antique leather volumes
  const bookendL = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.24, 0.28), darkOakMat);
  bookendL.position.set(-0.62, 0.12, 0);
  const bookendR = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.24, 0.28), darkOakMat);
  bookendR.position.set(0.62, 0.12, 0);
  destraBooksGroup.add(bookendL, bookendR);

  const decBookColors = [0x4c291f, 0x2a3b2c, 0x3b2821, 0x2c3447, 0x523422];
  [-0.46, -0.26, -0.06, 0.28, 0.46].forEach((bx, idx) => {
    const bm = registerAgeable(
      new THREE.MeshStandardMaterial({
        color: decBookColors[idx],
        roughness: 0.72,
      }),
    );
    const bh = 0.3 + (idx % 2) * 0.05;
    const b = new THREE.Mesh(new THREE.BoxGeometry(0.14, bh, 0.28), bm);
    b.position.set(bx, bh / 2, 0);
    b.castShadow = true;
    destraBooksGroup.add(b);
  });
  group.add(destraBooksGroup);

  // The Secret Red Book (stands in row at x = +3.36 + 0.11 = +3.47, tumbles to parquet when swatted by Sol!)
  const redBookRoot = new THREE.Group();
  const redBookStart = new THREE.Vector3(LADDER_STOP_X.right + 0.11, STUDY_BAY_TOP_Y + 0.18, STUDY_BOOKCASE_Z + 0.02);
  const redBookEnd = new THREE.Vector3(LADDER_STOP_X.right + 0.24, 0.055, STUDY_RAIL_Z + 0.62);
  redBookRoot.position.copy(redBookStart);

  const redBookBaseColor = new THREE.Color(0x4b2320);
  const redBookGlowColor = new THREE.Color(0xe63532);
  const redBookMat = new THREE.MeshStandardMaterial({
    color: redBookBaseColor.clone(),
    roughness: 0.52,
    metalness: 0.08,
    emissive: 0xff4538,
    emissiveIntensity: 0.0,
  });
  const redBookCover = new THREE.Mesh(new THREE.BoxGeometry(0.15, 0.36, 0.31), redBookMat);
  redBookCover.castShadow = true;
  const redBookBand = new THREE.Mesh(new THREE.BoxGeometry(0.156, 0.05, 0.316), brassMat);
  redBookBand.position.y = 0.08;
  const redBookBand2 = new THREE.Mesh(new THREE.BoxGeometry(0.156, 0.04, 0.316), brassMat);
  redBookBand2.position.y = -0.09;

  // Cross-era luminous highlight halo visible in BOTH 2022 and 1920 once Step 1 completes!
  const redBookHaloMat = new THREE.SpriteMaterial({
    map: glowTex,
    color: 0xff7b66,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });
  const redBookHalo = new THREE.Sprite(redBookHaloMat);
  redBookHalo.position.set(0, 0.12, 0.14);
  redBookHalo.scale.set(0.92, 0.92, 1);

  const redBookLight = new THREE.PointLight(0xff6b52, 0, 3.8, 1.7);
  redBookLight.position.set(0, 0.16, 0.26);

  redBookRoot.add(redBookCover, redBookBand, redBookBand2, redBookHalo, redBookLight);
  group.add(redBookRoot);

  // Warm golden-brass mechanical release pulse arc from Destra -> Centro clock counterweight on Step 2!
  const releaseCurve = new THREE.QuadraticBezierCurve3(
    new THREE.Vector3(LADDER_STOP_X.right, STUDY_BAY_TOP_Y + 0.15, STUDY_BOOKCASE_Z + 0.15),
    new THREE.Vector3(LADDER_STOP_X.right * 0.5, STUDY_BAY_TOP_Y + 0.95, STUDY_BOOKCASE_Z + 0.45),
    new THREE.Vector3(LADDER_STOP_X.center, STUDY_BAY_TOP_Y + 0.55, STUDY_BOOKCASE_Z + 0.35),
  );
  const releaseOrbMat = new THREE.SpriteMaterial({
    map: glowTex,
    color: 0xffd172,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });
  const releaseOrb = new THREE.Sprite(releaseOrbMat);
  releaseOrb.scale.set(0.85, 0.85, 1);
  releaseOrb.visible = false;
  group.add(releaseOrb);

  // 9. Central Wooden Victorian Study Desk with Green-Shaded Brass Banker's Lamp
  const deskGroup = new THREE.Group();
  deskGroup.position.set(STUDY_DESK_POS.x, 0, STUDY_DESK_POS.z);

  // Grounding contact shadow beneath desk
  const deskShadow = new THREE.Mesh(
    new THREE.PlaneGeometry(2.85, 1.75),
    new THREE.MeshBasicMaterial({
      map: contactShadowTex,
      transparent: true,
      opacity: 0.62,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    }),
  );
  deskShadow.rotation.x = -Math.PI / 2;
  deskShadow.position.y = 0.022;
  deskGroup.add(deskShadow);

  const deskW = 2.24;
  const deskD = 1.14;
  const deskTopH = 0.08;
  // Thick carved desktop at STUDY_DESK_TOP_Y = 0.74
  const desktop = new THREE.Mesh(new THREE.BoxGeometry(deskW, deskTopH, deskD), warmOakMat);
  desktop.position.y = STUDY_DESK_TOP_Y - deskTopH / 2;
  desktop.castShadow = true;
  desktop.receiveShadow = true;
  deskGroup.add(desktop);

  // Forest-green inlaid leather writing blotter
  const blotterMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x1f4531, roughness: 0.78 }),
  );
  const blotter = new THREE.Mesh(new THREE.BoxGeometry(1.18, 0.012, 0.72), blotterMat);
  blotter.position.set(0, STUDY_DESK_TOP_Y + 0.004, 0.04);
  blotter.receiveShadow = true;
  deskGroup.add(blotter);

  // Twin drawer pedestals flanking knee-well + brass drawer pulls
  [-0.78, 0.78].forEach((px) => {
    const ped = new THREE.Mesh(new THREE.BoxGeometry(0.58, STUDY_DESK_TOP_Y - deskTopH, deskD - 0.12), darkOakMat);
    ped.position.set(px, (STUDY_DESK_TOP_Y - deskTopH) / 2, 0);
    ped.castShadow = true;
    ped.receiveShadow = true;
    deskGroup.add(ped);

    [0.18, 0.38, 0.56].forEach((dy) => {
      const pull = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.028, 0.032), brassMat);
      pull.position.set(px, dy, (deskD - 0.12) / 2 + 0.018);
      deskGroup.add(pull);
    });
  });

  // Modesty back panel
  const backModesty = new THREE.Mesh(new THREE.BoxGeometry(1.02, 0.52, 0.07), darkOakMat);
  backModesty.position.set(0, 0.36, -deskD / 2 + 0.14);
  deskGroup.add(backModesty);

  // Scattered parchment sheets + brass inkwell & quill on desk
  const paperMat = registerAgeable(new THREE.MeshStandardMaterial({ color: 0xe6dac0, roughness: 0.88 }));
  const sheet1 = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.008, 0.42), paperMat);
  sheet1.position.set(0.06, STUDY_DESK_TOP_Y + 0.014, 0.06);
  sheet1.rotation.y = -0.14;
  const sheet2 = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.008, 0.38), paperMat);
  sheet2.position.set(0.24, STUDY_DESK_TOP_Y + 0.018, -0.05);
  sheet2.rotation.y = 0.22;
  const inkwell = new THREE.Mesh(new THREE.CylinderGeometry(0.038, 0.046, 0.065, 12), brassMat);
  inkwell.position.set(0.56, STUDY_DESK_TOP_Y + 0.034, -0.18);
  deskGroup.add(sheet1, sheet2, inkwell);

  // Classic Victorian Brass Banker's Desk Lamp with Glowing Emerald Glass Shade (lit in 1920, off in 2022!)
  const lampGroup = new THREE.Group();
  lampGroup.position.set(-0.74, STUDY_DESK_TOP_Y, -0.22);
  lampGroup.rotation.y = 0.42;

  const lampBase = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.14, 0.04, 16), brassMat);
  lampBase.position.y = 0.02;
  const lampStem = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.028, 0.34, 10), brassMat);
  lampStem.position.y = 0.19;
  const shadeMat = new THREE.MeshStandardMaterial({
    color: 0x1b6b43,
    emissive: 0x269952,
    emissiveIntensity: 0.85,
    roughness: 0.22,
    metalness: 0.1,
  });
  const lampShade = new THREE.Mesh(
    new THREE.CylinderGeometry(0.095, 0.115, 0.28, 14, 1, false, 0, Math.PI),
    shadeMat,
  );
  lampShade.rotation.z = Math.PI / 2;
  lampShade.rotation.y = Math.PI / 2;
  lampShade.position.set(0, 0.38, 0.02);
  lampShade.castShadow = true;

  const bulbGlowMat = new THREE.SpriteMaterial({
    map: glowTex,
    color: 0xffd27a,
    transparent: true,
    opacity: 0.65,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
  });
  const bulbGlow = new THREE.Sprite(bulbGlowMat);
  bulbGlow.position.set(0, 0.32, 0.04);
  bulbGlow.scale.set(0.72, 0.72, 1);

  const deskLampLight = new THREE.PointLight(0xffb452, 4.4, 11.5, 1.5);
  deskLampLight.position.set(0.06, 0.55, 0.12);

  lampGroup.add(lampBase, lampStem, lampShade, bulbGlow, deskLampLight);
  deskGroup.add(lampGroup);
  group.add(deskGroup);

  // Tucked Victorian leather reading chair behind the desk + small West reading footstool & brass globe
  const chairGroup = new THREE.Group();
  chairGroup.position.set(0.22, 0, 2.26);
  chairGroup.rotation.y = Math.PI + 0.14;
  const leatherMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x5c241b, roughness: 0.68 }),
  );
  const seat = new THREE.Mesh(new THREE.BoxGeometry(0.76, 0.12, 0.72), leatherMat);
  seat.position.y = 0.4;
  seat.castShadow = true;
  seat.receiveShadow = true;
  const backrest = new THREE.Mesh(new THREE.BoxGeometry(0.74, 0.56, 0.12), leatherMat);
  backrest.position.set(0, 0.72, -0.32);
  backrest.castShadow = true;
  [-0.31, 0.31].forEach((lx) => {
    [-0.29, 0.29].forEach((lz) => {
      const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.028, 0.022, 0.38, 8), darkOakMat);
      leg.position.set(lx, 0.19, lz);
      chairGroup.add(leg);
    });
  });
  chairGroup.add(seat, backrest);
  group.add(chairGroup);

  // Reading footstool tucked right beside Sinistra bay (base step for Nyx's 2022 sagging-shelf climb!)
  const stoolGroup = new THREE.Group();
  stoolGroup.position.set(STUDY_STOOL_POS.x, 0, STUDY_STOOL_POS.z);
  const stoolTop = new THREE.Mesh(new THREE.BoxGeometry(0.84, 0.14, 0.74), leatherMat);
  stoolTop.position.y = 0.41;
  stoolTop.castShadow = true;
  stoolTop.receiveShadow = true;
  stoolGroup.add(stoolTop);
  [-0.33, 0.33].forEach((sx) => {
    [-0.27, 0.27].forEach((sz) => {
      const l = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.022, 0.36, 8), darkOakMat);
      l.position.set(sx, 0.18, sz);
      l.castShadow = true;
      stoolGroup.add(l);
    });
  });
  group.add(stoolGroup);

  // Vintage standing brass terrestrial globe tucked cleanly in the South-West reading nook
  const globeGroup = new THREE.Group();
  globeGroup.position.set(-4.95, 0, 1.85);
  const globeStand = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.22, 0.76, 12), darkOakMat);
  globeStand.position.y = 0.38;
  const globeRing = new THREE.Mesh(new THREE.TorusGeometry(0.32, 0.022, 8, 22), brassMat);
  globeRing.position.y = 1.04;
  globeRing.rotation.z = 0.34;
  const globeSphereMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xb69c6d, roughness: 0.62, metalness: 0.08 }),
  );
  const globeSphere = new THREE.Mesh(new THREE.SphereGeometry(0.27, 18, 14), globeSphereMat);
  globeSphere.position.y = 1.04;
  globeSphere.castShadow = true;
  globeGroup.add(globeStand, globeRing, globeSphere);
  group.add(globeGroup);

  // Two warm brass wall sconces flanking the West window (warm glow in 1920, off in 2022)
  const sconceLights: THREE.PointLight[] = [];
  const sconceMats: THREE.MeshStandardMaterial[] = [];
  [-2.25, 2.55].forEach((sz) => {
    const sg = new THREE.Group();
    sg.position.set(-hw + 0.14, 2.35, sz);
    const plate = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.28, 0.16), brassMat);
    const glassMat = new THREE.MeshStandardMaterial({
      color: 0xffd58f,
      emissive: 0xff9d38,
      emissiveIntensity: 1.25,
      roughness: 0.25,
    });
    sconceMats.push(glassMat);
    const bulb = new THREE.Mesh(new THREE.CylinderGeometry(0.055, 0.048, 0.2, 10), glassMat);
    bulb.position.set(0.14, 0.1, 0);
    sg.add(plate, bulb);
    group.add(sg);

    const sl = new THREE.PointLight(0xffa042, 2.5, 9.5, 1.55);
    sl.position.set(-hw + 0.65, 2.45, sz);
    group.add(sl);
    sconceLights.push(sl);
  });

  // Century-old cobwebs in the study corners (visible cleanly in 2022!)
  const cobwebs: THREE.Mesh[] = [];
  [
    [-hw + 0.72, 3.4, -hd + 0.72, Math.PI / 4],
    [-hw + 0.68, 3.3, 3.5, Math.PI * 0.68],
    [4.95, 3.35, -hd + 0.55, -0.35],
    [-hw + 0.22, 3.35, winZ - 0.85, Math.PI / 2],
  ].forEach(([wx, wy, wz, ry]) => {
    const web = new THREE.Mesh(
      new THREE.PlaneGeometry(1.32, 1.32),
      new THREE.MeshBasicMaterial({
        map: cobwebTex,
        transparent: true,
        opacity: 0,
        side: THREE.DoubleSide,
        depthWrite: false,
      }),
    );
    web.position.set(wx, wy, wz);
    web.rotation.y = ry;
    group.add(web);
    cobwebs.push(web);
  });

  // Animation states
  let currentLadderX = LADDER_STOP_X.center;
  let ladderSlideVel = 0;
  let wheelAngle = 0;
  let pulleySlideProgress = 0;

  let echoArcT = -1;
  let pageFlutterTimer = 0;
  let redBookFallT = 0;
  let redBookLanded = false;
  let releasePulseT = -1;

  let cwY = 2.66;
  let cwTilt = 0;
  let cwDroppedEventFired = false;
  let clockChimeTimer = 0;

  const updatePulleyCables = (lx: number, weightY: number) => {
    // Horizontal cable between ladder right hook (lx + 0.46) and pulley wheel (pulleyX)
    const hookX = lx + 0.46;
    const hLen = Math.max(0.15, pulleyX - hookX);
    horizCable.scale.y = hLen;
    horizCable.position.x = hookX + hLen / 2;

    // Vertical cable between pulley wheel (pulleyY) and hanging brass weight top (weightY + 0.3)
    const vTop = pulleyY;
    const vBot = weightY + 0.26;
    const vLen = Math.max(0.06, vTop - vBot);
    vertCable.scale.y = vLen;
    vertCable.position.y = vBot + vLen / 2;
    pulleyWeightGroup.position.y = weightY;
  };

  const reset = (initialStop: LadderStop = 'center', ropeCut = false) => {
    currentLadderX = LADDER_STOP_X[initialStop];
    ladderSlideVel = 0;
    ladderGroup.position.x = currentLadderX;
    wheelAngle = 0;
    pulleySlideProgress = ropeCut ? 1 : 0;
    updatePulleyCables(currentLadderX, ropeCut ? 0.26 : 1.66);

    tautRopeHolder.visible = !ropeCut;
    snappedStubA.visible = ropeCut;
    tautRopeMesh.scale.set(1, 1, 1);
    frayTufts.forEach((t) => t.scale.setScalar(0.001));
    ropeGlintMat.opacity = 0;

    for (const fp of fiberParticles) {
      fp.mesh.geometry.dispose();
      (fp.mesh.material as THREE.Material).dispose();
      ropeGroup.remove(fp.mesh);
    }
    fiberParticles.length = 0;

    echoArcT = -1;
    pageFlutterTimer = 0;
    pageFlapPivot.rotation.z = 0.04;
    echoArcMesh.visible = false;
    echoArcMat.opacity = 0;
    echoOrb.visible = false;
    echoOrbMat.opacity = 0;

    redBookFallT = 0;
    redBookLanded = false;
    redBookRoot.position.copy(redBookStart);
    redBookRoot.rotation.set(0, 0, 0);
    redBookHaloMat.opacity = 0;
    redBookLight.intensity = 0;
    redBookMat.emissiveIntensity = 0;
    redBookMat.color.copy(redBookBaseColor);

    releasePulseT = -1;
    releaseOrb.visible = false;
    releaseOrbMat.opacity = 0;

    cwY = 2.66;
    cwTilt = 0;
    cwDroppedEventFired = false;
    cwBodyPivot.position.set(0, cwY, 0);
    cwBodyPivot.rotation.z = 0;

    clockChimeTimer = 0;
    clockGlowMat.opacity = 0;
    clockChimeLight.intensity = 0;
  };
  reset('center', false);

  const triggerNotebookEchoArc = () => {
    echoArcT = 0;
    pageFlutterTimer = 1.1;
    echoArcMesh.visible = true;
    echoOrb.visible = true;
  };

  const triggerBookReleasePulse = () => {
    releasePulseT = 0;
    releaseOrb.visible = true;
  };

  const triggerClockChimeGlow = () => {
    clockChimeTimer = 2.2;
  };

  const update = (
    state: {
      ladderStop: LadderStop;
      ropeCut: boolean;
      notebookRead: boolean;
      redBookDropped: boolean;
      counterweightFreed: boolean;
      doorUnlocked: boolean;
    },
    timelineBlend: number,
    elapsed: number,
    dt: number,
    feedback?: {
      proximityTarget: PuzzleInteractId | null;
      contactTarget: PuzzleInteractId | null;
      contactCharge: number;
      ropeFray: number;
      ropeScratching: boolean;
    },
  ): { redBookJustLanded: boolean; counterweightJustDropped: boolean } => {
    const b = timelineBlend;
    const warmFactor = Math.max(0, 1 - b * 1.15);
    const moonPower = THREE.MathUtils.smoothstep(b, 0.12, 0.95);
    const prox = feedback?.proximityTarget ?? null;
    const cTarget = feedback?.contactTarget ?? null;
    const cCharge = feedback?.contactCharge ?? 0;
    const ropeFray = feedback?.ropeFray ?? 0;
    const ropeScratching = feedback?.ropeScratching ?? false;

    // 1. Era-specific architectural state: 2022 sagging Sinistra shelves vs 1920 cornice folio stack
    saggingShelvesGroup.visible = b >= 0.5;
    corniceBlockerGroup.visible = b < 0.5;

    // Study atmosphere lights (desk banker's lamp & wall sconces lit in 1920, off in 2022)
    const lampFlicker = 1 + Math.sin(elapsed * 5.2) * 0.03;
    deskLampLight.intensity = 4.4 * warmFactor * lampFlicker;
    shadeMat.emissiveIntensity = 0.9 * warmFactor;
    bulbGlowMat.opacity = 0.65 * warmFactor;

    sconceLights.forEach((sl, idx) => {
      sl.intensity = 2.4 * warmFactor * (1 + Math.sin(elapsed * 6.5 + idx * 1.9) * 0.06);
    });
    sconceMats.forEach((sm) => {
      sm.emissiveIntensity = 1.2 * warmFactor;
    });

    // Window pane color + 2022 cracked glass & moonlight beams
    skyPaneMat.color.copy(skyPane1920).lerp(skyPane2022, b);
    skyPaneMat.emissive.setHex(b < 0.5 ? 0x3b2616 : 0x1e3f78);
    skyPaneMat.emissiveIntensity = THREE.MathUtils.lerp(0.6, 0.95, b);
    crackedGlassMat.opacity = moonPower * 0.88;

    westMoonBounce.intensity = THREE.MathUtils.lerp(0.05, 5.2, moonPower);
    notebookMoonLight.intensity = THREE.MathUtils.lerp(0.05, 3.1, moonPower);
    westShaftMat.opacity = moonPower * 0.22;
    westPoolMat.opacity = moonPower * 0.36;

    floorRailMat.roughness = THREE.MathUtils.lerp(0.24, 0.56, b);
    floorRailMat.metalness = THREE.MathUtils.lerp(0.9, 0.62, b);

    // 2. Gravity Counterweight Pulley + Taut Hemp Rope Fraying & Automatic Ladder Glide (Centro -> Destra)
    const targetLadderX = LADDER_STOP_X[state.ladderStop];
    const prevLadderX = currentLadderX;
    if (state.ropeCut && Math.abs(targetLadderX - currentLadderX) > 0.005) {
      // Realistic accelerating gravity pull as the heavy brass counterweight drops!
      ladderSlideVel = Math.min(4.6, ladderSlideVel + 7.2 * dt);
      const stepX = ladderSlideVel * dt;
      if (currentLadderX + stepX >= targetLadderX) {
        currentLadderX = targetLadderX;
        ladderSlideVel = 0;
      } else {
        currentLadderX += stepX;
      }
    } else {
      currentLadderX = THREE.MathUtils.damp(currentLadderX, targetLadderX, 8.5, dt);
      ladderSlideVel = 0;
    }

    const dxLadder = currentLadderX - prevLadderX;
    wheelAngle -= dxLadder / 0.075;
    wheelMeshes.forEach((w) => {
      w.rotation.z = wheelAngle;
    });
    ladderGroup.position.x = currentLadderX;

    // Sync right-end brass pulley wheel rotation & dropping heavy brass counterweight in lockstep with ladder!
    pulleySlideProgress = THREE.MathUtils.clamp(
      (currentLadderX - LADDER_STOP_X.center) / (LADDER_STOP_X.right - LADDER_STOP_X.center),
      0,
      1,
    );
    const weightY = THREE.MathUtils.lerp(1.66, 0.26, pulleySlideProgress);
    pulleySheave.rotation.z -= dxLadder / 0.125;
    updatePulleyCables(currentLadderX, weightY);

    // Taut hemp rope visual wear, vibration, and world-only proximity glint (visible in 1920; decayed in 2022)
    tautRopeHolder.visible = !state.ropeCut;
    snappedStubA.visible = state.ropeCut;
    if (!state.ropeCut) {
      const ropeNear = prox === 'study_rope' && b < 0.5;
      const thinScale = THREE.MathUtils.lerp(1.0, 0.42, ropeFray);
      tautRopeMesh.scale.set(thinScale, 1, thinScale);
      const vib = ropeScratching
        ? Math.sin(elapsed * 58) * (0.012 + ropeFray * 0.014)
        : ropeNear
          ? Math.sin(elapsed * 16) * 0.003
          : 0;
      tautRopeHolder.position.set(ropeMid.x, ropeMid.y + vib, ropeMid.z + vib * 0.7);
      hempMat.emissiveIntensity =
        (ropeNear ? 0.26 + Math.sin(elapsed * 4.5) * 0.08 : 0.06) + ropeFray * 0.22;
      ropeGlintMat.opacity = ropeNear ? 0.36 + Math.sin(elapsed * 4.2) * 0.12 + ropeFray * 0.25 : 0;

      frayTufts.forEach((strand, idx) => {
        const threshold = idx * 0.08;
        const f = THREE.MathUtils.clamp((ropeFray - threshold) / 0.22, 0, 1);
        const s = Math.max(0.001, f * (0.8 + (idx % 3) * 0.25));
        strand.scale.set(s, s, s);
      });
    }

    // Update flying hemp fibers
    for (let i = fiberParticles.length - 1; i >= 0; i--) {
      const fp = fiberParticles[i];
      fp.age += dt;
      if (fp.age >= fp.maxAge) {
        (fp.mesh.material as THREE.Material).dispose();
        ropeGroup.remove(fp.mesh);
        fiberParticles.splice(i, 1);
        continue;
      }
      fp.vy -= 5.8 * dt;
      fp.mesh.position.x += fp.vx * dt;
      fp.mesh.position.y = Math.max(0.02, fp.mesh.position.y + fp.vy * dt);
      fp.mesh.position.z += fp.vz * dt;
      fp.mesh.rotation.x += 9.5 * dt;
      fp.mesh.rotation.z += 7.2 * dt;
      const alpha = 1 - fp.age / fp.maxAge;
      (fp.mesh.material as THREE.MeshBasicMaterial).opacity = alpha;
    }

    ladderWoodMat.color.copy(ladderWood1920).lerp(ladderWood2022, b);
    ladderWoodMat.roughness = THREE.MathUtils.lerp(0.56, 0.88, b);
    ladderMetalMat.color.copy(wheelBrass1920).lerp(wheelRust2022, b);
    ladderMetalMat.roughness = THREE.MathUtils.lerp(0.26, 0.86, b);
    ladderMetalMat.metalness = THREE.MathUtils.lerp(0.88, 0.34, b);

    // 3. Action 1: Open Moonlit Notebook & Fluttering Page Corner + Azure Echo Arc (Sinistra -> Destra)
    const nbNear = prox === 'study_notebook' && !state.notebookRead && b > 0.35;
    if (pageFlutterTimer > 0) {
      pageFlutterTimer = Math.max(0, pageFlutterTimer - dt);
      const env = pageFlutterTimer / 1.1;
      pageFlapPivot.rotation.z = 0.08 + Math.abs(Math.sin(elapsed * 20)) * 0.88 * env;
    } else if (nbNear) {
      // Subtle inviting page flutter & soft rim sheen when Nyx approaches!
      pageFlapPivot.rotation.z = 0.14 + Math.sin(elapsed * 6.5) * 0.14 + cCharge * 0.35;
    } else {
      pageFlapPivot.rotation.z = THREE.MathUtils.damp(pageFlapPivot.rotation.z, 0.04, 6, dt);
    }

    const nbActiveGlow = !state.notebookRead
      ? moonPower * ((nbNear ? 0.72 : 0.44) + Math.sin(elapsed * 3.4) * 0.14)
      : moonPower * 0.16;
    nbGlowMat.opacity = nbActiveGlow;
    pageMat.emissiveIntensity =
      0.08 + moonPower * (state.notebookRead ? 0.22 : nbNear ? 0.56 : 0.34);

    if (echoArcT >= 0) {
      echoArcT = Math.min(1, echoArcT + dt / 1.15);
      const ease = 1 - Math.pow(1 - echoArcT, 3);
      echoOrb.position.copy(echoArcCurve.getPoint(ease));
      const fade = Math.sin(echoArcT * Math.PI);
      echoOrbMat.opacity = fade * 0.95;
      echoArcMat.opacity = fade * 0.45;
      if (echoArcT >= 1) {
        echoArcT = -1;
        echoArcMesh.visible = false;
        echoOrb.visible = false;
      }
    }

    // 4. Action 3: Secret Highlighted Red Book atop Destra (glows cross-era once notebook read, wobbles when nudged, tumbles when pushed!)
    let redBookJustLanded = false;
    const bookNear = prox === 'study_red_book' && state.notebookRead && !state.redBookDropped;
    const bookPush = cTarget === 'study_red_book' ? cCharge : 0;

    if (state.notebookRead && !state.redBookDropped) {
      const pulse = 0.74 + Math.sin(elapsed * 3.8) * 0.24;
      redBookMat.color.copy(redBookGlowColor);
      redBookMat.emissiveIntensity = (bookNear ? 1.05 : 0.74) * pulse;
      redBookHaloMat.opacity = (bookNear ? 0.92 : 0.72) * pulse;
      redBookHalo.scale.setScalar((bookNear ? 1.02 : 0.88) + Math.sin(elapsed * 3.8) * 0.12);
      redBookLight.intensity = (bookNear ? 3.1 : 2.3) * pulse;
      // Subtle wobble & forward lean as Sol approaches or pushes against it!
      redBookRoot.rotation.x = bookPush * 0.32 + (bookNear ? Math.sin(elapsed * 7.5) * 0.045 : 0);
      redBookRoot.position.z = redBookStart.z + bookPush * 0.08;
    } else if (!state.notebookRead) {
      redBookMat.color.copy(redBookBaseColor);
      redBookMat.emissiveIntensity = 0.02;
      redBookHaloMat.opacity = 0;
      redBookLight.intensity = 0;
    }

    if (state.redBookDropped) {
      if (redBookFallT < 1) {
        redBookFallT = Math.min(1, redBookFallT + dt / 0.56);
        const t = redBookFallT;
        redBookRoot.position.x = THREE.MathUtils.lerp(redBookStart.x, redBookEnd.x, t);
        redBookRoot.position.z = THREE.MathUtils.lerp(redBookStart.z, redBookEnd.z, t);
        const yLin = THREE.MathUtils.lerp(redBookStart.y, redBookEnd.y, t * t);
        const hop = Math.sin(t * Math.PI) * 0.36 * (1 - t * 0.5);
        redBookRoot.position.y = Math.max(redBookEnd.y, yLin + hop);
        redBookRoot.rotation.set(t * Math.PI * 1.5, t * 0.85, -t * Math.PI * 0.5);

        if (redBookFallT >= 1 && !redBookLanded) {
          redBookLanded = true;
          redBookJustLanded = true;
          redBookRoot.position.copy(redBookEnd);
          redBookRoot.rotation.set(Math.PI / 2, 0.55, 0);
        }
      }
      redBookMat.emissiveIntensity = THREE.MathUtils.damp(redBookMat.emissiveIntensity, 0.08, 4, dt);
      redBookHaloMat.opacity = THREE.MathUtils.damp(redBookHaloMat.opacity, 0, 5, dt);
      redBookLight.intensity = THREE.MathUtils.damp(redBookLight.intensity, 0, 5, dt);
    }

    if (releasePulseT >= 0) {
      releasePulseT = Math.min(1, releasePulseT + dt / 0.82);
      releaseOrb.position.copy(releaseCurve.getPoint(releasePulseT));
      releaseOrbMat.opacity = Math.sin(releasePulseT * Math.PI) * 0.92;
      if (releasePulseT >= 1) {
        releasePulseT = -1;
        releaseOrb.visible = false;
      }
    }

    // 5. Action 4: Snagged Brass Counterweight at Centro + Grand Wall Pendulum Clock
    snagLedge.visible = b > 0.35;
    const cwNear = prox === 'study_counterweight' && state.redBookDropped && !state.counterweightFreed && b > 0.35;
    const cwPush = cTarget === 'study_counterweight' ? cCharge : 0;

    let targetCwY = 2.66;
    let targetCwTilt = 0;
    if (state.counterweightFreed) {
      targetCwY = 0.68;
      targetCwTilt = 0;
    } else if (state.redBookDropped) {
      const y1920 = 1.08;
      const y2022 = STUDY_BAY_TOP_Y + 0.04;
      targetCwY = THREE.MathUtils.lerp(y1920, y2022, b);
      targetCwTilt = b * (0.38 - cwPush * 0.24);
    }

    cwY = THREE.MathUtils.damp(cwY, targetCwY, state.counterweightFreed ? 9.5 : 6.0, dt);
    cwTilt = THREE.MathUtils.damp(cwTilt, targetCwTilt, 7.5, dt);
    cwBodyPivot.position.set(targetCwTilt > 0.1 ? 0.05 : 0, cwY, 0);
    const cwSwayAmp = cwNear ? 0.095 + cwPush * 0.14 : 0.035;
    cwBodyPivot.rotation.z =
      cwTilt +
      (state.redBookDropped && !state.counterweightFreed && b > 0.5
        ? Math.sin(elapsed * (cwNear ? 7.2 : 4.2)) * cwSwayAmp
        : 0);

    const chainTop = 2.82;
    const chainBot = cwY + 0.24;
    const chainLen = Math.max(0.08, chainTop - chainBot);
    chainMesh.scale.y = chainLen;
    chainMesh.position.y = chainBot + chainLen / 2;

    const snaggedHighlight = state.redBookDropped && !state.counterweightFreed && b > 0.35;
    cwGlowMat.opacity = snaggedHighlight
      ? (cwNear ? 0.88 : 0.62) + Math.sin(elapsed * 4.2) * 0.18
      : 0;
    cwMetalMat.emissiveIntensity = snaggedHighlight
      ? (cwNear ? 0.72 : 0.45) + Math.sin(elapsed * 4.2) * 0.16
      : 0.12;

    let counterweightJustDropped = false;
    if (state.counterweightFreed && !cwDroppedEventFired && cwY <= 0.84) {
      cwDroppedEventFired = true;
      counterweightJustDropped = true;
    }

    const clockRunning = b < 0.5 || state.counterweightFreed;
    if (clockRunning) {
      pendulumPivot.rotation.z = Math.sin(elapsed * 2.55) * 0.26;
      minPivot.rotation.z = -elapsed * 0.045;
      hourPivot.rotation.z = -0.52 - elapsed * 0.004;
    } else {
      pendulumPivot.rotation.z = THREE.MathUtils.damp(pendulumPivot.rotation.z, 0.18, 6, dt);
      minPivot.rotation.z = 0.26;
      hourPivot.rotation.z = 0.42;
    }

    if (clockChimeTimer > 0) {
      clockChimeTimer = Math.max(0, clockChimeTimer - dt);
      const pulse = Math.sin((clockChimeTimer / 2.2) * Math.PI);
      clockGlowMat.opacity = pulse * 0.85;
      clockChimeLight.intensity = pulse * 4.8;
      dialMat.emissiveIntensity = 0.08 + pulse * 0.55;
    } else {
      clockGlowMat.opacity = 0;
      clockChimeLight.intensity = 0;
      dialMat.emissiveIntensity = state.counterweightFreed ? 0.22 : 0.06 * warmFactor;
    }

    return { redBookJustLanded, counterweightJustDropped };
  };

  return {
    group,
    ageableMaterials,
    deskLampLight,
    sconceLights,
    moonLights,
    moonShaftMats,
    moonPoolMats,
    crackedGlassMat,
    cobwebs,
    walnutMat,
    pilasterMat,
    emitRopeFiberBurst,
    triggerNotebookEchoArc,
    triggerBookReleasePulse,
    triggerClockChimeGlow,
    update,
    reset,
  };
}
