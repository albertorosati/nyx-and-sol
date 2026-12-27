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

export interface TerracottaVinePotRig {
  group: THREE.Group;
  update: (
    potBroken: boolean,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    proximity?: number,
    pushCharge?: number,
  ) => { justImpacted: boolean };
  reset: () => void;
}

export interface CenturyVineOvergrowthRig {
  group: THREE.Group;
  update: (potBroken: boolean, timelineBlend: number, elapsed: number, dt: number) => void;
  reset: () => void;
}

export interface WoodenBoxAndKeyRig {
  group: THREE.Group;
  update: (
    dropped: boolean,
    keyPickedUp: boolean,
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

/** Procedural texture for a small damp floor crack between walnut parquet and brick wall */
function createDampFloorCrackTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 512;
  const ctx = c.getContext('2d')!;
  ctx.clearRect(0, 0, 512, 512);

  // Subtle damp dark halo around the crack between floorboard and wall
  const damp = ctx.createRadialGradient(240, 256, 12, 240, 256, 200);
  damp.addColorStop(0, 'rgba(14, 12, 10, 0.85)');
  damp.addColorStop(0.5, 'rgba(22, 20, 17, 0.48)');
  damp.addColorStop(1, 'rgba(22, 20, 17, 0)');
  ctx.fillStyle = damp;
  ctx.fillRect(0, 0, 512, 512);

  // Crisp jagged dark parquet-mortar fissure
  ctx.strokeStyle = 'rgba(6, 5, 4, 0.96)';
  ctx.lineCap = 'round';
  ctx.lineJoin = 'round';
  ctx.lineWidth = 10;
  ctx.beginPath();
  ctx.moveTo(92, 266);
  ctx.lineTo(176, 244);
  ctx.lineTo(248, 268);
  ctx.lineTo(334, 238);
  ctx.lineTo(418, 254);
  ctx.stroke();

  // Secondary branching hairline cracks
  ctx.lineWidth = 5;
  ctx.beginPath();
  ctx.moveTo(176, 244);
  ctx.lineTo(205, 176);
  ctx.moveTo(248, 268);
  ctx.lineTo(278, 344);
  ctx.moveTo(334, 238);
  ctx.lineTo(366, 188);
  ctx.stroke();

  // Tiny hint of damp moss deep in the seam
  ctx.strokeStyle = 'rgba(34, 54, 32, 0.45)';
  ctx.lineWidth = 4;
  ctx.beginPath();
  ctx.moveTo(148, 252);
  ctx.lineTo(245, 266);
  ctx.lineTo(312, 246);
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

/** Builds a sculpted 3-lobed ivy leaf BufferGeometry for realistic instanced foliage */
function createSculptedIvyLeafGeometry(): THREE.BufferGeometry {
  const geo = new THREE.BufferGeometry();
  // Slight central V-fold gives crisp highlights & shadow depth under moonlight
  const verts = new Float32Array([
    0.0, 0.0, 0.0,         // 0: stem base
    -0.068, 0.012, 0.025,  // 1: left lower lobe
    0.0, 0.004, 0.068,     // 2: midrib center
    0.068, 0.012, 0.025,   // 3: right lower lobe
    -0.052, 0.015, 0.095,  // 4: left upper shoulder
    0.0, -0.006, 0.148,    // 5: pointed tip
    0.052, 0.015, 0.095,   // 6: right upper shoulder
  ]);
  const indices = [
    0, 1, 2,
    0, 2, 3,
    1, 4, 2,
    2, 6, 3,
    4, 5, 2,
    2, 5, 6,
  ];
  geo.setAttribute('position', new THREE.BufferAttribute(verts, 3));
  geo.setIndex(indices);
  geo.computeVertexNormals();
  return geo;
}

/**
 * Action 1 (1920 Sol): Terracotta pot holding a robust young climbing vine (ivy/wisteria) on the low side table,
 * plus a small damp floor crack at the base of the bookshelf between the parquet and brick wall.
 * - 1920 intact: warm terracotta pot with rich dark soil and vibrant young leafy vine shoots.
 * - 2022 before Sol breaks it: dusty intact pot containing only a dried dead brown twig after 100 years.
 * - After Sol pushes it off in 1920: falls onto the damp crack, shattering into terracotta shards & dark soil!
 */
export function buildTerracottaVinePotRig(
  tablePos: Vec2,
  tableTopY: number,
  crackPos: Vec2,
): TerracottaVinePotRig {
  const group = new THREE.Group();

  // 1. Small damp floor crack at the base of the bookshelf (between parquet & West brick wall)
  const crackTex = createDampFloorCrackTexture();
  const crackDecal = new THREE.Mesh(
    new THREE.PlaneGeometry(0.92, 0.78),
    new THREE.MeshBasicMaterial({
      map: crackTex,
      transparent: true,
      opacity: 0.92,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -2,
    }),
  );
  crackDecal.rotation.x = -Math.PI / 2;
  crackDecal.position.set(crackPos.x - 0.1, 0.02, crackPos.z);
  group.add(crackDecal);

  // 2. Terracotta Pot Assembly (Lathe profile with thick lip rim)
  const potGroup = new THREE.Group();
  const terra1920 = new THREE.Color(0xb85e3c);
  const terra2022 = new THREE.Color(0x7c5a4d);
  const terracottaMat = new THREE.MeshStandardMaterial({
    color: terra1920.clone(),
    roughness: 0.82,
    metalness: 0.03,
    emissive: 0x4a2410,
    emissiveIntensity: 0,
  });

  const soil1920 = new THREE.Color(0x2d1e14);
  const soil2022 = new THREE.Color(0x524941);
  const soilMat = new THREE.MeshStandardMaterial({
    color: soil1920.clone(),
    roughness: 0.97,
    metalness: 0.0,
  });

  const potPts = [
    new THREE.Vector2(0.0, 0.0),
    new THREE.Vector2(0.082, 0.0),
    new THREE.Vector2(0.118, 0.175),
    new THREE.Vector2(0.132, 0.19),
    new THREE.Vector2(0.132, 0.232),
    new THREE.Vector2(0.112, 0.232),
    new THREE.Vector2(0.102, 0.188),
    new THREE.Vector2(0.0, 0.188),
  ];
  const potBody = new THREE.Mesh(new THREE.LatheGeometry(potPts, 18), terracottaMat);
  potBody.castShadow = true;
  potBody.receiveShadow = true;
  potGroup.add(potBody);

  // Rich dark potting soil mound inside the terracotta pot
  const soilDisc = new THREE.Mesh(new THREE.CylinderGeometry(0.104, 0.095, 0.036, 14), soilMat);
  soilDisc.position.y = 0.198;
  soilDisc.receiveShadow = true;
  potGroup.add(soilDisc);

  // 2A. 1920 Live Young Robust Climber (twisting green woody stems + lush small leaves spilling over rim)
  const livePlantGroup = new THREE.Group();
  const youngStemMat = new THREE.MeshStandardMaterial({
    color: 0x3b4d2b,
    roughness: 0.86,
  });
  const liveLeafMat = new THREE.MeshStandardMaterial({
    color: 0x2e5e33,
    roughness: 0.68,
    side: THREE.DoubleSide,
  });
  const liveLeafDarkMat = new THREE.MeshStandardMaterial({
    color: 0x234a28,
    roughness: 0.72,
    side: THREE.DoubleSide,
  });
  const leafGeo = createSculptedIvyLeafGeometry();

  const youngStems = [
    [
      new THREE.Vector3(0.0, 0.2, 0.0),
      new THREE.Vector3(0.03, 0.3, 0.04),
      new THREE.Vector3(0.085, 0.36, 0.09),
      new THREE.Vector3(0.135, 0.29, 0.12),
    ],
    [
      new THREE.Vector3(-0.02, 0.2, 0.01),
      new THREE.Vector3(-0.055, 0.32, -0.03),
      new THREE.Vector3(-0.04, 0.42, -0.075),
    ],
    [
      new THREE.Vector3(0.015, 0.2, -0.02),
      new THREE.Vector3(0.065, 0.28, -0.06),
      new THREE.Vector3(0.125, 0.23, -0.095),
      new THREE.Vector3(0.155, 0.14, -0.105),
    ],
  ];
  youngStems.forEach((pts, sIdx) => {
    const curve = new THREE.CatmullRomCurve3(pts);
    const stem = new THREE.Mesh(new THREE.TubeGeometry(curve, 14, 0.011, 6, false), youngStemMat);
    stem.castShadow = true;
    livePlantGroup.add(stem);

    for (let i = 1; i <= 6; i++) {
      const t = i / 6.3;
      const p = curve.getPoint(t);
      const leaf = new THREE.Mesh(leafGeo, (i + sIdx) % 2 === 0 ? liveLeafMat : liveLeafDarkMat);
      leaf.position.copy(p);
      leaf.scale.setScalar(0.68 + (i % 3) * 0.14);
      leaf.rotation.set(0.32 + (i % 2) * 0.35, (i * 2.25) + sIdx * 1.1, (i % 2 === 0 ? 1 : -1) * 0.42);
      leaf.castShadow = true;
      livePlantGroup.add(leaf);
    }
  });
  potGroup.add(livePlantGroup);

  // 2B. 2022 Dead Withered Dry Twig (when pot was NEVER broken in 1920!)
  const deadTwigGroup = new THREE.Group();
  deadTwigGroup.visible = false;
  const deadWoodMat = new THREE.MeshStandardMaterial({
    color: 0x5c4d3e,
    roughness: 0.94,
  });
  const deadLeafMat = new THREE.MeshStandardMaterial({
    color: 0x61503a,
    roughness: 0.92,
    side: THREE.DoubleSide,
  });
  const deadCurveA = new THREE.CatmullRomCurve3([
    new THREE.Vector3(0.0, 0.2, 0.0),
    new THREE.Vector3(-0.025, 0.28, 0.02),
    new THREE.Vector3(0.02, 0.35, 0.045),
    new THREE.Vector3(0.055, 0.37, 0.03),
  ]);
  const deadCurveB = new THREE.CatmullRomCurve3([
    new THREE.Vector3(-0.012, 0.25, 0.01),
    new THREE.Vector3(-0.06, 0.31, -0.03),
    new THREE.Vector3(-0.075, 0.33, -0.055),
  ]);
  deadTwigGroup.add(
    new THREE.Mesh(new THREE.TubeGeometry(deadCurveA, 10, 0.008, 5, false), deadWoodMat),
    new THREE.Mesh(new THREE.TubeGeometry(deadCurveB, 8, 0.006, 5, false), deadWoodMat),
  );
  // Two tiny shriveled dry leaves clinging to the dead twig
  [
    { x: 0.045, y: 0.355, z: 0.038, ry: 0.8 },
    { x: -0.062, y: 0.312, z: -0.038, ry: -1.4 },
  ].forEach((dl) => {
    const shriveled = new THREE.Mesh(leafGeo, deadLeafMat);
    shriveled.position.set(dl.x, dl.y, dl.z);
    shriveled.scale.set(0.42, 0.38, 0.45);
    shriveled.rotation.set(1.05, dl.ry, 0.45);
    deadTwigGroup.add(shriveled);
  });
  potGroup.add(deadTwigGroup);

  const potStart = new THREE.Vector3(tablePos.x + 0.02, tableTopY, tablePos.z - 0.14);
  const potEnd = new THREE.Vector3(crackPos.x + 0.1, 0.09, crackPos.z + 0.06);
  potGroup.position.copy(potStart);
  group.add(potGroup);

  // 3. Shattered Terracotta Shards & Spilled Dark Soil Mound over the Damp Crack
  const brokenDebrisGroup = new THREE.Group();
  brokenDebrisGroup.position.set(crackPos.x, 0.0, crackPos.z);
  brokenDebrisGroup.visible = false;

  const spilledSoilMat = new THREE.MeshStandardMaterial({
    color: 0x261910,
    roughness: 0.98,
    metalness: 0.0,
  });
  // Dark earthy soil fan spilled directly across the damp crack
  const soilMound = new THREE.Mesh(new THREE.CylinderGeometry(0.18, 0.42, 0.055, 16), spilledSoilMat);
  soilMound.position.set(0.04, 0.024, 0.02);
  soilMound.scale.set(1.25, 1, 0.95);
  soilMound.receiveShadow = true;
  brokenDebrisGroup.add(soilMound);

  // Loose earthy clods & scattered potting soil crumbs
  const clodGeo = new THREE.DodecahedronGeometry(0.036, 0);
  [
    [-0.18, 0.022, 0.16, 1.1],
    [0.26, 0.02, -0.12, 0.95],
    [0.34, 0.018, 0.18, 0.8],
    [-0.08, 0.025, -0.22, 1.2],
    [0.14, 0.022, 0.28, 0.85],
    [0.42, 0.016, 0.02, 0.72],
    [-0.24, 0.018, -0.08, 0.9],
  ].forEach(([cx, cy, cz, cs]) => {
    const clod = new THREE.Mesh(clodGeo, spilledSoilMat);
    clod.position.set(cx, cy, cz);
    clod.scale.set(cs, cs * 0.55, cs * 0.9);
    clod.rotation.set(cx * 3, cz * 4, 0.2);
    clod.receiveShadow = true;
    brokenDebrisGroup.add(clod);
  });

  // 7 Terracotta pot shards scattered around the spilled soil
  const shardSpecs = [
    [-0.26, 0.18, 0.45, 0.11, 0.075],
    [0.18, 0.29, 1.35, 0.12, 0.08],
    [-0.14, -0.25, 2.25, 0.095, 0.062],
    [0.36, 0.09, 0.92, 0.105, 0.06],
    [0.04, -0.18, 2.75, 0.09, 0.055],
    [0.28, -0.22, 1.85, 0.085, 0.052],
    [-0.32, -0.04, 1.1, 0.08, 0.05],
  ] as const;
  shardSpecs.forEach(([sx, sz, ry, sw, sd]) => {
    const shard = new THREE.Mesh(new THREE.BoxGeometry(sw, 0.018, sd), terracottaMat);
    shard.position.set(sx, 0.024, sz);
    shard.rotation.set(0.14, ry, 0.2);
    shard.castShadow = true;
    shard.receiveShadow = true;
    brokenDebrisGroup.add(shard);
  });

  // Toppled live young vine shoot taking root into the damp crack (1920 only; swallowed by massive roots in 2022!)
  const fallenSprig = new THREE.Group();
  fallenSprig.position.set(-0.04, 0.042, 0.02);
  const sprigCurve = new THREE.CatmullRomCurve3([
    new THREE.Vector3(0.0, 0.0, 0.0),
    new THREE.Vector3(0.08, 0.04, -0.05),
    new THREE.Vector3(0.19, 0.03, -0.02),
    new THREE.Vector3(0.28, 0.015, 0.06),
  ]);
  fallenSprig.add(new THREE.Mesh(new THREE.TubeGeometry(sprigCurve, 12, 0.011, 6, false), youngStemMat));
  for (let i = 1; i <= 5; i++) {
    const lp = sprigCurve.getPoint(i / 5.4);
    const fl = new THREE.Mesh(leafGeo, i % 2 === 0 ? liveLeafMat : liveLeafDarkMat);
    fl.position.copy(lp);
    fl.scale.setScalar(0.74);
    fl.rotation.set(0.22, i * 1.45, 0.35);
    fallenSprig.add(fl);
  }
  brokenDebrisGroup.add(fallenSprig);
  group.add(brokenDebrisGroup);

  let fallT = 0;
  let impacted = false;

  const reset = () => {
    fallT = 0;
    impacted = false;
    potGroup.visible = true;
    potGroup.position.copy(potStart);
    potGroup.rotation.set(0, 0, 0);
    livePlantGroup.visible = true;
    deadTwigGroup.visible = false;
    brokenDebrisGroup.visible = false;
  };

  const update = (
    potBroken: boolean,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    proximity = 0,
    pushCharge = 0,
  ): { justImpacted: boolean } => {
    const isPast = timelineBlend < 0.5;
    let justImpacted = false;

    terracottaMat.color.copy(terra1920).lerp(terra2022, timelineBlend);
    soilMat.color.copy(soil1920).lerp(soil2022, timelineBlend);

    if (!potBroken) {
      if (fallT > 0) reset();
      potGroup.visible = true;
      livePlantGroup.visible = isPast;
      deadTwigGroup.visible = !isPast;
      brokenDebrisGroup.visible = false;

      if (isPast) {
        const sheen = proximity * (0.18 + Math.sin(elapsed * 4.5) * 0.05) + pushCharge * 0.2;
        terracottaMat.emissiveIntensity = sheen;
        const wobble = proximity * Math.sin(elapsed * 7.8) * 0.028 + pushCharge * 0.18;
        potGroup.rotation.z = wobble;
        potGroup.rotation.x = -pushCharge * 0.24;
      } else {
        terracottaMat.emissiveIntensity = 0;
        potGroup.rotation.set(0, 0, 0);
      }
      return { justImpacted: false };
    }

    terracottaMat.emissiveIntensity = 0;

    if (fallT < 1) {
      fallT = Math.min(1, fallT + dt / 0.44);
      const t = fallT;
      potGroup.visible = true;
      livePlantGroup.visible = isPast;
      deadTwigGroup.visible = false;

      potGroup.position.x = THREE.MathUtils.lerp(potStart.x, potEnd.x, t);
      potGroup.position.z = THREE.MathUtils.lerp(potStart.z, potEnd.z, t);
      const yLin = THREE.MathUtils.lerp(potStart.y, potEnd.y, t * t);
      const hop = Math.sin(t * Math.PI) * 0.18 * (1 - t * 0.5);
      potGroup.position.y = Math.max(0.08, yLin + hop);
      potGroup.rotation.set(-t * 1.75, t * 0.75, t * 0.7);

      if (fallT >= 1 && !impacted) {
        impacted = true;
        justImpacted = true;
        potGroup.visible = false;
        brokenDebrisGroup.visible = true;
      }
    }

    if (impacted) {
      potGroup.visible = false;
      brokenDebrisGroup.visible = true;
      // In 2022 the tiny fallen sprout has grown into the massive century-old vine takeover
      fallenSprig.visible = isPast;
      soilMound.visible = isPast;
    }

    return { justImpacted };
  };

  return { group, update, reset };
}

/**
 * Century-Old Creeping Vine Takeover (Room 1 · 2022 AFTER Sol breaks the terracotta pot in 1920):
 * - Atmospheric "nature reclaims the ruin" aesthetic under cold 2022 moonlight:
 *   dark gnarled mossy bark trunks & creeping roots bursting from the floor crack,
 *   wrapping the upright bookshelf, climbing across the West brick wall, embracing the portrait frame
 *   and fireplace corner, reaching the North-West arched window, and trailing fallen leaves onto the parquet.
 * - Includes 3 sturdy, organically intertwined woody climbing boughs anchored firmly to the trunk and
 *   bookshelf matching `vineLedges` exactly (zero floating pieces!).
 */
export function buildCenturyVineOvergrowthRig(
  crackPos: Vec2,
  bookshelfPos: Vec2,
  vineLedges: JumpPlatformDef[],
): CenturyVineOvergrowthRig {
  const group = new THREE.Group();
  group.visible = false;

  // Deterministic pseudo-random generator for organic gnarled botanical variety
  let seed = 19202022;
  const rand = () => {
    seed = (seed * 1664525 + 1013904223) >>> 0;
    return seed / 0xffffffff;
  };

  // Realistic nocturnal weathered bark & mossy root materials (varied roughness, dark natural hues)
  const darkBarkMat = new THREE.MeshStandardMaterial({
    color: 0x33271e,
    roughness: 0.92,
    metalness: 0.02,
  });
  const mossyBarkMat = new THREE.MeshStandardMaterial({
    color: 0x2f3626,
    roughness: 0.88,
    metalness: 0.02,
  });
  const stepWoodMat = new THREE.MeshStandardMaterial({
    color: 0x3d3225,
    roughness: 0.86,
    metalness: 0.02,
  });
  const tendrilMat = new THREE.MeshStandardMaterial({
    color: 0x283322,
    roughness: 0.85,
  });

  // Collect leaf placement transforms along every vine, branch, wall creep, and parquet floor!
  interface LeafSample {
    pos: THREE.Vector3;
    rot: THREE.Euler;
    scale: number;
    dry?: boolean;
  }
  const leafSamples: LeafSample[] = [];
  const sampleLeavesAlongCurve = (
    curve: THREE.CatmullRomCurve3,
    count: number,
    spread: number,
    scaleMin: number,
    scaleMax: number,
    radialOffset = 0.04,
  ) => {
    for (let i = 0; i < count; i++) {
      const t = (i + 0.3 + rand() * 0.45) / Math.max(1, count);
      const pt = curve.getPoint(Math.min(0.98, Math.max(0.02, t)));
      const a = rand() * Math.PI * 2;
      const r = radialOffset + rand() * spread;
      const pos = new THREE.Vector3(
        pt.x + Math.cos(a) * r,
        Math.max(0.025, pt.y + (rand() - 0.45) * spread * 1.15),
        pt.z + Math.sin(a) * r,
      );
      const rot = new THREE.Euler(
        (rand() - 0.5) * 1.25,
        rand() * Math.PI * 2,
        (rand() - 0.5) * 1.1,
      );
      leafSamples.push({
        pos,
        rot,
        scale: scaleMin + rand() * (scaleMax - scaleMin),
      });
    }
  };

  const addWoodyVine = (
    pts: THREE.Vector3[],
    radius: number,
    tubularSegs: number,
    mat: THREE.Material,
    leafCount: number,
    leafSpread = 0.14,
    scaleMin = 0.9,
    scaleMax = 1.65,
  ) => {
    const curve = new THREE.CatmullRomCurve3(pts);
    const mesh = new THREE.Mesh(new THREE.TubeGeometry(curve, tubularSegs, radius, 7, false), mat);
    mesh.castShadow = true;
    mesh.receiveShadow = true;
    group.add(mesh);
    if (leafCount > 0) {
      sampleLeavesAlongCurve(curve, leafCount, leafSpread, scaleMin, scaleMax, radius * 0.9);
    }
    return curve;
  };

  const cx = crackPos.x;
  const cz = crackPos.z;
  const bx = bookshelfPos.x;
  const bz = bookshelfPos.z;

  // 1. Massive Root Flare bursting directly out of the damp floor crack
  const rootCrown = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.24, 0.26, 9), darkBarkMat);
  rootCrown.position.set(cx - 0.06, 0.11, cz - 0.04);
  rootCrown.rotation.set(0.14, 0.35, -0.18);
  rootCrown.castShadow = true;
  rootCrown.receiveShadow = true;
  group.add(rootCrown);

