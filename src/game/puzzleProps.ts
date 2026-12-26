import * as THREE from 'three';
import { JumpPlatformDef, Vec2 } from './types';

export interface AgeableMaterialTarget {
  mat: THREE.MeshStandardMaterial;
  baseColor: THREE.Color;
  baseRoughness: number;
}

export interface LowSideTableRig {
  group: THREE.Group;
  ageableMaterials: AgeableMaterialTarget[];
}

export interface WaterPitcherRig {
  group: THREE.Group;
  update: (
    spilled: boolean,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    proximity?: number,
    pushCharge?: number,
  ) => { justImpacted: boolean };
  reset: () => void;
}

export interface TiltingBookshelfRig {
  group: THREE.Group;
  /** Parent container for the mounted real bookshelf GLB so it tilts realistically when the floor rots */
  bookshelfPivot: THREE.Group;
  update: (waterSpilled: boolean, timelineBlend: number, dt: number) => void;
  reset: () => void;
}

export interface WoodenBoxAndKeyRig {
  group: THREE.Group;
  update: (
    dropped: boolean,
    keyPickedUp: boolean,
    waterSpilled: boolean,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    boxProximity?: number,
    boxPushCharge?: number,
    keyProximity?: number,
  ) => { justImpacted: boolean; landed: boolean };
  reset: () => void;
}

export interface BoundVictorianChestRig {
  group: THREE.Group;
  emitRopeFiberBurst: (strength?: number) => void;
  triggerBlockedRattle: () => void;
  update: (
    ropeCut: boolean,
    opened: boolean,
    doorKeyPickedUp: boolean,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    ropeProximity?: number,
    ropeFray?: number,
    ropeScratching?: boolean,
    lockProximity?: number,
  ) => void;
  reset: () => void;
}

export interface ReactiveTeaSetRig {
  group: THREE.Group;
  attachLoadedTeaSet: (loaded: THREE.Group) => void;
  nudge: (fromX: number, fromZ: number, strength?: number) => boolean;
  update: (dt: number) => void;
  reset: () => void;
}

/** Procedural texture for dark water-rotted, sunken, splintered parquet planks in 2022 */
function createRottedParquetTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 512;
  const ctx = c.getContext('2d')!;
  ctx.clearRect(0, 0, 512, 512);

  // Deep damp water-stain halo soaked into century-old walnut boards
  const stain = ctx.createRadialGradient(256, 256, 24, 256, 256, 242);
  stain.addColorStop(0, 'rgba(12, 8, 6, 0.94)');
  stain.addColorStop(0.45, 'rgba(22, 16, 12, 0.84)');
  stain.addColorStop(0.78, 'rgba(34, 25, 19, 0.48)');
  stain.addColorStop(1, 'rgba(34, 25, 19, 0)');
  ctx.fillStyle = stain;
  ctx.fillRect(0, 0, 512, 512);

  // Warped plank seams & sunken cracks
  ctx.strokeStyle = 'rgba(6, 4, 3, 0.92)';
  ctx.lineCap = 'round';
  for (let i = 0; i < 6; i++) {
    const y = 110 + i * 58;
    ctx.lineWidth = 4 + (i % 2) * 2;
    ctx.beginPath();
    ctx.moveTo(75 + (i % 3) * 18, y);
    ctx.quadraticCurveTo(256, y + (i - 2.5) * 9, 435 - (i % 2) * 24, y + 6);
    ctx.stroke();
  }

  // Splintered cross-cracks where the left foot of the bookshelf sank into the rot
  ctx.lineWidth = 5;
  ctx.beginPath();
  ctx.moveTo(150, 175);
  ctx.lineTo(222, 232);
  ctx.lineTo(318, 254);
  ctx.lineTo(372, 326);
  ctx.moveTo(222, 232);
  ctx.lineTo(192, 336);
  ctx.stroke();

  // Subtle pale damp salt/mildew rim along the outer water tide mark
  ctx.strokeStyle = 'rgba(124, 112, 96, 0.28)';
  ctx.lineWidth = 3;
  ctx.beginPath();
  ctx.ellipse(256, 256, 192, 168, 0.25, 0, Math.PI * 2);
  ctx.stroke();

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

/** Builds a clean sculpted Victorian key mesh (used on parquet, inside chest, and in Nyx's mouth!) */
export function buildVictorianKeyMesh(kind: 'brass' | 'iron', scale = 1.0): THREE.Group {
  const g = new THREE.Group();
  const isBrass = kind === 'brass';

  const mat = new THREE.MeshStandardMaterial({
    color: isBrass ? 0xdcb358 : 0x5c636c,
    roughness: isBrass ? 0.22 : 0.42,
    metalness: isBrass ? 0.92 : 0.84,
    emissive: isBrass ? 0x3b2a08 : 0x161b22,
    emissiveIntensity: 0.14,
  });

  // Ornate oval bow (ring handle)
  const bow = new THREE.Mesh(new THREE.TorusGeometry(0.044, 0.011, 8, 16), mat);
  bow.scale.set(1.15, 0.88, 1);
  bow.position.set(-0.075, 0, 0);
  bow.castShadow = true;
  g.add(bow);

  // Decorative collar ring
  const collar = new THREE.Mesh(new THREE.CylinderGeometry(0.015, 0.015, 0.02, 8), mat);
  collar.rotation.z = Math.PI / 2;
  collar.position.set(-0.025, 0, 0);
  g.add(collar);

  // Key shaft
  const shaftLen = isBrass ? 0.15 : 0.19;
  const shaft = new THREE.Mesh(new THREE.CylinderGeometry(0.01, 0.01, shaftLen, 8), mat);
  shaft.rotation.z = Math.PI / 2;
  shaft.position.set(shaftLen / 2 - 0.022, 0, 0);
  shaft.castShadow = true;
  g.add(shaft);

  // Key bit teeth
  const bit1 = new THREE.Mesh(new THREE.BoxGeometry(0.018, 0.042, 0.012), mat);
  bit1.position.set(shaftLen - 0.038, -0.022, 0);
  bit1.castShadow = true;
  const bit2 = new THREE.Mesh(new THREE.BoxGeometry(0.015, 0.032, 0.012), mat);
  bit2.position.set(shaftLen - 0.068, -0.017, 0);
  bit2.castShadow = true;
  g.add(bit1, bit2);

  g.scale.setScalar(scale);
  g.userData.keyMaterial = mat;
  return g;
}

/**
 * Low Victorian walnut side table right beside the left side of the bookshelf (same spot in 1920 & 2022).
 * Flat top at topY (0.56m) makes jumping onto it effortless for Sol & Nyx.
 */