  // 2. Spreading Gnarled Floor Roots creeping across the dusty parquet toward the carpet & side table
  addWoodyVine(
    [
      new THREE.Vector3(cx, 0.06, cz),
      new THREE.Vector3(cx + 0.62, 0.055, cz + 0.28),
      new THREE.Vector3(cx + 1.48, 0.04, cz + 0.65),
      new THREE.Vector3(cx + 2.38, 0.024, cz + 1.08),
    ],
    0.048,
    24,
    darkBarkMat,
    18,
    0.16,
    0.85,
    1.4,
  );
  addWoodyVine(
    [
      new THREE.Vector3(cx - 0.05, 0.06, cz - 0.08),
      new THREE.Vector3(cx + 0.78, 0.048, cz - 0.48),
      new THREE.Vector3(cx + 1.72, 0.036, cz - 0.86),
      new THREE.Vector3(cx + 2.65, 0.022, cz - 0.72),
    ],
    0.042,
    22,
    mossyBarkMat,
    16,
    0.16,
    0.8,
    1.35,
  );
  // Root curling tightly around the low side table legs
  addWoodyVine(
    [
      new THREE.Vector3(cx + 0.06, 0.055, cz + 0.06),
      new THREE.Vector3(-5.18, 0.048, -0.42),
      new THREE.Vector3(-4.96, 0.04, -0.02),
      new THREE.Vector3(-5.15, 0.032, 0.32),
      new THREE.Vector3(-4.62, 0.022, 0.48),
    ],
    0.036,
    20,
    darkBarkMat,
    14,
    0.13,
    0.75,
    1.25,
  );
  // Root reaching southward along the skirting board into the fireplace side
  addWoodyVine(
    [
      new THREE.Vector3(cx - 0.14, 0.06, cz + 0.05),
      new THREE.Vector3(-5.92, 0.055, -0.18),
      new THREE.Vector3(-5.98, 0.05, 0.42),
      new THREE.Vector3(-5.52, 0.035, 0.86),
      new THREE.Vector3(-4.95, 0.022, 1.05),
    ],
    0.042,
    22,
    darkBarkMat,
    14,
    0.15,
    0.8,
    1.35,
  );

  // 3. Thick Intertwined Primary Climbing Trunks wrapping the upright Bookshelf
  addWoodyVine(
    [
      new THREE.Vector3(cx - 0.04, 0.04, cz),
      new THREE.Vector3(bx + 0.42, 0.56, bz + 0.68),
      new THREE.Vector3(bx + 0.46, 1.06, bz + 0.48),
      new THREE.Vector3(bx + 0.44, 1.56, bz - 0.04),
      new THREE.Vector3(bx + 0.34, 2.02, bz - 0.56),
      new THREE.Vector3(-6.04, 2.52, -2.28),
    ],
    0.072,
    34,
    darkBarkMat,
    34,
    0.18,
    1.0,
    1.75,
  );
  addWoodyVine(
    [
      new THREE.Vector3(cx - 0.16, 0.04, cz - 0.14),
      new THREE.Vector3(bx + 0.36, 0.46, bz + 0.25),
      new THREE.Vector3(bx + 0.48, 0.98, bz + 0.06),
      new THREE.Vector3(bx + 0.46, 1.44, bz - 0.38),
      new THREE.Vector3(bx + 0.32, 1.98, bz - 0.72),
      new THREE.Vector3(-6.08, 2.72, -2.55),
    ],
    0.056,
    32,
    mossyBarkMat,
    28,
    0.17,
    0.95,
    1.65,
  );