export function buildLowSideTable(pos: Vec2, topY: number): LowSideTableRig {
  const group = new THREE.Group();
  group.position.set(pos.x, 0, pos.z);

  const woodMat = new THREE.MeshStandardMaterial({
    color: 0x4b2e1b,
    roughness: 0.62,
    metalness: 0.06,
  });
  const trimMat = new THREE.MeshStandardMaterial({
    color: 0x351f12,
    roughness: 0.7,
    metalness: 0.08,
  });
  const brassMat = new THREE.MeshStandardMaterial({
    color: 0xb68b44,
    roughness: 0.34,
    metalness: 0.82,
  });

  const tableW = 0.88;
  const tableD = 0.82;
  const topThickness = 0.055;

  const topMesh = new THREE.Mesh(new THREE.BoxGeometry(tableW, topThickness, tableD), woodMat);
  topMesh.position.y = topY - topThickness / 2;
  topMesh.castShadow = true;
  topMesh.receiveShadow = true;
  group.add(topMesh);

  const apron = new THREE.Mesh(
    new THREE.BoxGeometry(tableW - 0.12, 0.09, tableD - 0.12),
    trimMat,
  );
  apron.position.y = topY - topThickness - 0.045;
  apron.castShadow = true;
  group.add(apron);

  const knob = new THREE.Mesh(new THREE.SphereGeometry(0.022, 10, 8), brassMat);
  knob.position.set((tableW - 0.12) / 2 + 0.015, topY - topThickness - 0.045, 0);
  group.add(knob);

  const legH = topY - topThickness;
  const legGeo = new THREE.CylinderGeometry(0.032, 0.02, legH, 10);
  const lx = tableW / 2 - 0.09;
  const lz = tableD / 2 - 0.09;
  [
    [-lx, -lz],
    [lx, -lz],
    [-lx, lz],
    [lx, lz],
  ].forEach(([x, z]) => {
    const leg = new THREE.Mesh(legGeo, trimMat);
    leg.position.set(x, legH / 2, z);
    leg.castShadow = true;
    leg.receiveShadow = true;
    group.add(leg);

    const foot = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.024, 0.04, 8), brassMat);
    foot.position.set(x, 0.02, z);
    group.add(foot);
  });

  const lowerShelf = new THREE.Mesh(
    new THREE.BoxGeometry(tableW - 0.18, 0.028, tableD - 0.18),
    woodMat,
  );
  lowerShelf.position.y = 0.15;
  lowerShelf.receiveShadow = true;
  group.add(lowerShelf);

  const ageableMaterials: AgeableMaterialTarget[] = [
    { mat: woodMat, baseColor: woodMat.color.clone(), baseRoughness: woodMat.roughness },
    { mat: trimMat, baseColor: trimMat.color.clone(), baseRoughness: trimMat.roughness },
    { mat: brassMat, baseColor: brassMat.color.clone(), baseRoughness: brassMat.roughness },
  ];

  return { group, ageableMaterials };
}

/**
 * Action 1 (1920 Sol): Glazed Victorian ceramic pitcher filled with water resting solidly on the side table.
 * When Sol knocks it off, it tumbles onto the parquet right under the left foot of the bookshelf,
 * shatters into ceramic shards, and spreads a large dark puddle soaking the planks.
 * A century later (2022), those planks appear dark, rotted, splintered, and sunken!
 */