  // 4. Three Sturdy, Organically-Anchored Woody Climbing Boughs (exact visual match for `vineLedges`!)
  vineLedges.forEach((ledge, idx) => {
    const lx = ledge.x;
    const ly = ledge.topY;
    const lz = ledge.z;
    const anchorX = bx + 0.28; // Firmly embedded against the bookshelf timber & primary trunk!

    // Lower structural support limb rising from the trunk underneath the bough (zero floating!)
    addWoodyVine(
      [
        new THREE.Vector3(anchorX, Math.max(0.14, ly - 0.44), lz + (idx === 0 ? -0.1 : 0.24)),
        new THREE.Vector3(lx - 0.08, ly - 0.18, lz + 0.14),
        new THREE.Vector3(lx + 0.24, ly - 0.07, lz + 0.04),
        new THREE.Vector3(lx + 0.12, ly - 0.055, lz - 0.22),
        new THREE.Vector3(anchorX, ly - 0.04, lz - 0.28),
      ],
      0.062,
      20,
      darkBarkMat,
      10,
      0.13,
      0.85,
      1.35,
    );

    // Secondary braided root wrapping across the outer rim of the climbing shelf
    addWoodyVine(
      [
        new THREE.Vector3(anchorX, ly - 0.06, lz + 0.28),
        new THREE.Vector3(lx + 0.16, ly - 0.055, lz + 0.24),
        new THREE.Vector3(lx + 0.34, ly - 0.05, lz - 0.02),
        new THREE.Vector3(lx + 0.14, ly - 0.055, lz - 0.26),
        new THREE.Vector3(anchorX, ly + 0.14, lz - 0.32),
      ],
      0.048,
      20,
      mossyBarkMat,
      12,
      0.12,
      0.8,
      1.35,
    );

    // Broad gnarled flattened woody bough stepping pad flush at y = ledge.topY (clearly readable footing!)
    const boughPad = new THREE.Mesh(new THREE.CylinderGeometry(0.41, 0.36, 0.075, 11), stepWoodMat);
    boughPad.position.set(lx - 0.03, ly - 0.038, lz);
    boughPad.scale.set(1.06, 1.0, 0.94);
    boughPad.rotation.y = idx * 0.65;
    boughPad.castShadow = true;
    boughPad.receiveShadow = true;
    group.add(boughPad);

    // Organic mossy cushion strip along the back & outer shoulder of the bough (subtle, natural)
    const mossRim = new THREE.Mesh(new THREE.CylinderGeometry(0.37, 0.34, 0.034, 10), mossyBarkMat);
    mossRim.position.set(lx - 0.07, ly - 0.015, lz + (idx % 2 === 0 ? -0.04 : 0.04));
    mossRim.scale.set(0.92, 1.0, 0.86);
    mossRim.receiveShadow = true;
    group.add(mossRim);
  });