export function buildWaterPitcherRig(
  tablePos: Vec2,
  tableTopY: number,
  puddlePos: Vec2,
): WaterPitcherRig {
  const group = new THREE.Group();

  // 1. 1920 Large dark glistening water puddle soaking under the bookshelf's left foot
  const puddleMat = new THREE.MeshStandardMaterial({
    color: 0x162936,
    roughness: 0.08,
    metalness: 0.32,
    transparent: true,
    opacity: 0,
    depthWrite: false,
    polygonOffset: true,
    polygonOffsetFactor: -2,
  });
  const puddleGroup = new THREE.Group();
  puddleGroup.position.set(puddlePos.x, 0.021, puddlePos.z);

  const mainPuddle = new THREE.Mesh(new THREE.CircleGeometry(0.68, 28), puddleMat);
  mainPuddle.rotation.x = -Math.PI / 2;
  mainPuddle.scale.set(1.08, 0.92, 1);
  puddleGroup.add(mainPuddle);

  const lobeA = new THREE.Mesh(new THREE.CircleGeometry(0.42, 20), puddleMat);
  lobeA.rotation.x = -Math.PI / 2;
  lobeA.position.set(-0.26, 0, -0.32);
  puddleGroup.add(lobeA);

  const lobeB = new THREE.Mesh(new THREE.CircleGeometry(0.36, 18), puddleMat);
  lobeB.rotation.x = -Math.PI / 2;
  lobeB.position.set(0.34, 0, 0.24);
  puddleGroup.add(lobeB);

  puddleGroup.scale.setScalar(0.01);
  group.add(puddleGroup);

  // 2. 2022 Century-rotted, dark water-damaged & sunken parquet planks under the bookshelf's left foot
  const rotGroup = new THREE.Group();
  rotGroup.position.set(puddlePos.x - 0.1, 0, puddlePos.z - 0.14);
  rotGroup.visible = false;

  const rotTex = createRottedParquetTexture();
  const rotDecalMat = new THREE.MeshBasicMaterial({
    map: rotTex,
    transparent: true,
    opacity: 0.95,
    depthWrite: false,
    polygonOffset: true,
    polygonOffsetFactor: -2,
  });
  const rotDecal = new THREE.Mesh(new THREE.PlaneGeometry(1.75, 1.55), rotDecalMat);
  rotDecal.rotation.x = -Math.PI / 2;
  rotDecal.position.y = 0.022;
  rotGroup.add(rotDecal);

  // Physical sunken/buckled dark rotted floorboards giving way under the bookshelf corner
  const rotWoodMat = new THREE.MeshStandardMaterial({
    color: 0x1b1511,
    roughness: 0.96,
    metalness: 0.02,
  });
  [
    { x: -0.14, z: -0.12, w: 0.68, d: 0.22, rx: 0.06, rz: -0.08, y: 0.008 },
    { x: 0.16, z: 0.08, w: 0.62, d: 0.2, rx: -0.05, rz: 0.06, y: 0.01 },
    { x: -0.05, z: 0.26, w: 0.54, d: 0.18, rx: 0.04, rz: -0.05, y: 0.006 },
  ].forEach((b) => {
    const plank = new THREE.Mesh(new THREE.BoxGeometry(b.w, 0.024, b.d), rotWoodMat);
    plank.position.set(b.x, b.y, b.z);
    plank.rotation.set(b.rx, 0.08, b.rz);
    plank.receiveShadow = true;
    rotGroup.add(plank);
  });
  group.add(rotGroup);

  // 3. Glazed Victorian Ceramic Water Pitcher (filled with visible water inside)
  const pitcherGroup = new THREE.Group();
  const ceramicMat = new THREE.MeshStandardMaterial({
    color: 0xdfd8c9,
    roughness: 0.22,
    metalness: 0.05,
    emissive: 0x4f4330,
    emissiveIntensity: 0,
  });
  const ceramicBandMat = new THREE.MeshStandardMaterial({
    color: 0x2e5b78,
    roughness: 0.28,
    metalness: 0.06,
  });
  const waterSurfaceMat = new THREE.MeshStandardMaterial({
    color: 0x3b6e8a,
    roughness: 0.08,
    metalness: 0.25,
    transparent: true,
    opacity: 0.85,
  });

  const pitcherPts = [
    new THREE.Vector2(0.0, 0.0),
    new THREE.Vector2(0.088, 0.0),
    new THREE.Vector2(0.122, 0.105),
    new THREE.Vector2(0.104, 0.215),
    new THREE.Vector2(0.072, 0.275),
    new THREE.Vector2(0.092, 0.33),
    new THREE.Vector2(0.075, 0.33),
    new THREE.Vector2(0.06, 0.265),
    new THREE.Vector2(0.0, 0.265),
  ];
  const pitcherBody = new THREE.Mesh(new THREE.LatheGeometry(pitcherPts, 18), ceramicMat);
  pitcherBody.castShadow = true;
  pitcherBody.receiveShadow = true;
  pitcherGroup.add(pitcherBody);

  // Visible glistening water sitting inside the pitcher mouth
  const waterDisc = new THREE.Mesh(new THREE.CircleGeometry(0.068, 14), waterSurfaceMat);
  waterDisc.rotation.x = -Math.PI / 2;
  waterDisc.position.y = 0.285;
  pitcherGroup.add(waterDisc);

  const blueBand = new THREE.Mesh(new THREE.TorusGeometry(0.116, 0.012, 8, 18), ceramicBandMat);
  blueBand.rotation.x = Math.PI / 2;
  blueBand.position.y = 0.145;
  pitcherGroup.add(blueBand);

  const handleCurve = new THREE.CatmullRomCurve3([
    new THREE.Vector3(0.072, 0.285, 0),
    new THREE.Vector3(0.155, 0.26, 0),
    new THREE.Vector3(0.162, 0.155, 0),
    new THREE.Vector3(0.112, 0.105, 0),
  ]);
  const handle = new THREE.Mesh(
    new THREE.TubeGeometry(handleCurve, 12, 0.014, 7, false),
    ceramicMat,
  );
  handle.castShadow = true;
  pitcherGroup.add(handle);

  const pitcherStart = new THREE.Vector3(tablePos.x + 0.02, tableTopY, tablePos.z - 0.14);
  const pitcherEnd = new THREE.Vector3(puddlePos.x + 0.14, 0.088, puddlePos.z + 0.08);
  pitcherGroup.position.copy(pitcherStart);
  group.add(pitcherGroup);

  // 4. Broken ceramic shards scattered around the puddle once the pitcher shatters (kept dusty in 2022 too!)
  const shardsGroup = new THREE.Group();
  shardsGroup.position.set(puddlePos.x, 0.022, puddlePos.z);
  shardsGroup.visible = false;
  const shardSpecs = [
    [-0.28, 0.18, 0.5, 0.09, 0.06, false],
    [0.14, 0.28, 1.3, 0.11, 0.065, true],
    [-0.14, -0.24, 2.2, 0.085, 0.055, false],
    [0.32, 0.08, 0.9, 0.095, 0.05, false],
    [0.02, -0.16, 2.7, 0.08, 0.048, true],
    [0.24, -0.18, 1.8, 0.07, 0.045, false],
  ] as const;
  shardSpecs.forEach(([sx, sz, ry, w, d, blue]) => {
    const shard = new THREE.Mesh(
      new THREE.BoxGeometry(w, 0.016, d),
      blue ? ceramicBandMat : ceramicMat,
    );
    shard.position.set(sx, 0, sz);
    shard.rotation.set(0.12, ry, 0.16);
    shard.castShadow = true;
    shardsGroup.add(shard);
  });
  group.add(shardsGroup);

  let fallT = 0;
  let impacted = false;

  const reset = () => {
    fallT = 0;
    impacted = false;
    pitcherGroup.visible = true;
    pitcherGroup.position.copy(pitcherStart);
    pitcherGroup.rotation.set(0, 0, 0);
    shardsGroup.visible = false;
    puddleGroup.scale.setScalar(0.01);
    puddleMat.opacity = 0;
    rotGroup.visible = false;
  };

  const update = (
    spilled: boolean,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    proximity = 0,
    pushCharge = 0,
  ): { justImpacted: boolean } => {
    const isPast = timelineBlend < 0.5;
    let justImpacted = false;

    // 2022 rotted sunken parquet planks only appear once water was spilled in 1920!
    rotGroup.visible = spilled && !isPast;

    if (!spilled) {
      if (fallT > 0) reset();
      // Intact ceramic pitcher sits solidly on the side table in 1920 (and dusty/empty in 2022 if untouched)
      pitcherGroup.visible = true;
      waterDisc.visible = isPast;
      if (isPast) {
        const sheen = proximity * (0.2 + Math.sin(elapsed * 4.5) * 0.06) + pushCharge * 0.22;
        ceramicMat.emissiveIntensity = sheen;
        const wobble = proximity * Math.sin(elapsed * 8.0) * 0.028 + pushCharge * 0.18;
        pitcherGroup.rotation.z = wobble;
        pitcherGroup.rotation.x = -pushCharge * 0.24;
      } else {
        ceramicMat.emissiveIntensity = 0;
        pitcherGroup.rotation.set(0, 0, 0);
      }
      return { justImpacted: false };
    }

    ceramicMat.emissiveIntensity = 0;

    if (fallT < 1) {
      fallT = Math.min(1, fallT + dt / 0.44);
      const t = fallT;
      // Real gravity trajectory from side table onto the parquet under bookshelf's left foot
      pitcherGroup.position.x = THREE.MathUtils.lerp(pitcherStart.x, pitcherEnd.x, t);
      pitcherGroup.position.z = THREE.MathUtils.lerp(pitcherStart.z, pitcherEnd.z, t);
      const yLin = THREE.MathUtils.lerp(pitcherStart.y, pitcherEnd.y, t * t);
      const hop = Math.sin(t * Math.PI) * 0.18 * (1 - t * 0.5);
      pitcherGroup.position.y = Math.max(0.08, yLin + hop);
      pitcherGroup.rotation.set(-t * 1.65, t * 0.8, t * 0.65);

      if (fallT >= 1 && !impacted) {
        impacted = true;
        justImpacted = true;
        pitcherGroup.visible = false; // Shattered cleanly into ceramic shards!
        shardsGroup.visible = true;
      }
    }

    if (impacted) {
      pitcherGroup.visible = false;
      shardsGroup.visible = true;
      const s = THREE.MathUtils.damp(puddleGroup.scale.x, 1.0, 4.2, dt);
      puddleGroup.scale.set(s, s, 1);
      // Fresh wet glistening puddle in 1920; dries into the rotted dark planks by 2022
      const pastAlpha = THREE.MathUtils.clamp(1 - timelineBlend * 2.1, 0, 1);
      puddleMat.opacity = THREE.MathUtils.damp(puddleMat.opacity, 0.84 * pastAlpha, 5.5, dt);
    }

    return { justImpacted };
  };

  return { group, update, reset };
}

/**
 * Tilting Victorian Bookshelf & 3 Slid-Out Dusty Wooden Drawers (Room 1 consequence in 2022):
 * - Upright & unscalable in 1920 and in 2022 before water is spilled.
 * - Once Sol spills the water pitcher under the left foot, in 2022 the floor rots & sinks so the
 *   bookshelf tilts visibly toward its left (+Z) corner and 3 solid dusty drawers/shelves slide out
 *   forming natural, stable cat steps from the low side table right up to the top!
 */
export function buildTiltingBookshelfRig(
  bookshelfPos: Vec2,
  drawerLedges: JumpPlatformDef[],
): TiltingBookshelfRig {
  const group = new THREE.Group();

  // Pivot placed at the bookshelf base so tilting leans naturally into the rotted left foot (+Z)
  const bookshelfPivot = new THREE.Group();
  bookshelfPivot.position.set(bookshelfPos.x, 0, bookshelfPos.z);
  group.add(bookshelfPivot);

  // 3 sturdy dusty aged oak drawers/shelves that slide partway out in 2022 when tilted!
  const drawersGroup = new THREE.Group();
  drawersGroup.visible = false;

  const drawerWoodMat = new THREE.MeshStandardMaterial({
    color: 0x453529,
    roughness: 0.86,
    metalness: 0.04,
  });
  const drawerInsideMat = new THREE.MeshStandardMaterial({
    color: 0x2b221b,
    roughness: 0.92,
  });
  const oldBrassMat = new THREE.MeshStandardMaterial({
    color: 0x7b6742,
    roughness: 0.62,
    metalness: 0.65,
  });
  const dustyPaperMat = new THREE.MeshStandardMaterial({
    color: 0xcabca0,
    roughness: 0.9,
  });

  const drawerMeshes: Array<{ root: THREE.Group; targetX: number; closedX: number }> = [];

  drawerLedges.forEach((ledge, idx) => {
    const dg = new THREE.Group();
    const closedX = bookshelfPos.x - 0.14;
    dg.position.set(ledge.x, ledge.topY, ledge.z);
    // Slight realistic gravity tilt matching the leaning bookshelf
    dg.rotation.set(0.035, 0, -0.02);

    const w = ledge.w * 0.94;
    const d = ledge.d * 0.88;
    const h = 0.15;

    // Solid top board (walkable plank/drawer top flush at y = 0 -> exact ledge.topY!)
    const topPlank = new THREE.Mesh(new THREE.BoxGeometry(w, 0.036, d), drawerWoodMat);
    topPlank.position.set(0, -0.018, 0);
    topPlank.castShadow = true;
    topPlank.receiveShadow = true;
    dg.add(topPlank);

    // Drawer box sides & front apron (hollow furniture look, grounded inside shelf runners)
    const body = new THREE.Mesh(new THREE.BoxGeometry(w - 0.06, h, d - 0.06), drawerInsideMat);
    body.position.set(-0.04, -0.036 - h / 2, 0);
    body.castShadow = true;
    body.receiveShadow = true;
    dg.add(body);

    const frontFace = new THREE.Mesh(new THREE.BoxGeometry(0.042, h + 0.035, d + 0.02), drawerWoodMat);
    frontFace.position.set(w / 2 - 0.015, -0.036 - h / 2, 0);
    frontFace.castShadow = true;
    frontFace.receiveShadow = true;
    dg.add(frontFace);

    // Antique brass cup pull on the front face
    const pull = new THREE.Mesh(new THREE.BoxGeometry(0.028, 0.032, 0.14), oldBrassMat);
    pull.position.set(w / 2 + 0.016, -0.036 - h * 0.45, 0);
    dg.add(pull);

    // Dust-covered aged folio / yellowed papers resting flat on each protruding drawer/shelf
    const folio = new THREE.Mesh(
      new THREE.BoxGeometry(0.32, 0.022, 0.24),
      idx === 1 ? drawerWoodMat : dustyPaperMat,
    );
    folio.position.set(0.05, 0.011, idx % 2 === 0 ? -0.1 : 0.1);
    folio.rotation.y = idx === 0 ? 0.18 : -0.22;
    folio.receiveShadow = true;
    dg.add(folio);

    drawersGroup.add(dg);
    drawerMeshes.push({ root: dg, targetX: ledge.x, closedX });
  });

  group.add(drawersGroup);

  let tiltAmount = 0;

  const reset = () => {
    tiltAmount = 0;
    bookshelfPivot.rotation.set(0, 0, 0);
    bookshelfPivot.position.set(bookshelfPos.x, 0, bookshelfPos.z);
    drawersGroup.visible = false;
  };

  const update = (waterSpilled: boolean, timelineBlend: number, dt: number) => {
    // Only tilted in 2022 once Sol has spilled the water pitcher in 1920!
    const shouldTilt = waterSpilled && timelineBlend >= 0.5;
    tiltAmount = THREE.MathUtils.damp(tiltAmount, shouldTilt ? 1 : 0, 5.5, dt);

    // Lean visibly toward the rotted/sunken left (+Z) foot and slightly forward (+X)
    bookshelfPivot.rotation.x = tiltAmount * 0.095;
    bookshelfPivot.rotation.z = -tiltAmount * 0.028;
    bookshelfPivot.position.set(
      bookshelfPos.x + tiltAmount * 0.04,
      -tiltAmount * 0.055,
      bookshelfPos.z + tiltAmount * 0.05,
    );

    drawersGroup.visible = tiltAmount > 0.05;
    if (drawersGroup.visible) {
      drawerMeshes.forEach((dm) => {
        dm.root.position.x = THREE.MathUtils.lerp(dm.closedX, dm.targetX, tiltAmount);
      });
    }
  };

  return { group, bookshelfPivot, update, reset };
}

/**
 * Action 3 (2022 Nyx): Closed antique wooden box resting solidly on the top-left edge of the bookshelf
 * (ZERO floating, ZERO magic beams or glowing halos!).
 * When Nyx climbs up and bumps it off, it tumbles down by real gravity, breaks open on impact,
 * scatters yellowed papers across the parquet, and rolls out a small sculpted brass chest key!
 */