  // 5. Dramatic Architectural Takeover: West Brick Wall, Portrait Frame, Fireplace Flank & NW Window!
  // 5A. Wrapping the West wall & embracing the antique portrait frame (x = -6.14, y = 2.66, z = -2.92)
  addWoodyVine(
    [
      new THREE.Vector3(-6.04, 1.85, -2.18),
      new THREE.Vector3(-6.12, 2.22, -2.35),
      new THREE.Vector3(-6.11, 2.15, -2.92),
      new THREE.Vector3(-6.11, 2.38, -3.56),
      new THREE.Vector3(-6.11, 3.12, -3.52),
      new THREE.Vector3(-6.11, 3.22, -2.75),
      new THREE.Vector3(-6.12, 3.05, -2.15),
    ],
    0.044,
    34,
    darkBarkMat,
    38,
    0.16,
    0.95,
    1.65,
  );
  // Diagonal tendril creeping right over the portrait corner & upper brick wall
  addWoodyVine(
    [
      new THREE.Vector3(-6.08, 2.55, -2.26),
      new THREE.Vector3(-6.11, 2.95, -2.52),
      new THREE.Vector3(-6.11, 3.42, -3.12),
      new THREE.Vector3(-6.11, 3.68, -3.95),
    ],
    0.032,
    22,
    mossyBarkMat,
    24,
    0.14,
    0.85,
    1.5,
  );