export function buildWoodenBoxAndKeyRig(
  bookshelfPos: Vec2,
  bookshelfTopY: number,
  landPos: Vec2,
  brassKeyPos: Vec2,
): WoodenBoxAndKeyRig {
  const group = new THREE.Group();

  // Box perched physically on the top-left (+Z, +X) edge of the bookshelf
  const startUpright = new THREE.Vector3(bookshelfPos.x + 0.14, bookshelfTopY, bookshelfPos.z + 0.44);
  const startTilted = new THREE.Vector3(bookshelfPos.x + 0.22, bookshelfTopY - 0.04, bookshelfPos.z + 0.62);
  const endPos = new THREE.Vector3(landPos.x, 0, landPos.z);

  const boxRoot = new THREE.Group();
  boxRoot.position.copy(startUpright);

  const wood1920 = new THREE.Color(0x5b351e);
  const wood2022 = new THREE.Color(0x43352a);
  const boxWoodMat = new THREE.MeshStandardMaterial({
    color: wood1920.clone(),
    roughness: 0.66,
    metalness: 0.04,
    emissive: 0x352514,
    emissiveIntensity: 0,
  });
  const ironBracketMat = new THREE.MeshStandardMaterial({
    color: 0x383430,
    roughness: 0.56,
    metalness: 0.72,
  });

  // Solid wooden box body + latched hinged lid
  const boxBody = new THREE.Mesh(new THREE.BoxGeometry(0.36, 0.16, 0.26), boxWoodMat);
  boxBody.position.y = 0.08;
  boxBody.castShadow = true;
  boxBody.receiveShadow = true;
  boxRoot.add(boxBody);

  const boxLid = new THREE.Mesh(new THREE.BoxGeometry(0.38, 0.045, 0.28), boxWoodMat);
  boxLid.position.y = 0.18;
  boxLid.castShadow = true;
  boxLid.receiveShadow = true;
  boxRoot.add(boxLid);

  [-0.14, 0.14].forEach((bx) => {
    const strap = new THREE.Mesh(new THREE.BoxGeometry(0.035, 0.205, 0.285), ironBracketMat);
    strap.position.set(bx, 0.1, 0);
    boxRoot.add(strap);
  });

  const clasp = new THREE.Mesh(new THREE.BoxGeometry(0.055, 0.06, 0.025), ironBracketMat);
  clasp.position.set(0, 0.145, 0.14);
  boxRoot.add(clasp);

  group.add(boxRoot);

  // Broken wooden planks + scattered yellowed papers revealed on floor impact
  const debrisGroup = new THREE.Group();
  debrisGroup.position.set(landPos.x, 0, landPos.z);
  debrisGroup.visible = false;

  const brokenBase = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.11, 0.24), boxWoodMat);
  brokenBase.position.set(0, 0.055, 0);
  brokenBase.rotation.set(0.14, 0.35, -0.08);
  brokenBase.castShadow = true;
  brokenBase.receiveShadow = true;
  debrisGroup.add(brokenBase);

  const brokenLid = new THREE.Mesh(new THREE.BoxGeometry(0.36, 0.04, 0.26), boxWoodMat);
  brokenLid.position.set(-0.28, 0.022, 0.18);
  brokenLid.rotation.set(0.06, 1.15, 0.12);
  brokenLid.castShadow = true;
  brokenLid.receiveShadow = true;
  debrisGroup.add(brokenLid);

  const splinter = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.02, 0.07), boxWoodMat);
  splinter.position.set(0.22, 0.014, -0.22);
  splinter.rotation.set(0, -0.6, 0.08);
  splinter.castShadow = true;
  debrisGroup.add(splinter);

  // 6 Yellowed antique papers scattered flat across the parquet
  const paperMat = new THREE.MeshStandardMaterial({
    color: 0xd8c89e,
    roughness: 0.88,
    metalness: 0.02,
  });
  const papers: Array<{ mesh: THREE.Mesh; tx: number; tz: number; ry: number }> = [];
  [
    [0.28, 0.22, 0.42],
    [-0.16, 0.36, -0.85],
    [0.42, -0.14, 1.24],
    [-0.38, -0.18, 0.25],
    [0.14, -0.34, -0.45],
    [0.52, 0.16, 2.05],
  ].forEach(([px, pz, ry]) => {
    const sheet = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.006, 0.26), paperMat);
    sheet.position.set(0, 0.02, 0);
    sheet.rotation.y = ry;
    sheet.receiveShadow = true;
    debrisGroup.add(sheet);
    papers.push({ mesh: sheet, tx: px, tz: pz, ry });
  });
  group.add(debrisGroup);

  // Small sculpted brass chest key that rolls out onto the parquet (ONLY subtle natural metallic sheen!)
  const brassKeyMesh = buildVictorianKeyMesh('brass', 1.15);
  brassKeyMesh.rotation.x = Math.PI / 2;
  brassKeyMesh.position.set(landPos.x, 0.025, landPos.z);
  brassKeyMesh.visible = false;
  group.add(brassKeyMesh);

  let fallT = 0;
  let rollT = 0;
  let landed = false;

  const reset = () => {
    fallT = 0;
    rollT = 0;
    landed = false;
    boxRoot.visible = true;
    boxRoot.position.copy(startUpright);
    boxRoot.rotation.set(0, 0.28, 0);
    debrisGroup.visible = false;
    brassKeyMesh.visible = false;
    brassKeyMesh.position.set(landPos.x, 0.025, landPos.z);
    papers.forEach((p) => p.mesh.position.set(0, 0.018, 0));
  };
  reset();

  const update = (
    dropped: boolean,
    keyPickedUp: boolean,
    waterSpilled: boolean,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    boxProximity = 0,
    boxPushCharge = 0,
    keyProximity = 0,
  ): { justImpacted: boolean; landed: boolean } => {
    const isFuture = timelineBlend >= 0.5;
    boxWoodMat.color.copy(wood1920).lerp(wood2022, timelineBlend);
    boxWoodMat.roughness = THREE.MathUtils.lerp(0.62, 0.88, timelineBlend);

    let justImpacted = false;

    // In 1920, the box always rests quietly untouched atop the upright bookshelf
    if (!isFuture) {
      boxRoot.visible = true;
      boxRoot.position.copy(startUpright);
      boxRoot.rotation.set(0, 0.28, 0);
      boxWoodMat.emissiveIntensity = 0;
      debrisGroup.visible = false;
      brassKeyMesh.visible = false;
      return { justImpacted: false, landed };
    }

    // In 2022 before Nyx knocks it off
    if (!dropped) {
      if (fallT > 0) reset();
      boxRoot.visible = true;
      debrisGroup.visible = false;
      brassKeyMesh.visible = false;

      const basePos = waterSpilled ? startTilted : startUpright;
      boxRoot.position.set(basePos.x + boxPushCharge * 0.09, basePos.y, basePos.z);
      const wobble = boxProximity * Math.sin(elapsed * 7.5) * 0.035;
      boxRoot.rotation.set(
        waterSpilled ? 0.095 : 0,
        0.28,
        (waterSpilled ? -0.028 : 0) - boxPushCharge * 0.24 + wobble,
      );
      boxWoodMat.emissiveIntensity = boxProximity * 0.14 + boxPushCharge * 0.2;
      return { justImpacted: false, landed: false };
    }

    boxWoodMat.emissiveIntensity = 0;

    // Real ballistic gravity fall from the bookshelf top onto the parquet
    if (fallT < 1) {
      fallT = Math.min(1, fallT + dt / 0.56);
      const t = fallT;
      const start = waterSpilled ? startTilted : startUpright;
      boxRoot.visible = true;
      boxRoot.position.x = THREE.MathUtils.lerp(start.x, endPos.x, t);
      boxRoot.position.z = THREE.MathUtils.lerp(start.z, endPos.z, t);
      const yLin = THREE.MathUtils.lerp(start.y, 0.08, t * t);
      const hop = Math.sin(t * Math.PI) * 0.24 * (1 - t * 0.5);
      boxRoot.position.y = Math.max(0.08, yLin + hop);
      boxRoot.rotation.set(t * Math.PI * 1.8, 0.28 + t * 1.1, -t * Math.PI * 1.6);

      if (fallT >= 1 && !landed) {
        landed = true;
        justImpacted = true;
        boxRoot.visible = false;
        debrisGroup.visible = true;
        brassKeyMesh.visible = !keyPickedUp;
      }
    }

    if (landed) {
      boxRoot.visible = false;
      debrisGroup.visible = true;
      rollT = Math.min(1, rollT + dt / 0.52);
      const ease = 1 - Math.pow(1 - rollT, 3);

      // Scatter yellowed papers smoothly out from impact point
      papers.forEach((p, idx) => {
        p.mesh.position.set(p.tx * ease, 0.015 + (idx % 3) * 0.002, p.tz * ease);
      });

      // Roll the small brass key out onto the parquet with tiny metallic bounce
      brassKeyMesh.visible = !keyPickedUp;
      if (!keyPickedUp) {
        const kx = THREE.MathUtils.lerp(landPos.x, brassKeyPos.x, ease);
        const kz = THREE.MathUtils.lerp(landPos.z, brassKeyPos.z, ease);
        const bounce = rollT < 1 ? Math.abs(Math.sin(rollT * Math.PI * 2.5)) * (1 - rollT) * 0.09 : 0;
        brassKeyMesh.position.set(kx, 0.025 + bounce, kz);
        brassKeyMesh.rotation.set(Math.PI / 2, 0, ease * 4.4 + 0.65);

        // Subtle natural metallic reflection glint ONLY (zero halos, zero rings!)
        const keyMat = brassKeyMesh.userData.keyMaterial as THREE.MeshStandardMaterial | undefined;
        if (keyMat) {
          keyMat.emissiveIntensity =
            0.16 + Math.sin(elapsed * 3.2) * 0.06 + keyProximity * 0.22;
        }
      }
    }

    return { justImpacted, landed };
  };

  return { group, update, reset };
}

/**
 * Central Antique Victorian Chest bound by a taut braided hemp rope/strap:
 * - 1920 (Sol): Tight hemp rope binds the lid shut. Sol can scratch & fray the rope (~1s) until it snaps!
 * - 2022 (Nyx): If the rope was NOT cut in 1920, weathered dark rope still holds the lid tightly closed
 *   (attempting to unlock with the brass key makes the lid rattle & strain against the rope!).
 *   Once ropeCut && opened, the hinged lid swings physically open revealing the wrought-iron door key!
 */
export function buildBoundVictorianChestRig(
  pos: Vec2,
  contactShadowTex: THREE.CanvasTexture,
): BoundVictorianChestRig {
  const group = new THREE.Group();
  group.position.set(pos.x, 0, pos.z);

  const w = 1.12;
  const h = 0.56;
  const d = 0.76;

  // Grounding contact shadow on burgundy rug
  const shadowPlane = new THREE.Mesh(
    new THREE.PlaneGeometry(w * 1.48, d * 1.56),
    new THREE.MeshBasicMaterial({
      map: contactShadowTex,
      transparent: true,
      opacity: 0.62,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    }),
  );
  shadowPlane.rotation.x = -Math.PI / 2;
  shadowPlane.position.y = 0.022;
  group.add(shadowPlane);

  const wood1920 = new THREE.Color(0x52311c);
  const wood2022 = new THREE.Color(0x3a3736);
  const woodMat = new THREE.MeshStandardMaterial({
    color: wood1920.clone(),
    roughness: 0.6,
    metalness: 0.06,
  });

  const metal1920 = new THREE.Color(0xc59a4a);
  const metal2022 = new THREE.Color(0x6d3b23);
  const metalMat = new THREE.MeshStandardMaterial({
    color: metal1920.clone(),
    roughness: 0.3,
    metalness: 0.85,
  });

  const lockMat = new THREE.MeshStandardMaterial({
    color: 0xd4a94f,
    roughness: 0.28,
    metalness: 0.86,
    emissive: 0x3b2608,
    emissiveIntensity: 0.1,
  });

  const darkInteriorMat = new THREE.MeshStandardMaterial({
    color: 0x1d130d,
    roughness: 0.94,
  });

  const velvetCushionMat = new THREE.MeshStandardMaterial({
    color: 0x4b1d22,
    roughness: 0.9,
  });

  // Main chest hull
  const wallT = 0.07;
  const floorPanel = new THREE.Mesh(new THREE.BoxGeometry(w, 0.08, d), woodMat);
  floorPanel.position.y = 0.04;
  floorPanel.castShadow = true;
  floorPanel.receiveShadow = true;
  group.add(floorPanel);

  const frontWall = new THREE.Mesh(new THREE.BoxGeometry(w, h, wallT), woodMat);
  frontWall.position.set(0, h / 2, d / 2 - wallT / 2);
  frontWall.castShadow = true;
  frontWall.receiveShadow = true;
  const backWall = new THREE.Mesh(new THREE.BoxGeometry(w, h, wallT), woodMat);
  backWall.position.set(0, h / 2, -d / 2 + wallT / 2);
  backWall.castShadow = true;
  backWall.receiveShadow = true;
  const leftWall = new THREE.Mesh(new THREE.BoxGeometry(wallT, h, d - wallT * 2), woodMat);
  leftWall.position.set(-w / 2 + wallT / 2, h / 2, 0);
  leftWall.castShadow = true;
  leftWall.receiveShadow = true;
  const rightWall = new THREE.Mesh(new THREE.BoxGeometry(wallT, h, d - wallT * 2), woodMat);
  rightWall.position.set(w / 2 - wallT / 2, h / 2, 0);
  rightWall.castShadow = true;
  rightWall.receiveShadow = true;
  group.add(frontWall, backWall, leftWall, rightWall);

  // Dark inner recess + raised burgundy velvet tray holding the iron door key
  const innerBox = new THREE.Mesh(new THREE.BoxGeometry(w - 0.16, 0.34, d - 0.16), darkInteriorMat);
  innerBox.position.y = 0.25;
  group.add(innerBox);

  const cushion = new THREE.Mesh(new THREE.BoxGeometry(w - 0.24, 0.08, d - 0.24), velvetCushionMat);
  cushion.position.y = 0.44;
  cushion.receiveShadow = true;
  group.add(cushion);

  // Antique wrought-iron door key resting visibly on the velvet tray inside the opened chest!
  const ironDoorKey = buildVictorianKeyMesh('iron', 1.28);
  ironDoorKey.rotation.set(Math.PI / 2, 0, 0.32);
  ironDoorKey.position.set(0.02, 0.5, 0.06);
  ironDoorKey.visible = false;
  group.add(ironDoorKey);

  // Decorative brass/iron corner bands
  [-w * 0.34, w * 0.34].forEach((sx) => {
    const strap = new THREE.Mesh(new THREE.BoxGeometry(0.085, h + 0.02, d + 0.03), metalMat);
    strap.position.set(sx, h / 2, 0);
    strap.castShadow = true;
    group.add(strap);
  });

  // Small antique brass keyhole lock escutcheon on the front (+Z) face
  const lockPlate = new THREE.Mesh(new THREE.BoxGeometry(0.15, 0.18, 0.038), lockMat);
  lockPlate.position.set(0, h * 0.72, d / 2 + 0.014);
  group.add(lockPlate);

  const keyholeSlot = new THREE.Mesh(
    new THREE.BoxGeometry(0.022, 0.065, 0.044),
    darkInteriorMat,
  );
  keyholeSlot.position.set(0, h * 0.71, d / 2 + 0.018);
  group.add(keyholeSlot);

  // Articulated hinged lid (top reaches ~0.72m when closed)
  const lidPivot = new THREE.Group();
  lidPivot.position.set(0, h, -d / 2);

  const lidBase = new THREE.Mesh(new THREE.BoxGeometry(w + 0.04, 0.12, d + 0.04), woodMat);
  lidBase.position.set(0, 0.06, d / 2);
  lidBase.castShadow = true;
  lidBase.receiveShadow = true;
  lidPivot.add(lidBase);

  const lidCrown = new THREE.Mesh(new THREE.BoxGeometry(w - 0.06, 0.055, d - 0.1), woodMat);
  lidCrown.position.set(0, 0.138, d / 2);
  lidCrown.castShadow = true;
  lidCrown.receiveShadow = true;
  lidPivot.add(lidCrown);

  [-w * 0.34, w * 0.34].forEach((sx) => {
    const lidStrap = new THREE.Mesh(new THREE.BoxGeometry(0.088, 0.175, d + 0.065), metalMat);
    lidStrap.position.set(sx, 0.088, d / 2);
    lidPivot.add(lidStrap);
  });
  group.add(lidPivot);

  // --- Taut Braided Hemp Rope / Strap binding the chest closed ---
  const rope1920 = new THREE.Color(0xb89660);
  const rope2022 = new THREE.Color(0x635744);
  const hempMat = new THREE.MeshStandardMaterial({
    color: rope1920.clone(),
    roughness: 0.92,
    metalness: 0.02,
    emissive: 0x453214,
    emissiveIntensity: 0,
  });

  const tautRopeGroup = new THREE.Group();
  const ropeR = 0.023;
  // Two tight vertical-around hemp straps cinching lid & hull solidly together
  [-0.22, 0.22].forEach((rx) => {
    const frontDrop = new THREE.Mesh(
      new THREE.CylinderGeometry(ropeR, ropeR, h + 0.08, 8),
      hempMat,
    );
    frontDrop.position.set(rx, (h + 0.08) / 2 + 0.04, d / 2 + 0.022);
    frontDrop.castShadow = true;

    const backDrop = new THREE.Mesh(
      new THREE.CylinderGeometry(ropeR, ropeR, h + 0.08, 8),
      hempMat,
    );
    backDrop.position.set(rx, (h + 0.08) / 2 + 0.04, -d / 2 - 0.022);
    backDrop.castShadow = true;

    const topSpan = new THREE.Mesh(
      new THREE.CylinderGeometry(ropeR, ropeR, d + 0.06, 8),
      hempMat,
    );
    topSpan.rotation.x = Math.PI / 2;
    topSpan.position.set(rx, h + 0.172, 0);
    topSpan.castShadow = true;

    tautRopeGroup.add(frontDrop, backDrop, topSpan);
  });

  // Snug horizontal cinched hemp cord hugging all 4 flat sides of the chest waist
  const waistY = 0.34;
  const frontCord = new THREE.Mesh(
    new THREE.CylinderGeometry(ropeR, ropeR, w + 0.055, 8),
    hempMat,
  );
  frontCord.rotation.z = Math.PI / 2;
  frontCord.position.set(0, waistY, d / 2 + 0.022);
  frontCord.castShadow = true;

  const backCord = new THREE.Mesh(
    new THREE.CylinderGeometry(ropeR, ropeR, w + 0.055, 8),
    hempMat,
  );
  backCord.rotation.z = Math.PI / 2;
  backCord.position.set(0, waistY, -d / 2 - 0.022);
  backCord.castShadow = true;

  const leftCord = new THREE.Mesh(
    new THREE.CylinderGeometry(ropeR, ropeR, d + 0.055, 8),
    hempMat,
  );
  leftCord.rotation.x = Math.PI / 2;
  leftCord.position.set(-w / 2 - 0.022, waistY, 0);
  leftCord.castShadow = true;

  const rightCord = new THREE.Mesh(
    new THREE.CylinderGeometry(ropeR, ropeR, d + 0.055, 8),
    hempMat,
  );
  rightCord.rotation.x = Math.PI / 2;
  rightCord.position.set(w / 2 + 0.022, waistY, 0);
  rightCord.castShadow = true;

  tautRopeGroup.add(frontCord, backCord, leftCord, rightCord);

  // Heavy knotted tie on the front-left corner where hemp fibers visibly fray as Sol scratches!
  const knotMesh = new THREE.Mesh(new THREE.DodecahedronGeometry(0.056, 0), hempMat);
  knotMesh.position.set(-0.22, 0.34, d / 2 + 0.044);
  knotMesh.castShadow = true;
  tautRopeGroup.add(knotMesh);

  // Bristling frayed hemp tufts that emerge progressively as Sol scratches the rope
  const frayTufts: THREE.Mesh[] = [];
  const tuftGeo = new THREE.CylinderGeometry(0.004, 0.009, 0.085, 5);
  for (let i = 0; i < 8; i++) {
    const tuft = new THREE.Mesh(tuftGeo, hempMat);
    const angle = (i / 8) * Math.PI * 2;
    tuft.position.set(
      -0.22 + Math.cos(angle) * 0.042,
      0.34 + Math.sin(angle) * 0.042,
      d / 2 + 0.052,
    );
    tuft.rotation.set(0.5 + (i % 3) * 0.25, angle, 0.7);
    tuft.scale.setScalar(0.001);
    tautRopeGroup.add(tuft);
    frayTufts.push(tuft);
  }
  group.add(tautRopeGroup);

  // Loose snapped rope ends lying slack on the carpet after Sol cuts the rope
  const snappedRopeGroup = new THREE.Group();
  snappedRopeGroup.visible = false;
  [
    [
      new THREE.Vector3(-0.34, 0.03, d / 2 + 0.04),
      new THREE.Vector3(-0.56, 0.025, d / 2 + 0.16),
      new THREE.Vector3(-0.74, 0.02, d / 2 + 0.08),
    ],
    [
      new THREE.Vector3(0.24, 0.03, d / 2 + 0.04),
      new THREE.Vector3(0.42, 0.025, d / 2 + 0.18),
      new THREE.Vector3(0.62, 0.02, d / 2 + 0.12),
    ],
  ].forEach((pts) => {
    const stub = new THREE.Mesh(
      new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 12, 0.02, 6, false),
      hempMat,
    );
    stub.castShadow = true;
    snappedRopeGroup.add(stub);
  });
  group.add(snappedRopeGroup);

  // Flying hemp fiber particles when Sol scratches
  interface FiberParticle {
    mesh: THREE.Mesh;
    vx: number;
    vy: number;
    vz: number;
    age: number;
    maxAge: number;
  }
  const fiberParticles: FiberParticle[] = [];
  const fiberGeo = new THREE.BoxGeometry(0.045, 0.01, 0.012);

  const emitRopeFiberBurst = (strength = 1.0) => {
    const count = Math.round(5 * strength);
    for (let i = 0; i < count; i++) {
      const m = new THREE.Mesh(
        fiberGeo,
        new THREE.MeshBasicMaterial({
          color: i % 2 === 0 ? 0xcfae72 : 0xa1804c,
          transparent: true,
          opacity: 0.95,
        }),
      );
      m.position.set(
        -0.22 + (Math.random() - 0.5) * 0.25,
        0.28 + Math.random() * 0.18,
        d / 2 + 0.07,
      );
      group.add(m);
      fiberParticles.push({
        mesh: m,
        vx: (Math.random() - 0.5) * 1.6 * strength,
        vy: (0.9 + Math.random() * 1.4) * strength,
        vz: (0.6 + Math.random() * 1.2) * strength,
        age: 0,
        maxAge: 0.45 + Math.random() * 0.25,
      });
    }
  };

  let lidOpen = 0;
  let rattleTimer = 0;

  const triggerBlockedRattle = () => {
    rattleTimer = 0.55;
  };

  const reset = () => {
    lidOpen = 0;
    rattleTimer = 0;
    lidPivot.rotation.x = 0;
    tautRopeGroup.visible = true;
    snappedRopeGroup.visible = false;
    ironDoorKey.visible = false;
    frayTufts.forEach((ft) => ft.scale.setScalar(0.001));
    for (const fp of fiberParticles) {
      (fp.mesh.material as THREE.Material).dispose();
      group.remove(fp.mesh);
    }
    fiberParticles.length = 0;
  };

  const update = (
    ropeCut: boolean,
    opened: boolean,
    doorKeyPickedUp: boolean,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    ropeProximity = 0,
    ropeFray = 0,
    ropeScratching = false,
    lockProximity = 0,
  ) => {
    const isPast = timelineBlend < 0.5;

    woodMat.color.copy(wood1920).lerp(wood2022, timelineBlend);
    woodMat.roughness = THREE.MathUtils.lerp(0.58, 0.9, timelineBlend);

    metalMat.color.copy(metal1920).lerp(metal2022, timelineBlend);
    metalMat.roughness = THREE.MathUtils.lerp(0.28, 0.86, timelineBlend);
    metalMat.metalness = THREE.MathUtils.lerp(0.86, 0.42, timelineBlend);

    hempMat.color.copy(rope1920).lerp(rope2022, timelineBlend);

    // Rope state across both timelines
    tautRopeGroup.visible = !ropeCut;
    snappedRopeGroup.visible = ropeCut;

    if (!ropeCut) {
      const vib = ropeScratching
        ? Math.sin(elapsed * 55) * (0.012 + ropeFray * 0.014)
        : ropeProximity > 0.1 && isPast
          ? Math.sin(elapsed * 14) * 0.003
          : 0;
      tautRopeGroup.position.set(vib, vib * 0.6, 0);
      hempMat.emissiveIntensity =
        isPast ? ropeProximity * 0.24 + ropeFray * 0.25 : 0;

      // Progressive visible knot thinning & bristling fray tufts
      const knotScale = THREE.MathUtils.lerp(1.0, 0.52, ropeFray);
      knotMesh.scale.setScalar(knotScale);
      frayTufts.forEach((tuft, idx) => {
        const threshold = idx * 0.1;
        const f = THREE.MathUtils.clamp((ropeFray - threshold) / 0.25, 0, 1);
        const s = Math.max(0.001, f * 1.1);
        tuft.scale.set(s, s, s);
      });
    }

    // Update flying hemp fibers
    for (let i = fiberParticles.length - 1; i >= 0; i--) {
      const fp = fiberParticles[i];
      fp.age += dt;
      if (fp.age >= fp.maxAge) {
        (fp.mesh.material as THREE.Material).dispose();
        group.remove(fp.mesh);
        fiberParticles.splice(i, 1);
        continue;
      }
      fp.vy -= 5.8 * dt;
      fp.mesh.position.x += fp.vx * dt;
      fp.mesh.position.y = Math.max(0.02, fp.mesh.position.y + fp.vy * dt);
      fp.mesh.position.z += fp.vz * dt;
      fp.mesh.rotation.x += 9.5 * dt;
      fp.mesh.rotation.z += 7.2 * dt;
      (fp.mesh.material as THREE.MeshBasicMaterial).opacity = 1 - fp.age / fp.maxAge;
    }

    // Lid opening animation (only physically open in 2022 once Nyx unlocks it after Sol cut the rope!)
    const showOpen = opened && !isPast;
    lidOpen = THREE.MathUtils.damp(lidOpen, showOpen ? 1 : 0, 4.8, dt);

    let blockedJitter = 0;
    if (rattleTimer > 0) {
      rattleTimer = Math.max(0, rattleTimer - dt);
      const env = rattleTimer / 0.55;
      // Visible lid strain trying to lift ~6 degrees against the still-taut rope!
      blockedJitter = -Math.abs(Math.sin(elapsed * 34)) * 0.11 * env;
      tautRopeGroup.position.y += Math.sin(elapsed * 42) * 0.008 * env;
    }

    lidPivot.rotation.x = -lidOpen * 1.65 + blockedJitter;

    // Subtle brass keyhole sheen when Nyx approaches with the brass key
    lockMat.emissiveIntensity =
      !isPast && !opened && lockProximity > 0.05
        ? 0.12 + lockProximity * (0.28 + Math.sin(elapsed * 4.5) * 0.08)
        : 0.06;

    // Wrought-iron door key rests physically inside the open chest until Nyx picks it up in her mouth!
    ironDoorKey.visible = showOpen && lidOpen > 0.25 && !doorKeyPickedUp;
    if (ironDoorKey.visible) {
      const keyMat = ironDoorKey.userData.keyMaterial as THREE.MeshStandardMaterial | undefined;
      if (keyMat) {
        keyMat.emissiveIntensity = 0.14 + Math.sin(elapsed * 3.4) * 0.05 + lockProximity * 0.18;
      }
    }
  };

  return { group, emitRopeFiberBurst, triggerBlockedRattle, update, reset };
}