  // 5B. Crawling southward along West brick wall & embracing the Victorian fireplace flank/mantel
  addWoodyVine(
    [
      new THREE.Vector3(cx - 0.25, 0.16, cz + 0.1),
      new THREE.Vector3(-6.08, 0.72, -0.35),
      new THREE.Vector3(-6.06, 1.24, 0.18),
      new THREE.Vector3(-5.78, 1.62, 0.56),
      new THREE.Vector3(-5.48, 1.82, 0.86),
      new THREE.Vector3(-5.72, 2.35, 0.78),
      new THREE.Vector3(-6.04, 2.95, 0.52),
    ],
    0.046,
    30,
    darkBarkMat,
    34,
    0.16,
    0.9,
    1.65,
  );
  addWoodyVine(
    [
      new THREE.Vector3(-6.06, 1.24, 0.18),
      new THREE.Vector3(-5.96, 1.72, 0.28),
      new THREE.Vector3(-5.98, 2.45, -0.15),
      new THREE.Vector3(-6.08, 3.15, -0.78),
    ],
    0.03,
    20,
    mossyBarkMat,
    20,
    0.14,
    0.85,
    1.45,
  );

  // 5C. Sweeping across North-West corner above Gothic cabinet to grip the NW Gothic arched window!
  addWoodyVine(
    [
      new THREE.Vector3(-6.1, 2.85, -3.45),
      new THREE.Vector3(-6.06, 3.12, -4.45),
      new THREE.Vector3(-5.68, 3.18, -4.96),
      new THREE.Vector3(-4.92, 3.36, -4.98),
      new THREE.Vector3(-4.15, 3.62, -4.98),
      new THREE.Vector3(-3.28, 3.44, -4.98),
      new THREE.Vector3(-2.86, 2.88, -4.98),
    ],
    0.045,
    34,
    darkBarkMat,
    40,
    0.17,
    0.95,
    1.7,
  );
  // Lower vine climbing up the left jamb of the North-West window
  addWoodyVine(
    [
      new THREE.Vector3(-5.85, 2.35, -4.85),
      new THREE.Vector3(-5.22, 2.48, -4.96),
      new THREE.Vector3(-4.84, 1.95, -4.98),
      new THREE.Vector3(-4.72, 1.22, -4.98),
    ],
    0.03,
    20,
    mossyBarkMat,
    20,
    0.13,
    0.8,
    1.45,
  );