/**
 * Playful reactive porcelain tea set perched on the fireside coffee table:
 * clinks, shifts & tilts with spring physics when a cat trots past or lands near it!
 */
export function buildReactiveTeaSetRig(tablePos: Vec2, topY: number): ReactiveTeaSetRig {
  const group = new THREE.Group();
  group.position.set(tablePos.x + 0.19, topY, tablePos.z + 0.11);

  const pivot = new THREE.Group();
  group.add(pivot);

  interface TeaPiece {
    obj: THREE.Object3D;
    basePos: THREE.Vector3;
    baseRot: THREE.Euler;
    localScaleInv: number;
    offX: number;
    offZ: number;
    velX: number;
    velZ: number;
    tiltX: number;
    tiltZ: number;
    tiltVelX: number;
    tiltVelZ: number;
    restTiltX: number;
    restTiltZ: number;
    yawOffset: number;
  }

  let pieces: TeaPiece[] = [];
  let cooldown = 0;

  const attachLoadedTeaSet = (loaded: THREE.Group) => {
    pieces = [];
    const rootScale = Math.max(0.05, Math.abs(loaded.scale.x) || 1);
    const inv = 1 / rootScale;
    const found: THREE.Object3D[] = [];
    loaded.traverse((child) => {
      if ((child as THREE.Mesh).isMesh) {
        found.push(child);
      }
    });
    const targets = found.length > 0 ? found : [loaded];
    for (const obj of targets) {
      pieces.push({
        obj,
        basePos: obj.position.clone(),
        baseRot: obj.rotation.clone(),
        localScaleInv: obj === loaded ? 1 : inv,
        offX: 0,
        offZ: 0,
        velX: 0,
        velZ: 0,
        tiltX: 0,
        tiltZ: 0,
        tiltVelX: 0,
        tiltVelZ: 0,
        restTiltX: 0,
        restTiltZ: 0,
        yawOffset: 0,
      });
    }
  };

  const nudge = (fromX: number, fromZ: number, strength = 1.0): boolean => {
    if (cooldown > 0 || pieces.length === 0) return false;
    cooldown = 0.36;

    const dx = group.position.x - fromX;
    const dz = group.position.z - fromZ;
    const len = Math.hypot(dx, dz) || 1;
    const dirX = dx / len;
    const dirZ = dz / len;

    pieces.forEach((p, idx) => {
      const jitter = (idx % 2 === 0 ? 1 : -1) * (0.45 + (idx % 3) * 0.25);
      p.velX += (dirX * 0.22 + jitter * 0.08) * strength;
      p.velZ += (dirZ * 0.22 - jitter * 0.07) * strength;
      p.tiltVelX += (dirZ * 4.5 + jitter * 1.3) * strength;
      p.tiltVelZ += (-dirX * 4.5 + jitter * 1.1) * strength;
      p.restTiltX = THREE.MathUtils.clamp(
        p.restTiltX + (Math.random() - 0.5) * 0.14 * strength,
        -0.22,
        0.22,
      );
      p.restTiltZ = THREE.MathUtils.clamp(
        p.restTiltZ + (Math.random() - 0.5) * 0.14 * strength,
        -0.22,
        0.22,
      );
      p.yawOffset += (Math.random() - 0.5) * 0.42 * strength;
    });

    return true;
  };

  const update = (dt: number) => {
    if (cooldown > 0) cooldown = Math.max(0, cooldown - dt);
    if (pieces.length === 0) return;

    const drag = Math.exp(-7.5 * dt);
    for (const p of pieces) {
      p.offX = THREE.MathUtils.clamp(p.offX + p.velX * dt, -0.09, 0.09);
      p.offZ = THREE.MathUtils.clamp(p.offZ + p.velZ * dt, -0.075, 0.075);
      p.velX *= drag;
      p.velZ *= drag;

      const ax = -95 * (p.tiltX - p.restTiltX) - 9.5 * p.tiltVelX;
      const az = -95 * (p.tiltZ - p.restTiltZ) - 9.5 * p.tiltVelZ;
      p.tiltVelX += ax * dt;
      p.tiltVelZ += az * dt;
      p.tiltX = THREE.MathUtils.clamp(p.tiltX + p.tiltVelX * dt, -0.38, 0.38);
      p.tiltZ = THREE.MathUtils.clamp(p.tiltZ + p.tiltVelZ * dt, -0.38, 0.38);

      p.obj.position.set(
        p.basePos.x + p.offX * p.localScaleInv,
        p.basePos.y,
        p.basePos.z + p.offZ * p.localScaleInv,
      );
      p.obj.rotation.set(
        p.baseRot.x + p.tiltX,
        p.baseRot.y + p.yawOffset,
        p.baseRot.z + p.tiltZ,
      );
    }
  };

  const reset = () => {
    cooldown = 0;
    for (const p of pieces) {
      p.offX = 0;
      p.offZ = 0;
      p.velX = 0;
      p.velZ = 0;
      p.tiltX = 0;
      p.tiltZ = 0;
      p.tiltVelX = 0;
      p.tiltVelZ = 0;
      p.restTiltX = 0;
      p.restTiltZ = 0;
      p.yawOffset = 0;
      p.obj.position.copy(p.basePos);
      p.obj.rotation.copy(p.baseRot);
    }
  };

  return { group, attachLoadedTeaSet, nudge, update, reset };
}