  // 6. Graceful Hanging Vine Tendrils (gently swaying in the 2022 moonlight breeze!)
  const hangingTendrils: Array<{ obj: THREE.Group; phase: number; amp: number }> = [];
  const tendrilSpecs = [
    { x: -5.42, y: 2.04, z: -0.68, len: 0.62, amp: 0.035 },
    { x: -5.44, y: 2.04, z: -2.06, len: 0.54, amp: 0.03 },
    { x: -6.04, y: 3.18, z: -2.72, len: 0.68, amp: 0.032 },
    { x: -5.52, y: 1.82, z: 0.82, len: 0.58, amp: 0.028 },
    { x: -4.82, y: 3.38, z: -4.92, len: 0.95, amp: 0.04 },
    { x: -4.08, y: 3.6, z: -4.92, len: 0.78, amp: 0.036 },
    { x: -3.22, y: 3.42, z: -4.92, len: 0.85, amp: 0.038 },
  ];
  const tendrilLeafGeo = createSculptedIvyLeafGeometry();
  const tendrilLeafMat = new THREE.MeshStandardMaterial({
    color: 0x203525,
    roughness: 0.8,
    side: THREE.DoubleSide,
  });

  tendrilSpecs.forEach((sp, idx) => {
    const pivot = new THREE.Group();
    pivot.position.set(sp.x, sp.y, sp.z);
    const pts = [
      new THREE.Vector3(0, 0, 0),
      new THREE.Vector3(0.05, -sp.len * 0.35, 0.04),
      new THREE.Vector3(-0.03, -sp.len * 0.72, 0.07),
      new THREE.Vector3(0.02, -sp.len, 0.03),
    ];
    const curve = new THREE.CatmullRomCurve3(pts);
    const stem = new THREE.Mesh(new THREE.TubeGeometry(curve, 12, 0.011, 5, false), tendrilMat);
    pivot.add(stem);

    for (let i = 1; i <= 5; i++) {
      const lp = curve.getPoint(i / 5.2);
      const lf = new THREE.Mesh(tendrilLeafGeo, tendrilLeafMat);
      lf.position.copy(lp);
      lf.scale.setScalar(0.85 + (i % 2) * 0.3);
      lf.rotation.set(0.45, idx * 1.3 + i * 2.1, (i % 2 === 0 ? 1 : -1) * 0.35);
      pivot.add(lf);
    }
    group.add(pivot);
    hangingTendrils.push({ obj: pivot, phase: idx * 1.15, amp: sp.amp });
  });

  // 7. Fallen Dark & Dried Leaves scattered naturally across the dusty parquet toward the carpet
  for (let i = 0; i < 48; i++) {
    const angle = -0.95 + rand() * 2.15;
    const dist = 0.35 + rand() * 2.95;
    const fx = Math.max(-5.95, Math.min(-2.15, cx + Math.cos(angle) * dist));
    const fz = Math.max(-3.65, Math.min(1.65, cz + Math.sin(angle) * dist));
    leafSamples.push({
      pos: new THREE.Vector3(fx, 0.024 + (i % 3) * 0.002, fz),
      rot: new THREE.Euler(0.04 * (rand() - 0.5), rand() * Math.PI * 2, 0.05 * (rand() - 0.5)),
      scale: 0.75 + rand() * 0.65,
      dry: rand() < 0.42,
    });
  }

  // 8. Build 1 high-performance InstancedMesh for all ~380 dark forest/moss leaves!
  const instLeafGeo = createSculptedIvyLeafGeometry();
  const instLeafMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    roughness: 0.82,
    metalness: 0.02,
    side: THREE.DoubleSide,
  });
  const leafInstanced = new THREE.InstancedMesh(instLeafGeo, instLeafMat, leafSamples.length);
  leafInstanced.castShadow = true;
  leafInstanced.receiveShadow = true;

  // Deep atmospheric moonlight forest/moss palette (ZERO neon/cartoon green!)
  const livePalette = [
    new THREE.Color('#192c1f'),
    new THREE.Color('#213827'),
    new THREE.Color('#28412c'),
    new THREE.Color('#15241a'),
    new THREE.Color('#303f27'),
    new THREE.Color('#3b472b'),
  ];
  const dryPalette = [
    new THREE.Color('#423726'),
    new THREE.Color('#4d3e2b'),
    new THREE.Color('#362f23'),
  ];

  const dummy = new THREE.Object3D();
  leafSamples.forEach((s, idx) => {
    dummy.position.copy(s.pos);
    dummy.rotation.copy(s.rot);
    dummy.scale.setScalar(s.scale);
    dummy.updateMatrix();
    leafInstanced.setMatrixAt(idx, dummy.matrix);
    const pal = s.dry ? dryPalette : livePalette;
    leafInstanced.setColorAt(idx, pal[idx % pal.length]);
  });
  leafInstanced.instanceMatrix.needsUpdate = true;
  if (leafInstanced.instanceColor) leafInstanced.instanceColor.needsUpdate = true;
  leafInstanced.computeBoundingSphere();
  group.add(leafInstanced);

  const reset = () => {
    group.visible = false;
  };

  const update = (potBroken: boolean, timelineBlend: number, elapsed: number, _dt: number) => {
    const visible = potBroken && timelineBlend >= 0.5;
    group.visible = visible;
    if (!visible) return;

    // Gentle nocturnal draft swaying the hanging moonlight tendrils
    for (const t of hangingTendrils) {
      t.obj.rotation.z = Math.sin(elapsed * 1.15 + t.phase) * t.amp;
      t.obj.rotation.x = Math.cos(elapsed * 0.85 + t.phase * 1.3) * t.amp * 0.7;
    }
  };

  return { group, update, reset };
}

/**
 * Action 3 (2022 Nyx): Closed antique wooden box resting solidly on the top-left edge of the upright bookshelf
 * (ZERO floating, ZERO magic beams or glowing halos!).
 * When Nyx climbs up the woody vine branches and bumps it off, it tumbles down by real gravity, breaks open on impact,
 * scatters yellowed papers across the parquet, and rolls out a small sculpted brass chest key!
 */
export function buildWoodenBoxAndKeyRig(
  bookshelfPos: Vec2,
  bookshelfTopY: number,
  landPos: Vec2,
  brassKeyPos: Vec2,
): WoodenBoxAndKeyRig {
  const group = new THREE.Group();

  // Box perched physically on the top-left (+Z, +X) edge of the upright bookshelf
  const startUpright = new THREE.Vector3(bookshelfPos.x + 0.14, bookshelfTopY, bookshelfPos.z + 0.44);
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

      boxRoot.position.set(startUpright.x + boxPushCharge * 0.09, startUpright.y, startUpright.z);
      const wobble = boxProximity * Math.sin(elapsed * 7.5) * 0.035;
      boxRoot.rotation.set(0, 0.28, -boxPushCharge * 0.24 + wobble);
      boxWoodMat.emissiveIntensity = boxProximity * 0.14 + boxPushCharge * 0.2;
      return { justImpacted: false, landed: false };
    }

    boxWoodMat.emissiveIntensity = 0;

    // Real ballistic gravity fall from the upright bookshelf top onto the parquet
    if (fallT < 1) {
      fallT = Math.min(1, fallT + dt / 0.56);
      const t = fallT;
      boxRoot.visible = true;
      boxRoot.position.x = THREE.MathUtils.lerp(startUpright.x, endPos.x, t);
      boxRoot.position.z = THREE.MathUtils.lerp(startUpright.z, endPos.z, t);
      const yLin = THREE.MathUtils.lerp(startUpright.y, 0.08, t * t);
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
