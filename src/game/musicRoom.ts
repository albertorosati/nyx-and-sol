import * as THREE from 'three';
import { getPhotogrammetryMaterial } from './assetLibrary';
import { AgeableMaterialTarget, buildVictorianKeyMesh } from './puzzleProps';
import {
  CatId,
  RoomBlueprint,
  RoomRuntimeState,
  Vec2,
  WallBox,
} from './types';

// ============================================================================
// STANZA 4 ("La Sala da Musica" · 1956 / 2056) — ALIGNED LANDMARKS & PHYSICS
// ============================================================================
export const MUSIC_WIDTH = 12.6;
export const MUSIC_DEPTH = 10.4;

// Hero Grand Piano positioned near the West arched window bay, facing South (+Z)
export const MUSIC_PIANO_CENTER: Vec2 = { x: -3.15, z: -1.25 };
export const MUSIC_KEYBOARD_POS: Vec2 = {
  x: MUSIC_PIANO_CENTER.x,
  z: MUSIC_PIANO_CENTER.z + 1.35,
};
export const MUSIC_KEYBOARD_W = 2.26;
export const MUSIC_KEYBOARD_D = 0.68;
export const MUSIC_KEYBOARD_TOP_Y = 0.96;
export const MUSIC_SOUNDBOARD_TOP_Y = 1.04;

// Piano bench in front of keyboard (1956 walkable -> 2056 collapsed into rotted parquet hole)
export const MUSIC_BENCH_POS: Vec2 = {
  x: MUSIC_PIANO_CENTER.x,
  z: MUSIC_PIANO_CENTER.z + 2.33,
};
export const MUSIC_BENCH_TOP_Y = 0.50;

// West wall arched window drapery anchor & cat-reach gold tassel (zero freestanding pole!)
export const MUSIC_CURTAIN_COL_POS: Vec2 = { x: -5.92, z: -0.20 };
export const MUSIC_TASSEL_POS: Vec2 = { x: -5.54, z: 0.54 };

// Heavy brass metronome on music stand (1956) -> rolls & wedges lid on East rim
export const MUSIC_METRONOME_START_POS: Vec2 = {
  x: MUSIC_PIANO_CENTER.x + 0.53,
  z: MUSIC_PIANO_CENTER.z + 0.89,
};
export const MUSIC_METRONOME_WEDGED_POS: Vec2 = {
  x: MUSIC_PIANO_CENTER.x + 0.99,
  z: MUSIC_PIANO_CENTER.z + 0.75,
};

// Brass door key resting inside the grand piano harp on the soundboard
export const MUSIC_KEY_POS: Vec2 = {
  x: MUSIC_PIANO_CENTER.x - 0.11,
  z: MUSIC_PIANO_CENTER.z + 0.05,
};

// Left Listening Corner: 1950s vinyl credenza + upholstered record-crate ottoman step
export const MUSIC_TURNTABLE_POS: Vec2 = { x: -5.50, z: 2.55 };
export const MUSIC_TURNTABLE_TOP_Y = 0.76;
export const MUSIC_CRATE_POS: Vec2 = { x: -4.50, z: 2.96 };
export const MUSIC_CRATE_TOP_Y = 0.42;

// East double exit door encased in a real partial wooden wall & transom window
export const MUSIC_DOOR_POS: Vec2 = { x: 5.56, z: -0.85 };

// Salon rug footprint (shared with sceneEngine paw-surface detection)
export const MUSIC_RUG_CENTER: Vec2 = { x: -1.55, z: 0.55 };
export const MUSIC_RUG_HALF_W = 3.2;
export const MUSIC_RUG_HALF_D = 2.6;

export interface MusicPlatformBox {
  x: number;
  z: number;
  w: number;
  d: number;
  topY: number;
}

export interface MusicColliderBox {
  x: number;
  z: number;
  w: number;
  d: number;
  maxY: number;
}

/** Static walkable surfaces in La Sala da Musica (present in both 1956 & 2056) */
export function getMusicStaticPlatforms(): MusicPlatformBox[] {
  return [
    // Grand piano keyboard deck (fully playable by both cats!)
    {
      x: MUSIC_KEYBOARD_POS.x,
      z: MUSIC_KEYBOARD_POS.z,
      w: MUSIC_KEYBOARD_W,
      d: MUSIC_KEYBOARD_D,
      topY: MUSIC_KEYBOARD_TOP_Y,
    },
    // West 1950s vinyl record-crate ottoman step & low Hi-Fi credenza
    {
      x: MUSIC_CRATE_POS.x,
      z: MUSIC_CRATE_POS.z,
      w: 0.88,
      d: 0.84,
      topY: MUSIC_CRATE_TOP_Y,
    },
    {
      x: MUSIC_TURNTABLE_POS.x,
      z: MUSIC_TURNTABLE_POS.z,
      w: 1.32,
      d: 1.56,
      topY: MUSIC_TURNTABLE_TOP_Y,
    },
    // Cozy North wall low sheet-music bookcase (walkable perch)
    {
      x: -0.30,
      z: -4.80,
      w: 2.08,
      d: 0.56,
      topY: 0.96,
    },
    // South-West round tea side table (decorative perch beside armchair)
    {
      x: -3.55,
      z: 4.35,
      w: 0.68,
      d: 0.68,
      topY: 0.56,
    },
  ];
}

/** Dynamic era/puzzle walkable surfaces in La Sala da Musica (zero softlocks, generous step overlap!) */
export function getMusicDynamicPlatforms(
  catId: CatId,
  state: RoomRuntimeState,
): MusicPlatformBox[] {
  const list: MusicPlatformBox[] = [];

  // 1956 ONLY: Sturdy upholstered piano bench directly in front of the keyboard
  if (catId === 'sol') {
    list.push({
      x: MUSIC_BENCH_POS.x,
      z: MUSIC_BENCH_POS.z,
      w: 1.44,
      d: 0.74,
      topY: MUSIC_BENCH_TOP_Y,
    });
  }

  // Once Sol scratches the wall-anchored gold tassel in 1956, the heavy velvet window curtain
  // cascades organically from the West arched window onto the piano's West cheek -> 2-step 2056 ramp!
  if (state.musicCurtainDropped) {
    list.push(
      {
        x: -5.18,
        z: 0.12,
        w: 1.18,
        d: 1.24,
        topY: 0.48,
      },
      {
        x: -4.46,
        z: 0.12,
        w: 1.08,
        d: 1.12,
        topY: 0.84,
      },
    );
  }

  // 2056 ONLY (once Sol wedged the brass metronome in 1956): Soundboard interior under propped lid!
  // Cleanly meets the keyboard's North edge without overlapping the playable keys!
  if (catId === 'nyx' && state.musicMetronomeWedged) {
    list.push({
      x: MUSIC_PIANO_CENTER.x - 0.01,
      z: MUSIC_PIANO_CENTER.z + 0.11,
      w: 2.02,
      d: 1.32,
      topY: MUSIC_SOUNDBOARD_TOP_Y,
    });
  }

  return list;
}

/** Solid colliders in La Sala da Musica (strictly tuned so cats never snag on piano or perimeter props!) */
export function getMusicSolidColliders(
  catId: CatId,
  state: RoomRuntimeState,
): MusicColliderBox[] {
  const px = MUSIC_PIANO_CENTER.x;
  const pz = MUSIC_PIANO_CENTER.z;
  const kx = MUSIC_KEYBOARD_POS.x;
  const kz = MUSIC_KEYBOARD_POS.z;

  const boxes: MusicColliderBox[] = [
    // Under-body / legs of the grand piano (strictly BELOW keyboard height 0.96 so cats on top never snag!)
    { x: px, z: pz + 0.10, w: 2.16, d: 2.18, maxY: 0.84 },
    // Keyboard lower hull below keybed
    { x: kx, z: kz, w: 2.18, d: 0.54, maxY: 0.82 },
    // Thin outer rear curved rim of the grand piano
    { x: px - 0.07, z: pz - 0.91, w: 2.24, d: 0.24, maxY: 1.65 },
    // Thin outer West hinged lid rim (leaves keyboard cheek completely wide open for climbing from fallen curtain!)
    { x: px - 1.21, z: pz - 0.07, w: 0.22, d: 1.72, maxY: 1.65 },
    // West turntable credenza lower hull
    { x: MUSIC_TURNTABLE_POS.x, z: MUSIC_TURNTABLE_POS.z, w: 1.20, d: 1.44, maxY: 0.64 },
    // Vintage record-crate ottoman lower hull
    { x: MUSIC_CRATE_POS.x, z: MUSIC_CRATE_POS.z, w: 0.72, d: 0.70, maxY: 0.30 },
    // North low sheet-music bookcase lower hull
    { x: -0.30, z: -4.80, w: 1.98, d: 0.48, maxY: 0.86 },
    // South-West cozy 1950s armchair (tucked snugly in SW corner, well clear of turntable path)
    { x: -4.92, z: 4.30, w: 1.02, d: 0.96, maxY: 0.96 },
    // South-West small round tea table lower hull
    { x: -3.55, z: 4.35, w: 0.54, d: 0.54, maxY: 0.46 },
    // North-East sculpted cello on wooden stand
    { x: 3.65, z: -3.55, w: 0.64, d: 0.64, maxY: 1.42 },
    // North-East potted indoor ficus/fern planter
    { x: 4.62, z: -4.42, w: 0.66, d: 0.66, maxY: 1.55 },
    // North-East brass salon floor lamp base
    { x: 4.78, z: -2.85, w: 0.44, d: 0.44, maxY: 1.85 },
    // East turned-wood coat rack beside exit door
    { x: 5.38, z: 1.52, w: 0.54, d: 0.54, maxY: 1.85 },
  ];

  // Upright wooden music stand (leggio) in 1956 (toppled flat on floor in 2056!)
  if (catId === 'sol') {
    boxes.push({ x: 2.75, z: -2.55, w: 0.46, d: 0.46, maxY: 1.25 });
  }

  // 1956 (Sol): Bench lower hull; taut strings prevent Sol from walking deep into the harp cavity
  if (catId === 'sol') {
    boxes.push(
      { x: MUSIC_BENCH_POS.x, z: MUSIC_BENCH_POS.z, w: 1.24, d: 0.56, maxY: 0.36 },
      // Taut piano strings physical barrier behind music stand (leaves keyboard totally free!)
      { x: px, z: pz - 0.01, w: 2.02, d: 1.56, maxY: 1.65 },
    );
  } else {
    // 2056 (Nyx):
    // 1. Collapsed rotted parquet hole + splintered bench directly in front of keyboard -> prevents front floor climb!
    boxes.push({ x: MUSIC_BENCH_POS.x, z: MUSIC_BENCH_POS.z - 0.16, w: 1.96, d: 1.18, maxY: 1.05 });

    // 2. If metronome was NOT wedged in 1956, the closed black lid seals the entire harp
    if (!state.musicMetronomeWedged) {
      boxes.push({ x: px, z: pz + 0.03, w: 2.24, d: 1.74, maxY: 1.65 });
    }

    // 3. Before curtain is dropped, keep the vertical piano cheeks tall enough that Nyx needs the velvet ramp
    if (!state.musicCurtainDropped) {
      boxes.push(
        { x: px - 1.23, z: kz - 0.02, w: 0.28, d: 0.82, maxY: 1.18 },
        { x: px + 1.25, z: kz - 0.02, w: 0.28, d: 0.82, maxY: 1.18 },
      );
    }
  }

  return boxes;
}

export function createMusicBlueprint(): RoomBlueprint {
  const width = MUSIC_WIDTH;
  const depth = MUSIC_DEPTH;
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
    title: 'La Sala da Musica',
    width,
    depth,
    spawnSol: { x: -1.15, z: 3.10 },
    spawnNyx: { x: 2.25, z: 2.75 },
    doorPos: { ...MUSIC_DOOR_POS },
    walls,
    // Compatibility fields
    bookshelfPos: { ...MUSIC_PIANO_CENTER },
    bookshelfTopY: MUSIC_SOUNDBOARD_TOP_Y,
    sideTablePos: { ...MUSIC_TURNTABLE_POS },
    sideTableTopY: MUSIC_TURNTABLE_TOP_Y,
    crackPos: { ...MUSIC_BENCH_POS },
    chestPos: { ...MUSIC_PIANO_CENTER },
    chestTopY: MUSIC_KEYBOARD_TOP_Y,
    woodenBoxLandPos: { x: 0, z: 0 },
    brassKeyPos: { ...MUSIC_KEY_POS },
    vineLedges: [],
  };
}

// ============================================================================
// PROCEDURAL TEXTURES (1950s Wallpaper, Concert Posters, Sheet Music & Rug)
// ============================================================================

function createMusicWallpaperTexture(maxAnisotropy: number, aged: boolean): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 512;
  const ctx = c.getContext('2d')!;

  // Base cream-ochre warm matte 1950s paper (or damp yellowed grey-beige in 2056)
  ctx.fillStyle = aged ? '#8b8374' : '#e0cfb0';
  ctx.fillRect(0, 0, 512, 512);

  // Subtle vertical silk-linen stripe texture
  for (let x = 0; x < 512; x += 32) {
    ctx.fillStyle = aged ? 'rgba(65, 58, 48, 0.14)' : 'rgba(182, 146, 94, 0.16)';
    ctx.fillRect(x, 0, 10, 512);
    ctx.fillStyle = aged ? 'rgba(110, 102, 88, 0.08)' : 'rgba(255, 246, 224, 0.22)';
    ctx.fillRect(x + 10, 0, 4, 512);
  }

  // Delicate 1950s Italian parlor diamond & rosette motif
  ctx.strokeStyle = aged ? 'rgba(92, 82, 68, 0.28)' : 'rgba(176, 134, 74, 0.32)';
  ctx.lineWidth = 1.6;
  for (let row = 0; row < 8; row++) {
    for (let col = 0; col < 8; col++) {
      const cx = col * 64 + (row % 2 === 0 ? 32 : 0);
      const cy = row * 64 + 32;
      ctx.beginPath();
      ctx.moveTo(cx, cy - 18);
      ctx.lineTo(cx + 14, cy);
      ctx.lineTo(cx, cy + 18);
      ctx.lineTo(cx - 14, cy);
      ctx.closePath();
      ctx.stroke();

      ctx.fillStyle = aged ? 'rgba(102, 92, 76, 0.22)' : 'rgba(190, 142, 72, 0.28)';
      ctx.beginPath();
      ctx.arc(cx, cy, 4.2, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  if (aged) {
    // 2056 water-drip damp stains descending from cornice
    for (let i = 0; i < 6; i++) {
      const sx = 48 + i * 86;
      const g = ctx.createRadialGradient(sx, 72 + (i % 2) * 58, 12, sx, 130 + (i % 3) * 44, 118);
      g.addColorStop(0, 'rgba(42, 39, 34, 0.58)');
      g.addColorStop(0.6, 'rgba(66, 58, 46, 0.28)');
      g.addColorStop(1, 'rgba(66, 58, 46, 0)');
      ctx.fillStyle = g;
      ctx.fillRect(0, 0, 512, 512);
    }

    // Torn wallpaper patches exposing raw grey-ochre lime plaster underneath
    const patches = [
      [
        [95, 165],
        [154, 148],
        [182, 212],
        [146, 268],
        [88, 240],
      ],
      [
        [330, 290],
        [412, 272],
        [434, 344],
        [372, 386],
        [318, 342],
      ],
      [
        [218, 60],
        [278, 52],
        [292, 112],
        [232, 126],
      ],
    ];
    for (const pts of patches) {
      // Dark curled edge shadow
      ctx.fillStyle = 'rgba(26, 22, 18, 0.55)';
      ctx.beginPath();
      pts.forEach(([px, py], i) => (i === 0 ? ctx.moveTo(px + 4, py + 4) : ctx.lineTo(px + 4, py + 4)));
      ctx.closePath();
      ctx.fill();

      // Exposed rough raw plaster
      ctx.fillStyle = '#6f6c66';
      ctx.beginPath();
      pts.forEach(([px, py], i) => (i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py)));
      ctx.closePath();
      ctx.fill();

      // Pale torn paper edge highlight
      ctx.strokeStyle = 'rgba(202, 192, 170, 0.55)';
      ctx.lineWidth = 2.4;
      ctx.stroke();
    }

    // Fine hairline plaster cracks
    ctx.strokeStyle = 'rgba(34, 30, 26, 0.55)';
    ctx.lineWidth = 1.8;
    ctx.beginPath();
    ctx.moveTo(150, 210);
    ctx.lineTo(190, 285);
    ctx.lineTo(176, 365);
    ctx.moveTo(374, 312);
    ctx.lineTo(426, 238);
    ctx.stroke();
  } else {
    // Soft warm top-to-bottom ambient tone gradient in 1956
    const warmGrad = ctx.createLinearGradient(0, 0, 0, 512);
    warmGrad.addColorStop(0, 'rgba(130, 92, 46, 0.08)');
    warmGrad.addColorStop(0.5, 'rgba(255, 240, 205, 0.06)');
    warmGrad.addColorStop(1, 'rgba(110, 72, 34, 0.14)');
    ctx.fillStyle = warmGrad;
    ctx.fillRect(0, 0, 512, 512);
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(3.2, 1.35);
  tex.anisotropy = Math.min(8, maxAnisotropy);
  return tex;
}

function createConcertPosterTexture(
  maxAnisotropy: number,
  variant: 'recital' | 'autumn' | 'portrait',
): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 320;
  const ctx = c.getContext('2d')!;

  if (variant === 'portrait') {
    // Classic warm sepia oval portrait painting
    const bg = ctx.createRadialGradient(128, 130, 24, 128, 160, 170);
    bg.addColorStop(0, '#5a3d2a');
    bg.addColorStop(1, '#241710');
    ctx.fillStyle = bg;
    ctx.fillRect(0, 0, 256, 320);

    // Stylized silhouette bust (warm painterly 1950s heirloom portrait)
    ctx.fillStyle = '#33221a';
    ctx.beginPath();
    ctx.ellipse(128, 285, 92, 85, 0, Math.PI, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#d9b58e';
    ctx.beginPath();
    ctx.ellipse(128, 138, 42, 54, 0, 0, Math.PI * 2);
    ctx.fill();
    // Soft dark hair & warm lace collar
    ctx.fillStyle = '#2d1c14';
    ctx.beginPath();
    ctx.arc(128, 120, 44, Math.PI * 0.92, Math.PI * 2.08);
    ctx.fill();
    ctx.fillStyle = '#efe2c8';
    ctx.beginPath();
    ctx.ellipse(128, 212, 34, 14, 0, 0, Math.PI * 2);
    ctx.fill();
  } else if (variant === 'recital') {
    // 1950s Italian Cream & Crimson Piano Recital Poster
    ctx.fillStyle = '#f2e4c7';
    ctx.fillRect(0, 0, 256, 320);
    ctx.strokeStyle = '#8b242c';
    ctx.lineWidth = 8;
    ctx.strokeRect(14, 14, 228, 292);
    ctx.fillStyle = '#8b242c';
    ctx.fillRect(28, 30, 200, 46);
    ctx.fillStyle = '#f8ecd4';
    ctx.font = 'bold 20px Georgia, serif';
    ctx.textAlign = 'center';
    ctx.fillText('RECITAL 1956', 128, 60);

    // Stylized piano keys graphic
    ctx.fillStyle = '#231e1b';
    ctx.fillRect(46, 108, 164, 72);
    for (let i = 0; i < 8; i++) {
      ctx.fillStyle = '#f7efe0';
      ctx.fillRect(50 + i * 20, 112, 17, 64);
    }
    for (const bi of [0, 1, 3, 4, 5]) {
      ctx.fillStyle = '#181412';
      ctx.fillRect(62 + bi * 20, 112, 11, 38);
    }

    ctx.fillStyle = '#33241c';
    ctx.font = 'italic 18px Georgia, serif';
    ctx.fillText('Notturno in Mi Minore', 128, 220);
    ctx.font = 'bold 14px Georgia, serif';
    ctx.fillStyle = '#8b242c';
    ctx.fillText('TEATRO COMUNALE', 128, 258);
    ctx.fillStyle = '#5a4332';
    ctx.font = '13px Georgia, serif';
    ctx.fillText('OTTOBRE · ORE 21', 128, 282);
  } else {
    // Vintage 1950s Teal & Ochre Autumn Concert Poster
    ctx.fillStyle = '#e9dcc0';
    ctx.fillRect(0, 0, 256, 320);
    ctx.fillStyle = '#274c52';
    ctx.fillRect(18, 18, 220, 180);
    // Golden cello silhouette motif
    ctx.fillStyle = '#d49a45';
    ctx.beginPath();
    ctx.arc(128, 134, 42, 0, Math.PI * 2);
    ctx.arc(128, 86, 26, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#274c52';
    ctx.fillRect(123, 42, 10, 118);

    ctx.fillStyle = '#274c52';
    ctx.font = 'bold 18px Georgia, serif';
    ctx.textAlign = 'center';
    ctx.fillText('CONCERTO', 128, 232);
    ctx.fillStyle = '#9c4329';
    ctx.font = 'italic 19px Georgia, serif';
    ctx.fillText("d'Autunno", 128, 258);
    ctx.fillStyle = '#4e3f30';
    ctx.font = '12px Georgia, serif';
    ctx.fillText('SALA DA MUSICA · 1956', 128, 288);
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = Math.min(8, maxAnisotropy);
  return tex;
}

function createSheetMusicTexture(maxAnisotropy: number, aged: boolean): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 384;
  const ctx = c.getContext('2d')!;

  ctx.fillStyle = aged ? '#cbb88d' : '#f6efde';
  ctx.fillRect(0, 0, 512, 384);

  if (aged) {
    const stain = ctx.createRadialGradient(380, 290, 15, 380, 290, 175);
    stain.addColorStop(0, 'rgba(92, 68, 34, 0.42)');
    stain.addColorStop(1, 'rgba(92, 68, 34, 0)');
    ctx.fillStyle = stain;
    ctx.fillRect(0, 0, 512, 384);
  }

  // Center book fold shadow
  const fold = ctx.createLinearGradient(242, 0, 270, 0);
  fold.addColorStop(0, 'rgba(30,22,14,0)');
  fold.addColorStop(0.5, 'rgba(30,22,14,0.22)');
  fold.addColorStop(1, 'rgba(30,22,14,0)');
  ctx.fillStyle = fold;
  ctx.fillRect(242, 0, 28, 384);

  // Title header
  ctx.fillStyle = aged ? '#4a3a26' : '#241a12';
  ctx.font = 'italic bold 20px Georgia, serif';
  ctx.textAlign = 'center';
  ctx.fillText('Notturno · 1956', 128, 42);
  ctx.fillText('Op. 19', 384, 42);

  // Musical staves & hand-printed notes on both pages
  ctx.strokeStyle = aged ? 'rgba(65,50,32,0.55)' : 'rgba(35,28,22,0.72)';
  ctx.lineWidth = 1.25;
  for (let page = 0; page < 2; page++) {
    const x0 = page === 0 ? 28 : 280;
    const x1 = x0 + 204;
    for (let s = 0; s < 5; s++) {
      const sy = 74 + s * 58;
      for (let l = 0; l < 5; l++) {
        ctx.beginPath();
        ctx.moveTo(x0, sy + l * 6);
        ctx.lineTo(x1, sy + l * 6);
        ctx.stroke();
      }
      ctx.fillStyle = aged ? '#3e3020' : '#1b1410';
      for (let n = 0; n < 7; n++) {
        const nx = x0 + 22 + n * 27;
        const ny = sy + ((n * 7 + s * 3 + page * 5) % 5) * 6;
        ctx.beginPath();
        ctx.ellipse(nx, ny, 4.4, 3.2, -0.35, 0, Math.PI * 2);
        ctx.fill();
        ctx.beginPath();
        ctx.moveTo(nx + 4, ny);
        ctx.lineTo(nx + 4, ny - 18);
        ctx.stroke();
      }
    }
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = Math.min(8, maxAnisotropy);
  return tex;
}

function createSalonRugTexture(maxAnisotropy: number): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 512;
  const ctx = c.getContext('2d')!;

  // Rich burgundy & warm ochre Italian 1950s salon carpet
  ctx.fillStyle = '#6c1f29';
  ctx.fillRect(0, 0, 512, 512);

  // Outer cream-ochre border frame
  ctx.strokeStyle = '#c89b56';
  ctx.lineWidth = 20;
  ctx.strokeRect(24, 24, 464, 464);

  // Secondary navy-slate floral border band
  ctx.strokeStyle = '#273041';
  ctx.lineWidth = 14;
  ctx.strokeRect(48, 48, 416, 416);

  // Inner gold fillet
  ctx.strokeStyle = '#d7b26d';
  ctx.lineWidth = 4;
  ctx.strokeRect(66, 66, 380, 380);

  // Corner floral medallions
  [
    [104, 104],
    [408, 104],
    [104, 408],
    [408, 408],
  ].forEach(([cx, cy]) => {
    ctx.fillStyle = '#b98847';
    ctx.beginPath();
    ctx.arc(cx, cy, 24, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#75232e';
    ctx.beginPath();
    ctx.arc(cx, cy, 12, 0, Math.PI * 2);
    ctx.fill();
  });

  // Central ornamental medallion
  ctx.fillStyle = '#8b2e37';
  ctx.beginPath();
  ctx.ellipse(256, 256, 134, 98, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.strokeStyle = '#d4aa62';
  ctx.lineWidth = 6;
  ctx.stroke();

  ctx.fillStyle = '#b88542';
  ctx.beginPath();
  ctx.ellipse(256, 256, 72, 52, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.fillStyle = '#531a24';
  ctx.beginPath();
  ctx.ellipse(256, 256, 34, 24, 0, 0, Math.PI * 2);
  ctx.fill();

  // Subtle woven textile grain
  for (let i = 0; i < 4200; i++) {
    const x = (i * 89) % 512;
    const y = (i * 151) % 512;
    ctx.fillStyle = i % 2 === 0 ? 'rgba(255,232,190,0.045)' : 'rgba(18,8,10,0.06)';
    ctx.fillRect(x, y, 2, 2);
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = Math.min(8, maxAnisotropy);
  return tex;
}

function createSoftLightPoolTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 256;
  const ctx = c.getContext('2d')!;
  const grad = ctx.createRadialGradient(128, 128, 12, 128, 128, 124);
  grad.addColorStop(0, 'rgba(255, 255, 255, 1)');
  grad.addColorStop(0.45, 'rgba(255, 255, 255, 0.42)');
  grad.addColorStop(0.8, 'rgba(255, 255, 255, 0.10)');
  grad.addColorStop(1, 'rgba(255, 255, 255, 0)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 256, 256);
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

/** Smooth organic grand piano curved soundboard/lid silhouette */
function createGrandPianoBodyShape(): THREE.Shape {
  const s = new THREE.Shape();
  s.moveTo(-1.14, -1.04);
  s.lineTo(1.14, -1.04);
  s.bezierCurveTo(1.18, -0.35, 0.72, 0.08, 0.48, 0.56);
  s.bezierCurveTo(0.28, 1.02, -0.02, 1.48, -0.54, 1.48);
  s.bezierCurveTo(-0.98, 1.48, -1.14, 1.12, -1.14, 0.56);
  s.lineTo(-1.14, -1.04);
  return s;
}

// ============================================================================
// PUBLIC RIG INTERFACES
// ============================================================================

export interface MusicInteractionFeedback {
  proximityTarget: string | null;
  contactTarget: string | null;
  contactCharge: number;
  tasselFray: number;
  tasselScratching: boolean;
}

export interface MusicUpdateState {
  musicCurtainDropped: boolean;
  musicMetronomeWedged: boolean;
  hasMusicKey: boolean;
  doorUnlocked: boolean;
}

export interface MusicUpdateResult {
  metronomeJustWedged: boolean;
  curtainJustDropped: boolean;
}

export interface MusicRoomRig {
  group: THREE.Group;
  ageableMaterials: AgeableMaterialTarget[];
  cobwebs: THREE.Mesh[];
  walnutMat: THREE.MeshStandardMaterial;
  pilasterMat: THREE.MeshStandardMaterial;
  emitTasselThreadBurst: (strength?: number) => void;
  pressKeyAtWorldX: (worldX: number) => number;
  triggerTurntableBump: () => void;
  triggerBrokenStringBrush: () => void;
  update: (
    state: MusicUpdateState,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    feedback: MusicInteractionFeedback,
  ) => MusicUpdateResult;
  reset: (curtainDropped: boolean, metronomeWedged: boolean) => void;
}

interface ThreadParticle {
  mesh: THREE.Mesh;
  vx: number;
  vy: number;
  vz: number;
  age: number;
  maxAge: number;
}

interface PianoKeyRig {
  mesh: THREE.Mesh;
  baseY: number;
  worldX: number;
  pressAmount: number;
}

// ============================================================================
// MAIN BUILDER: STANZA 4 ("La Sala da Musica" · 1956 / 2056)
// ============================================================================

export function buildMusicRoomRig(
  maxAnisotropy: number,
  cobwebTex: THREE.CanvasTexture,
): MusicRoomRig {
  const group = new THREE.Group();
  const ageableMaterials: AgeableMaterialTarget[] = [];
  const cobwebs: THREE.Mesh[] = [];
  const threadParticles: ThreadParticle[] = [];

  const registerAgeable = (
    mat: THREE.MeshStandardMaterial,
  ): THREE.MeshStandardMaterial => {
    ageableMaterials.push({
      mat,
      baseColor: mat.color.clone(),
      baseRoughness: mat.roughness,
    });
    return mat;
  };

  const hw = MUSIC_WIDTH / 2;
  const hd = MUSIC_DEPTH / 2;
  const wallH = 4.15;

  // Color anchors for smooth 1956 <-> 2056 aging
  const FLOOR_1956 = new THREE.Color(0xc59262);
  const FLOOR_2056 = new THREE.Color(0x5d6171);
  const WALL_1956 = new THREE.Color(0xf6efe0);
  const WALL_2056 = new THREE.Color(0x8893a6);
  const WALNUT_1956 = new THREE.Color(0x6f4325);
  const WALNUT_2056 = new THREE.Color(0x363a47);
  const PILASTER_1956 = new THREE.Color(0x845230);
  const PILASTER_2056 = new THREE.Color(0x414656);

  const parquetBundle = getPhotogrammetryMaterial('gothic_floor', maxAnisotropy, 3.8, 3.2);
  const floorMat = new THREE.MeshPhysicalMaterial({
    map: parquetBundle.map,
    normalMap: parquetBundle.normalMap,
    roughnessMap: parquetBundle.roughnessMap,
    color: FLOOR_1956.clone(),
    roughness: 0.64,
    clearcoat: 0.34,
    clearcoatRoughness: 0.36,
  });

  // Procedural 1950s Cream-Ochre Wallpaper (fresh in 1956 <-> damp-stained & torn plaster in 2056)
  const wallpaperFreshTex = createMusicWallpaperTexture(maxAnisotropy, false);
  const wallpaperAgedTex = createMusicWallpaperTexture(maxAnisotropy, true);
  const wallMat = new THREE.MeshStandardMaterial({
    map: wallpaperFreshTex,
    color: WALL_1956.clone(),
    roughness: 0.90,
    metalness: 0.02,
  });

  const walnutMat = new THREE.MeshStandardMaterial({
    color: WALNUT_1956.clone(),
    roughness: 0.56,
    metalness: 0.06,
  });
  const pilasterMat = new THREE.MeshStandardMaterial({
    color: PILASTER_1956.clone(),
    roughness: 0.52,
    metalness: 0.05,
  });
  const boiseriePanelMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0x7c4c2b,
      roughness: 0.54,
      metalness: 0.05,
    }),
  );
  const mahoganyMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0x5d2e1b,
      roughness: 0.44,
      metalness: 0.08,
    }),
  );
  const brassMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0xd9a84a,
      roughness: 0.28,
      metalness: 0.85,
    }),
  );

  const sheetFreshTex = createSheetMusicTexture(maxAnisotropy, false);
  const sheetAgedTex = createSheetMusicTexture(maxAnisotropy, true);
  const softLightTex = createSoftLightPoolTexture();

  // ==========================================================================
  // 1. PARQUET FLOOR, WARM BOISERIE + 1950s WALLPAPER WALLS, EAST DOOR WALL
  // ==========================================================================
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(MUSIC_WIDTH, MUSIC_DEPTH), floorMat);
  floor.rotation.x = -Math.PI / 2;
  floor.receiveShadow = true;
  group.add(floor);

  const slab = new THREE.Mesh(
    new THREE.BoxGeometry(MUSIC_WIDTH + 0.72, 0.36, MUSIC_DEPTH + 0.72),
    walnutMat,
  );
  // Keep slab top cleanly below y=0 parquet floor to eliminate any z-fighting!
  slab.position.set(0, -0.21, 0);
  slab.receiveShadow = true;
  group.add(slab);

  const boiserieH = 1.24;
  const upperWallH = wallH - boiserieH;

  // --- NORTH WALL (Boiserie lower band + 1950s patterned wallpaper upper band) ---
  const northLower = new THREE.Mesh(
    new THREE.BoxGeometry(MUSIC_WIDTH + 0.62, boiserieH, 0.36),
    walnutMat,
  );
  northLower.position.set(0, boiserieH / 2, -hd - 0.18);
  northLower.receiveShadow = true;

  const northUpper = new THREE.Mesh(
    new THREE.BoxGeometry(MUSIC_WIDTH + 0.62, upperWallH, 0.36),
    wallMat,
  );
  northUpper.position.set(0, boiserieH + upperWallH / 2, -hd - 0.18);
  northUpper.receiveShadow = true;

  const northBaseboard = new THREE.Mesh(
    new THREE.BoxGeometry(MUSIC_WIDTH + 0.2, 0.16, 0.08),
    mahoganyMat,
  );
  northBaseboard.position.set(0, 0.08, -hd + 0.03);
  const northChairRail = new THREE.Mesh(
    new THREE.BoxGeometry(MUSIC_WIDTH + 0.2, 0.09, 0.11),
    pilasterMat,
  );
  northChairRail.position.set(0, boiserieH, -hd + 0.045);
  const northCrown = new THREE.Mesh(
    new THREE.BoxGeometry(MUSIC_WIDTH + 0.4, 0.18, 0.20),
    walnutMat,
  );
  northCrown.position.set(0, wallH - 0.09, -hd + 0.06);
  group.add(northLower, northUpper, northBaseboard, northChairRail, northCrown);

  // Recessed wooden boiserie panels along North wall
  for (let x = -5.65; x <= 5.65; x += 1.25) {
    const outerFrame = new THREE.Mesh(new THREE.BoxGeometry(1.04, 0.84, 0.05), pilasterMat);
    outerFrame.position.set(x, 0.66, -hd + 0.02);
    const innerRecess = new THREE.Mesh(new THREE.BoxGeometry(0.84, 0.64, 0.06), boiseriePanelMat);
    innerRecess.position.set(x, 0.66, -hd + 0.025);
    group.add(outerFrame, innerRecess);
  }

  // --- WEST WALL (Boiserie lower band + 1950s patterned wallpaper upper band) ---
  const westLower = new THREE.Mesh(
    new THREE.BoxGeometry(0.36, boiserieH, MUSIC_DEPTH + 0.42),
    walnutMat,
  );
  westLower.position.set(-hw - 0.18, boiserieH / 2, 0);
  westLower.receiveShadow = true;

  const westUpper = new THREE.Mesh(
    new THREE.BoxGeometry(0.36, upperWallH, MUSIC_DEPTH + 0.42),
    wallMat,
  );
  westUpper.position.set(-hw - 0.18, boiserieH + upperWallH / 2, 0);
  westUpper.receiveShadow = true;

  const westBaseboard = new THREE.Mesh(
    new THREE.BoxGeometry(0.08, 0.16, MUSIC_DEPTH + 0.2),
    mahoganyMat,
  );
  westBaseboard.position.set(-hw + 0.03, 0.08, 0);
  const westChairRail = new THREE.Mesh(
    new THREE.BoxGeometry(0.11, 0.09, MUSIC_DEPTH + 0.2),
    pilasterMat,
  );
  westChairRail.position.set(-hw + 0.045, boiserieH, 0);
  const westCrown = new THREE.Mesh(
    new THREE.BoxGeometry(0.20, 0.18, MUSIC_DEPTH + 0.4),
    walnutMat,
  );
  westCrown.position.set(-hw + 0.06, wallH - 0.09, 0);
  group.add(westLower, westUpper, westBaseboard, westChairRail, westCrown);

  // Recessed wooden boiserie panels along West wall
  for (let z = -4.5; z <= 4.6; z += 1.3) {
    // Skip right where the hallway frosted door sits (-3.72)
    if (Math.abs(z - -3.72) < 0.72) continue;
    const outerFrame = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.84, 1.06), pilasterMat);
    outerFrame.position.set(-hw + 0.02, 0.66, z);
    const innerRecess = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.64, 0.86), boiseriePanelMat);
    innerRecess.position.set(-hw + 0.025, 0.66, z);
    group.add(outerFrame, innerRecess);
  }

  // --- LOW CUTAWAY CURBS (South & open East cutaway edges) ---
  const southCurb = new THREE.Mesh(new THREE.BoxGeometry(MUSIC_WIDTH + 0.72, 0.34, 0.36), walnutMat);
  southCurb.position.set(0, 0.17, hd + 0.18);
  const eastCurb = new THREE.Mesh(new THREE.BoxGeometry(0.36, 0.34, MUSIC_DEPTH + 0.5), walnutMat);
  eastCurb.position.set(hw + 0.18, 0.17, 0);
  group.add(southCurb, eastCurb);

  // --- REAL ARCHITECTURAL EAST EXIT DOOR WALL SECTION + TRANSOM ("Sopraluce") ---
  // Cleanly frames buildVictorianExitDoor at (hw, 0, MUSIC_DOOR_POS.z = -0.85) with a slim cutaway South pier
  // so the double oak door, brass handles, transom & red runner stay 100% readable in the 3/4 camera!
  const eastDoorWall = new THREE.Group();
  const dz = MUSIC_DOOR_POS.z; // -0.85
  const doorWallH = 3.92;
  const northPierDepth = 0.64;
  const southPierDepth = 0.38;
  const doorClearHalfW = 1.38; // cleanly hugs buildVictorianExitDoor outer jambs

  // North flanking wall pier (full height with matching boiserie + 1950s wallpaper)
  const nPz = dz - (doorClearHalfW + northPierDepth / 2);
  const nPierLower = new THREE.Mesh(new THREE.BoxGeometry(0.28, boiserieH, northPierDepth), walnutMat);
  nPierLower.position.set(hw + 0.14, boiserieH / 2, nPz);
  nPierLower.castShadow = true;
  nPierLower.receiveShadow = true;
  const nPierUpper = new THREE.Mesh(
    new THREE.BoxGeometry(0.28, doorWallH - boiserieH, northPierDepth),
    wallMat,
  );
  nPierUpper.position.set(hw + 0.14, boiserieH + (doorWallH - boiserieH) / 2, nPz);
  const nPierPanel = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.78, 0.42), boiseriePanelMat);
  nPierPanel.position.set(hw - 0.01, 0.64, nPz);
  const nPierChair = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.09, northPierDepth + 0.04), pilasterMat);
  nPierChair.position.set(hw + 0.12, boiserieH, nPz);
  eastDoorWall.add(nPierLower, nPierUpper, nPierPanel, nPierChair);

  // South flanking wall pier (slim architectural framing pier so it never blocks the door view!)
  const sPz = dz + (doorClearHalfW + southPierDepth / 2);
  const sPierLower = new THREE.Mesh(new THREE.BoxGeometry(0.28, boiserieH, southPierDepth), walnutMat);
  sPierLower.position.set(hw + 0.14, boiserieH / 2, sPz);
  const sPierUpper = new THREE.Mesh(
    new THREE.BoxGeometry(0.28, doorWallH - boiserieH, southPierDepth),
    wallMat,
  );
  sPierUpper.position.set(hw + 0.14, boiserieH + (doorWallH - boiserieH) / 2, sPz);
  const sPierChair = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.09, southPierDepth + 0.04), pilasterMat);
  sPierChair.position.set(hw + 0.12, boiserieH, sPz);
  eastDoorWall.add(sPierLower, sPierUpper, sPierChair);

  const totalDoorWallSpan = doorClearHalfW * 2 + northPierDepth + southPierDepth;
  const doorWallCenterZ = dz + (southPierDepth - northPierDepth) / 2;

  // Lit glass transom ("sopraluce") framing the arch above the double doorway (y = 3.26..3.74)
  const transomGlassMat = new THREE.MeshStandardMaterial({
    color: 0xffd79b,
    emissive: 0xffa842,
    emissiveIntensity: 0.72,
    roughness: 0.24,
  });
  const transomGlass = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.48, doorClearHalfW * 2), transomGlassMat);
  transomGlass.position.set(hw + 0.14, 3.50, dz);

  [-0.72, 0, 0.72].forEach((mz) => {
    const bar = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.50, 0.055), mahoganyMat);
    bar.position.set(hw + 0.14, 3.50, dz + mz);
    eastDoorWall.add(bar);
  });

  // Upper wall beam & cornice cap crowning the East exit door wall
  const headerTop = new THREE.Mesh(
    new THREE.BoxGeometry(0.30, 0.20, totalDoorWallSpan),
    wallMat,
  );
  headerTop.position.set(hw + 0.14, 3.84, doorWallCenterZ);
  const doorWallCornice = new THREE.Mesh(
    new THREE.BoxGeometry(0.38, 0.14, totalDoorWallSpan + 0.12),
    walnutMat,
  );
  doorWallCornice.position.set(hw + 0.14, doorWallH + 0.04, doorWallCenterZ);

  // Warm solid backing behind doorway so zero dark void leaks around the frame
  const doorBackPlate = new THREE.Mesh(
    new THREE.BoxGeometry(0.05, doorWallH, totalDoorWallSpan),
    walnutMat,
  );
  doorBackPlate.position.set(hw + 0.29, doorWallH / 2, doorWallCenterZ);

  // Warm crimson & gold entrance runner mat directly inside the East doorway
  const doormatMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x7e222c, roughness: 0.94 }),
  );
  const doormatBorderMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xc99c52, roughness: 0.88 }),
  );
  const doormatOuter = new THREE.Mesh(new THREE.BoxGeometry(1.18, 0.018, 2.02), doormatBorderMat);
  doormatOuter.position.set(hw - 0.78, 0.009, dz);
  doormatOuter.receiveShadow = true;
  const doormatInner = new THREE.Mesh(new THREE.BoxGeometry(1.04, 0.020, 1.88), doormatMat);
  doormatInner.position.set(hw - 0.78, 0.011, dz);
  doormatInner.receiveShadow = true;

  eastDoorWall.add(transomGlass, headerTop, doorWallCornice, doorBackPlate, doormatOuter, doormatInner);
  group.add(eastDoorWall);

  // ==========================================================================
  // 2. RECESSED NORTH WINDOWS (SILLS, CURTAINS, 1956 SUNBEAMS <-> 2056 MOONLIGHT & BROKEN PANES)
  // ==========================================================================
  const moonLights: THREE.PointLight[] = [];
  const sunLights: THREE.PointLight[] = [];
  const sunShaftMats: THREE.MeshBasicMaterial[] = [];
  const sunPoolMats: THREE.MeshBasicMaterial[] = [];
  const moonShaftMats: THREE.MeshBasicMaterial[] = [];
  const moonPoolMats: THREE.MeshBasicMaterial[] = [];
  const winPaneMats: THREE.MeshStandardMaterial[] = [];
  const brokenGlass2056Groups: THREE.Group[] = [];

  const sideCurtainMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x842731, roughness: 0.88 }),
  );
  const glassShardMat = new THREE.MeshPhysicalMaterial({
    color: 0xaad2f2,
    roughness: 0.14,
    metalness: 0.1,
    transparent: true,
    opacity: 0.62,
  });

  [-2.85, 2.25].forEach((wx, wIdx) => {
    const wg = new THREE.Group();
    wg.position.set(wx, 0, -hd + 0.04);

    // Deep recessed wooden window box reveal (gives genuine architectural depth!)
    const recessTop = new THREE.Mesh(new THREE.BoxGeometry(2.26, 0.16, 0.28), walnutMat);
    recessTop.position.set(0, 3.70, 0.05);
    const recessLeft = new THREE.Mesh(new THREE.BoxGeometry(0.14, 2.60, 0.28), walnutMat);
    recessLeft.position.set(-1.08, 2.42, 0.05);
    const recessRight = new THREE.Mesh(new THREE.BoxGeometry(0.14, 2.60, 0.28), walnutMat);
    recessRight.position.set(1.08, 2.42, 0.05);

    // Wide protruding wooden window sill
    const sill = new THREE.Mesh(new THREE.BoxGeometry(2.44, 0.10, 0.34), pilasterMat);
    sill.position.set(0, 1.15, 0.11);
    sill.castShadow = true;
    sill.receiveShadow = true;

    const paneMat = new THREE.MeshStandardMaterial({
      color: 0xf7cf8a,
      emissive: 0xffba5c,
      emissiveIntensity: 0.72,
      roughness: 0.18,
    });
    winPaneMats.push(paneMat);
    const pane = new THREE.Mesh(new THREE.PlaneGeometry(2.04, 2.46), paneMat);
    pane.position.set(0, 2.42, -0.02);

    // Classic 6-pane mullions inside the recessed frame
    const mV = new THREE.Mesh(new THREE.BoxGeometry(0.055, 2.48, 0.08), walnutMat);
    mV.position.set(0, 2.42, 0.04);
    const mH1 = new THREE.Mesh(new THREE.BoxGeometry(2.06, 0.055, 0.08), walnutMat);
    mH1.position.set(0, 2.88, 0.04);
    const mH2 = new THREE.Mesh(new THREE.BoxGeometry(2.06, 0.055, 0.08), walnutMat);
    mH2.position.set(0, 1.98, 0.04);

    // Wall-mounted brass drapery rod + framing side drapes on each North window
    const rod = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.018, 2.68, 8), brassMat);
    rod.rotation.z = Math.PI / 2;
    rod.position.set(0, 3.78, 0.18);
    [-1.34, 1.34].forEach((fx) => {
      const finial = new THREE.Mesh(new THREE.SphereGeometry(0.036, 8, 8), brassMat);
      finial.position.set(fx, 3.78, 0.18);
      wg.add(finial);
    });
    [-1.08, 1.08].forEach((cx) => {
      const drape = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.15, 2.55, 10), sideCurtainMat);
      drape.position.set(cx, 2.46, 0.17);
      drape.scale.set(1.15, 1, 0.65);
      drape.castShadow = true;
      wg.add(drape);
    });

    // 2056 Cracked/Broken glass pane (jagged asymmetric missing corner + delicate glass shards on sill)
    const brokenGrp = new THREE.Group();
    brokenGrp.visible = false;
    const bx = wIdx === 0 ? 0.52 : -0.52;
    const crackShape = new THREE.Shape();
    crackShape.moveTo(0, 0);
    crackShape.lineTo(0.28, -0.08);
    crackShape.lineTo(0.36, 0.24);
    crackShape.lineTo(0.12, 0.38);
    crackShape.lineTo(-0.16, 0.22);
    crackShape.lineTo(-0.22, -0.14);
    crackShape.closePath();
    const hole = new THREE.Mesh(
      new THREE.ShapeGeometry(crackShape),
      new THREE.MeshBasicMaterial({ color: 0x090f1c }),
    );
    hole.position.set(bx - 0.06, 1.48, 0.01);
    brokenGrp.add(hole);
    // Asymmetric jagged crack lines branching from the broken corner
    [
      [0.24, 0.30, 0.52, 0.82],
      [-0.12, 0.28, 0.44, -0.95],
      [0.18, -0.12, 0.36, -0.35],
    ].forEach(([cx, cy, clen, rot]) => {
      const line = new THREE.Mesh(new THREE.BoxGeometry(clen, 0.01, 0.01), glassShardMat);
      line.position.set(bx + cx * 0.6, 1.54 + cy * 0.6, 0.02);
      line.rotation.z = rot;
      brokenGrp.add(line);
    });
    // Fallen glass shards resting on the wooden sill
    [-0.15, 0.22, 0.54].forEach((sx, si) => {
      const shard = new THREE.Mesh(new THREE.ConeGeometry(0.048, 0.095, 3), glassShardMat);
      shard.rotation.set(Math.PI / 2, si * 0.9, 0.4);
      shard.position.set(sx, 1.21, 0.14 + (si % 2) * 0.05);
      brokenGrp.add(shard);
    });
    wg.add(brokenGrp);
    brokenGlass2056Groups.push(brokenGrp);

    wg.add(recessTop, recessLeft, recessRight, sill, pane, mV, mH1, mH2, rod);
    group.add(wg);

    // 1956 Warm Late-Afternoon Golden Sunbeam slanting diagonally across the parquet!
    const sl = new THREE.PointLight(0xffb55c, 2.6, 12.5, 1.45);
    sl.position.set(wx + 0.55, 2.65, -hd + 2.05);
    group.add(sl);
    sunLights.push(sl);

    const sunShaftMat = new THREE.MeshBasicMaterial({
      map: softLightTex,
      color: 0xffd286,
      transparent: true,
      opacity: 0.15,
      blending: THREE.AdditiveBlending,
      side: THREE.DoubleSide,
      depthWrite: false,
    });
    const sunShaft = new THREE.Mesh(new THREE.PlaneGeometry(2.35, 4.9), sunShaftMat);
    sunShaft.position.set(wx + 0.45, 1.72, -hd + 2.15);
    sunShaft.rotation.set(-0.68, 0, -0.18);
    group.add(sunShaft);
    sunShaftMats.push(sunShaftMat);

    const sunPoolMat = new THREE.MeshBasicMaterial({
      map: softLightTex,
      color: 0xffd68e,
      transparent: true,
      opacity: 0.26,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    });
    const sunPool = new THREE.Mesh(new THREE.PlaneGeometry(2.9, 3.5), sunPoolMat);
    sunPool.rotation.x = -Math.PI / 2;
    sunPool.position.set(wx + 0.65, 0.022, -hd + 2.85);
    group.add(sunPool);
    sunPoolMats.push(sunPoolMat);

    // 2056 Cool Blue Moonlight Shaft & Floor Pool
    const ml = new THREE.PointLight(0x82baff, 0.06, 13.5, 1.45);
    ml.position.set(wx, 2.7, -hd + 1.85);
    group.add(ml);
    moonLights.push(ml);

    const mShaftMat = new THREE.MeshBasicMaterial({
      map: softLightTex,
      color: 0x99ccff,
      transparent: true,
      opacity: 0,
      blending: THREE.AdditiveBlending,
      side: THREE.DoubleSide,
      depthWrite: false,
    });
    const mShaft = new THREE.Mesh(new THREE.PlaneGeometry(2.2, 4.5), mShaftMat);
    mShaft.position.set(wx, 1.65, -hd + 1.95);
    mShaft.rotation.x = -0.66;
    group.add(mShaft);
    moonShaftMats.push(mShaftMat);

    const mPoolMat = new THREE.MeshBasicMaterial({
      map: softLightTex,
      color: 0xaad4ff,
      transparent: true,
      opacity: 0,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    });
    const mPool = new THREE.Mesh(new THREE.PlaneGeometry(2.65, 3.3), mPoolMat);
    mPool.rotation.x = -Math.PI / 2;
    mPool.position.set(wx, 0.02, -hd + 2.65);
    group.add(mPool);
    moonPoolMats.push(mPoolMat);
  });

  // Warm floating golden dust motes drifting lazily in the late-afternoon light
  const dustCount = 44;
  const dustPos = new Float32Array(dustCount * 3);
  for (let i = 0; i < dustCount; i++) {
    dustPos[i * 3] = (Math.random() - 0.5) * 9.8;
    dustPos[i * 3 + 1] = 0.55 + Math.random() * 2.7;
    dustPos[i * 3 + 2] = -3.8 + Math.random() * 6.4;
  }
  const dustGeo = new THREE.BufferGeometry();
  dustGeo.setAttribute('position', new THREE.BufferAttribute(dustPos, 3));
  const dustMat = new THREE.PointsMaterial({
    color: 0xffe4aa,
    size: 0.055,
    transparent: true,
    opacity: 0.48,
    depthWrite: false,
    blending: THREE.AdditiveBlending,
  });
  const dustPoints = new THREE.Points(dustGeo, dustMat);
  group.add(dustPoints);

  // ==========================================================================
  // 3. NORTH BACK WALL FURNISHING: LOW SHEET-MUSIC BOOKCASE, TABLE LAMP & FRAMED ART
  // ==========================================================================
  const northBookcase = new THREE.Group();
  northBookcase.position.set(-0.30, 0, -4.80);

  const bcBody = new THREE.Mesh(new THREE.BoxGeometry(2.04, 0.90, 0.48), mahoganyMat);
  bcBody.position.y = 0.47;
  bcBody.castShadow = true;
  bcBody.receiveShadow = true;
  const bcTop = new THREE.Mesh(new THREE.BoxGeometry(2.12, 0.06, 0.54), mahoganyMat);
  bcTop.position.y = 0.93;
  bcTop.castShadow = true;
  bcTop.receiveShadow = true;
  // Recessed dark interior shelf bays
  const bcBackMat = registerAgeable(new THREE.MeshStandardMaterial({ color: 0x2d1810, roughness: 0.85 }));
  [0.28, 0.66].forEach((sy) => {
    const bay = new THREE.Mesh(new THREE.BoxGeometry(1.88, 0.30, 0.06), bcBackMat);
    bay.position.set(0, sy, 0.215);
    northBookcase.add(bay);
  });
  northBookcase.add(bcBody, bcTop);

  // Packed bound sheet-music volumes & folio binders inside the bookcase
  const bookPalette = [0x8b2832, 0x2b4d3e, 0x293b5c, 0xc49547, 0x6f3926, 0xd8c8a4, 0x5d2d45];
  const bookMats = bookPalette.map((hex) =>
    registerAgeable(new THREE.MeshStandardMaterial({ color: hex, roughness: 0.72 })),
  );
  [0.14, 0.52].forEach((shelfY, sIdx) => {
    let bx = -0.86;
    let bIdx = sIdx * 9;
    while (bx < 0.82) {
      const bw = 0.055 + (bIdx % 3) * 0.018;
      const bh = 0.22 + ((bIdx * 5) % 4) * 0.018;
      const tilt = bIdx % 7 === 0 ? 0.14 : 0;
      const book = new THREE.Mesh(new THREE.BoxGeometry(bw, bh, 0.24), bookMats[bIdx % bookMats.length]);
      book.position.set(bx + bw / 2, shelfY + bh / 2, 0.14);
      book.rotation.z = tilt;
      northBookcase.add(book);
      bx += bw + 0.018;
      bIdx++;
    }
  });

  // Lit 1950s ceramic & brass table lamp on left side of the low bookcase
  const tableLamp = new THREE.Group();
  tableLamp.position.set(-0.62, 0.96, 0.02);
  const tlBase = new THREE.Mesh(
    new THREE.CylinderGeometry(0.08, 0.12, 0.24, 12),
    registerAgeable(new THREE.MeshStandardMaterial({ color: 0x3b6359, roughness: 0.38 })),
  );
  tlBase.position.y = 0.12;
  const tlNeck = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.022, 0.10, 8), brassMat);
  tlNeck.position.y = 0.27;
  const tableLampShadeMat = new THREE.MeshStandardMaterial({
    color: 0xf7e6c4,
    emissive: 0xffa642,
    emissiveIntensity: 0.95,
    roughness: 0.72,
    side: THREE.DoubleSide,
  });
  const tlShade = new THREE.Mesh(
    new THREE.CylinderGeometry(0.11, 0.20, 0.22, 14, 1, true),
    tableLampShadeMat,
  );
  tlShade.position.y = 0.36;
  tableLamp.add(tlBase, tlNeck, tlShade);
  northBookcase.add(tableLamp);

  // Small stack of bound music books & brass metronome ornament on right of bookcase top
  const stackBook1 = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.045, 0.24), bookMats[0]);
  stackBook1.position.set(0.46, 0.985, 0.02);
  stackBook1.rotation.y = 0.18;
  const stackBook2 = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.04, 0.21), bookMats[5]);
  stackBook2.position.set(0.48, 1.028, 0.01);
  stackBook2.rotation.y = -0.24;
  northBookcase.add(stackBook1, stackBook2);
  group.add(northBookcase);

  const warmLights: THREE.PointLight[] = [];
  const sconceGlowMats: THREE.MeshStandardMaterial[] = [tableLampShadeMat];

  const bookcaseLampLight = new THREE.PointLight(0xffa94a, 2.4, 8.8, 1.55);
  bookcaseLampLight.position.set(-0.92, 1.48, -4.45);
  group.add(bookcaseLampLight);
  warmLights.push(bookcaseLampLight);

  // Warm brass wall sconces flanking the North wall
  [-4.35, 3.85].forEach((sx) => {
    const sg = new THREE.Group();
    sg.position.set(sx, 2.45, -hd + 0.10);
    const backplate = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.26, 0.05), brassMat);
    const bulbMat = new THREE.MeshStandardMaterial({
      color: 0xffdea2,
      emissive: 0xff9f3c,
      emissiveIntensity: 1.15,
      roughness: 0.25,
    });
    sconceGlowMats.push(bulbMat);
    const shade = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.075, 0.22, 10), bulbMat);
    shade.position.set(0, 0.08, 0.11);
    sg.add(backplate, shade);
    group.add(sg);

    const sl = new THREE.PointLight(0xffa748, 2.1, 8.5, 1.55);
    sl.position.set(sx, 2.52, -hd + 0.65);
    group.add(sl);
    warmLights.push(sl);
  });

  // Framed Wall Art above the North bookcase (oval gilded portrait + two 1950s concert posters)
  const portraitTex = createConcertPosterTexture(maxAnisotropy, 'portrait');
  const recitalTex = createConcertPosterTexture(maxAnisotropy, 'recital');
  const autumnTex = createConcertPosterTexture(maxAnisotropy, 'autumn');

  const ovalPortraitGroup = new THREE.Group();
  ovalPortraitGroup.position.set(-0.30, 2.84, -hd + 0.08);
  const ovalRim = new THREE.Mesh(new THREE.TorusGeometry(0.38, 0.045, 10, 24), brassMat);
  ovalRim.scale.set(0.84, 1.12, 0.6);
  const ovalCanvas = new THREE.Mesh(
    new THREE.CircleGeometry(0.36, 24),
    registerAgeable(new THREE.MeshStandardMaterial({ map: portraitTex, roughness: 0.72 })),
  );
  ovalCanvas.scale.set(0.84, 1.12, 1);
  ovalCanvas.position.z = 0.012;
  ovalPortraitGroup.add(ovalRim, ovalCanvas);
  group.add(ovalPortraitGroup);

  const buildPosterFrame = (tex: THREE.CanvasTexture): THREE.Group => {
    const fg = new THREE.Group();
    const border = new THREE.Mesh(new THREE.BoxGeometry(0.66, 0.84, 0.045), mahoganyMat);
    const art = new THREE.Mesh(
      new THREE.PlaneGeometry(0.56, 0.74),
      registerAgeable(new THREE.MeshStandardMaterial({ map: tex, roughness: 0.76 })),
    );
    art.position.z = 0.026;
    fg.add(border, art);
    return fg;
  };

  const posterLeft = buildPosterFrame(recitalTex);
  posterLeft.position.set(-1.12, 2.18, -hd + 0.08);
  group.add(posterLeft);

  // Right concert poster hangs cleanly in 1956 -> falls onto the parquet in 2056!
  const posterRightWall = buildPosterFrame(autumnTex);
  posterRightWall.position.set(0.54, 2.22, -hd + 0.08);
  group.add(posterRightWall);

  const posterRightFallen2056 = buildPosterFrame(autumnTex);
  posterRightFallen2056.position.set(0.68, 0.04, -3.95);
  posterRightFallen2056.rotation.set(-Math.PI / 2 + 0.06, 0.05, 0.42);
  posterRightFallen2056.visible = false;
  group.add(posterRightFallen2056);

  // ==========================================================================
  // 4. INTEGRATED SALON CARPET (Anchors Grand Piano & Listening Lounge!)
  // ==========================================================================
  const rugTex = createSalonRugTexture(maxAnisotropy);
  const rugMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      map: rugTex,
      roughness: 0.92,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    }),
  );
  const rug = new THREE.Mesh(
    new THREE.PlaneGeometry(MUSIC_RUG_HALF_W * 2, MUSIC_RUG_HALF_D * 2),
    rugMat,
  );
  rug.rotation.x = -Math.PI / 2;
  rug.position.set(MUSIC_RUG_CENTER.x, 0.015, MUSIC_RUG_CENTER.z);
  rug.receiveShadow = true;
  group.add(rug);

  // ==========================================================================
  // 5. HERO GRAND PIANO ("Pianoforte a coda" — Glossy Black, Playable Keys,
  //    Golden Harp, Taut vs Snapped Strings, Hinged Lid & Brass Metronome)
  // ==========================================================================
  const pianoGroup = new THREE.Group();
  pianoGroup.position.set(MUSIC_PIANO_CENTER.x, 0, MUSIC_PIANO_CENTER.z);

  const pianoLacquerMat = new THREE.MeshPhysicalMaterial({
    color: 0x141215,
    roughness: 0.14,
    metalness: 0.08,
    clearcoat: 0.92,
    clearcoatRoughness: 0.1,
  });
  const soundboardMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0xc2904a,
      roughness: 0.52,
      metalness: 0.04,
    }),
  );
  const harpGoldMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0xc89a3d,
      roughness: 0.32,
      metalness: 0.82,
    }),
  );
  const feltRedMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0x8a1c24,
      roughness: 0.92,
    }),
  );

  // Curved grand piano outer shell
  const bodyShape = createGrandPianoBodyShape();
  const bodyGeo = new THREE.ExtrudeGeometry(bodyShape, {
    depth: 0.32,
    bevelEnabled: true,
    bevelThickness: 0.02,
    bevelSize: 0.02,
    bevelSegments: 2,
  });
  bodyGeo.rotateX(-Math.PI / 2);
  const bodyMesh = new THREE.Mesh(bodyGeo, pianoLacquerMat);
  bodyMesh.position.y = 0.72;
  bodyMesh.castShadow = true;
  bodyMesh.receiveShadow = true;
  pianoGroup.add(bodyMesh);

  // Spruce soundboard recessed deck (walkable surface inside the open lid in 2056!)
  const sbShape = createGrandPianoBodyShape();
  const sbGeo = new THREE.ShapeGeometry(sbShape);
  sbGeo.rotateX(-Math.PI / 2);
  const soundboardMesh = new THREE.Mesh(sbGeo, soundboardMat);
  soundboardMesh.scale.set(0.92, 1, 0.92);
  soundboardMesh.position.set(-0.02, MUSIC_SOUNDBOARD_TOP_Y + 0.004, -0.02);
  soundboardMesh.receiveShadow = true;
  pianoGroup.add(soundboardMesh);

  // Raised perimeter rim walls around the curved back & West hinge edge
  const rimCurvePts = bodyShape.getPoints(32);
  for (let i = 0; i < rimCurvePts.length - 1; i++) {
    const a = rimCurvePts[i];
    const b = rimCurvePts[i + 1];
    if (a.y < -0.95 && b.y < -0.95) continue;
    const dx = b.x - a.x;
    const dz = -(b.y - a.y);
    const len = Math.hypot(dx, dz);
    if (len < 0.02) continue;
    const seg = new THREE.Mesh(new THREE.BoxGeometry(len + 0.02, 0.14, 0.065), pianoLacquerMat);
    seg.position.set((a.x + b.x) / 2, 1.07, -(a.y + b.y) / 2);
    seg.rotation.y = -Math.atan2(dz, dx);
    seg.castShadow = true;
    pianoGroup.add(seg);
  }

  // Golden Cast-Iron Harp Ribs & Crimson Felt Hitch Strip
  const harpBar1 = new THREE.Mesh(new THREE.BoxGeometry(0.11, 0.035, 2.02), harpGoldMat);
  harpBar1.position.set(-0.56, MUSIC_SOUNDBOARD_TOP_Y + 0.022, -0.08);
  harpBar1.rotation.y = 0.06;
  const harpBar2 = new THREE.Mesh(new THREE.BoxGeometry(0.11, 0.035, 1.72), harpGoldMat);
  harpBar2.position.set(-0.02, MUSIC_SOUNDBOARD_TOP_Y + 0.022, 0.02);
  harpBar2.rotation.y = -0.14;
  const harpBar3 = new THREE.Mesh(new THREE.BoxGeometry(0.095, 0.035, 1.18), harpGoldMat);
  harpBar3.position.set(0.50, MUSIC_SOUNDBOARD_TOP_Y + 0.022, 0.28);
  harpBar3.rotation.y = -0.22;
  const feltStrip = new THREE.Mesh(new THREE.BoxGeometry(1.94, 0.022, 0.09), feltRedMat);
  feltStrip.position.set(0, MUSIC_SOUNDBOARD_TOP_Y + 0.024, 0.86);
  pianoGroup.add(harpBar1, harpBar2, harpBar3, feltStrip);

  // Taut Golden Piano Strings (1956 ONLY)
  const tautStringsGroup = new THREE.Group();
  const stringGoldMat = new THREE.MeshStandardMaterial({
    color: 0xe6c16c,
    roughness: 0.22,
    metalness: 0.92,
  });
  for (let i = 0; i < 14; i++) {
    const t = i / 13;
    const sx = -0.92 + t * 1.76;
    const len = 1.92 - t * 0.84;
    const str = new THREE.Mesh(new THREE.CylinderGeometry(0.0045, 0.0045, len, 6), stringGoldMat);
    str.rotation.x = Math.PI / 2;
    str.position.set(sx, MUSIC_SOUNDBOARD_TOP_Y + 0.048, 0.86 - len / 2);
    tautStringsGroup.add(str);
  }
  pianoGroup.add(tautStringsGroup);

  // Snapped Curled Steel Strings (2056 ONLY — vibrate & twang as Nyx weaves through!)
  const snappedStringsGroup = new THREE.Group();
  snappedStringsGroup.visible = false;
  const snappedStringMeshes: THREE.Mesh[] = [];
  const rustyStringMat = new THREE.MeshStandardMaterial({
    color: 0x736966,
    roughness: 0.65,
    metalness: 0.72,
  });
  for (let i = 0; i < 10; i++) {
    const sx = -0.82 + i * 0.17;
    const curve = new THREE.CatmullRomCurve3([
      new THREE.Vector3(sx, MUSIC_SOUNDBOARD_TOP_Y + 0.04, 0.78),
      new THREE.Vector3(sx + (i % 2 === 0 ? 0.14 : -0.14), MUSIC_SOUNDBOARD_TOP_Y + 0.14, 0.34),
      new THREE.Vector3(sx + (i % 2 === 0 ? -0.09 : 0.12), MUSIC_SOUNDBOARD_TOP_Y + 0.24, -0.02 - (i % 3) * 0.14),
    ]);
    const mesh = new THREE.Mesh(new THREE.TubeGeometry(curve, 12, 0.0055, 6, false), rustyStringMat);
    snappedStringsGroup.add(mesh);
    snappedStringMeshes.push(mesh);
  }
  pianoGroup.add(snappedStringsGroup);

  // Brass Door Key resting inside the grand piano harp on the soundboard!
  const pianoBrassKey = buildVictorianKeyMesh('brass', 1.35);
  pianoBrassKey.position.set(
    MUSIC_KEY_POS.x - MUSIC_PIANO_CENTER.x,
    MUSIC_SOUNDBOARD_TOP_Y + 0.055,
    MUSIC_KEY_POS.z - MUSIC_PIANO_CENTER.z,
  );
  pianoBrassKey.rotation.set(0, 0.62, Math.PI / 2);
  pianoGroup.add(pianoBrassKey);

  const keyGlintLight = new THREE.PointLight(0xffd778, 0.8, 2.2, 1.8);
  keyGlintLight.position.set(
    MUSIC_KEY_POS.x - MUSIC_PIANO_CENTER.x,
    MUSIC_SOUNDBOARD_TOP_Y + 0.28,
    MUSIC_KEY_POS.z - MUSIC_PIANO_CENTER.z,
  );
  pianoGroup.add(keyGlintLight);

  // Three Sturdy Turned Piano Legs + Brass Pedal Lyre with 3 Brass Pedals
  [
    [-0.92, 0.96],
    [0.92, 0.96],
    [-0.48, -1.16],
  ].forEach(([lx, lz]) => {
    const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.072, 0.046, 0.74, 12), pianoLacquerMat);
    leg.position.set(lx, 0.37, lz);
    leg.castShadow = true;
    const caster = new THREE.Mesh(new THREE.CylinderGeometry(0.042, 0.042, 0.045, 10), brassMat);
    caster.position.set(lx, 0.025, lz);
    pianoGroup.add(leg, caster);
  });

  const lyreGroup = new THREE.Group();
  lyreGroup.position.set(0, 0, 0.66);
  [-0.14, 0.14].forEach((px) => {
    const post = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.022, 0.66, 8), pianoLacquerMat);
    post.position.set(px, 0.42, 0);
    lyreGroup.add(post);
  });
  const pedalBox = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.11, 0.14), pianoLacquerMat);
  pedalBox.position.set(0, 0.11, 0);
  lyreGroup.add(pedalBox);
  [-0.11, 0, 0.11].forEach((px) => {
    const pedal = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.024, 0.20), brassMat);
    pedal.position.set(px, 0.09, 0.10);
    lyreGroup.add(pedal);
  });
  pianoGroup.add(lyreGroup);

  // --- PLAYABLE KEYBOARD DECK (18 White Ivory Keys + 13 Black Ebony Accidentals!) ---
  const keybedLocalZ = MUSIC_KEYBOARD_POS.z - MUSIC_PIANO_CENTER.z;
  const keybedHull = new THREE.Mesh(
    new THREE.BoxGeometry(MUSIC_KEYBOARD_W + 0.12, 0.22, MUSIC_KEYBOARD_D + 0.04),
    pianoLacquerMat,
  );
  keybedHull.position.set(0, 0.80, keybedLocalZ - 0.04);
  keybedHull.castShadow = true;
  keybedHull.receiveShadow = true;
  pianoGroup.add(keybedHull);

  // Side cheeks framing the keyboard
  [-MUSIC_KEYBOARD_W / 2 - 0.04, MUSIC_KEYBOARD_W / 2 + 0.04].forEach((cx) => {
    const cheek = new THREE.Mesh(new THREE.BoxGeometry(0.10, 0.16, MUSIC_KEYBOARD_D + 0.04), pianoLacquerMat);
    cheek.position.set(cx, 0.94, keybedLocalZ - 0.02);
    cheek.castShadow = true;
    pianoGroup.add(cheek);
  });

  const whiteKeys: PianoKeyRig[] = [];
  const numWhiteKeys = 18;
  const keyPitchW = (MUSIC_KEYBOARD_W - 0.12) / numWhiteKeys;
  const ivoryMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xf7f1e1, roughness: 0.34, metalness: 0.02 }),
  );
  const ebonyKeyMat = new THREE.MeshStandardMaterial({ color: 0x161416, roughness: 0.28, metalness: 0.05 });

  const blackPattern = [true, true, false, true, true, true, false];
  for (let i = 0; i < numWhiteKeys; i++) {
    const kx = -MUSIC_KEYBOARD_W / 2 + 0.06 + (i + 0.5) * keyPitchW;
    const wkMesh = new THREE.Mesh(
      new THREE.BoxGeometry(keyPitchW - 0.012, 0.052, 0.52),
      ivoryMat,
    );
    const baseY = MUSIC_KEYBOARD_TOP_Y - 0.026;
    wkMesh.position.set(kx, baseY, keybedLocalZ + 0.05);
    wkMesh.receiveShadow = true;
    pianoGroup.add(wkMesh);
    whiteKeys.push({
      mesh: wkMesh,
      baseY,
      worldX: MUSIC_PIANO_CENTER.x + kx,
      pressAmount: 0,
    });

    if (i < numWhiteKeys - 1 && blackPattern[i % 7]) {
      const bkMesh = new THREE.Mesh(
        new THREE.BoxGeometry(keyPitchW * 0.58, 0.048, 0.31),
        ebonyKeyMat,
      );
      bkMesh.position.set(kx + keyPitchW * 0.5, MUSIC_KEYBOARD_TOP_Y + 0.008, keybedLocalZ - 0.06);
      bkMesh.castShadow = true;
      pianoGroup.add(bkMesh);
    }
  }

  // Music Stand ("Leggio") behind the keyboard holding Vintage Sheet Music
  const musicDesk = new THREE.Group();
  musicDesk.position.set(0, MUSIC_SOUNDBOARD_TOP_Y + 0.05, keybedLocalZ - 0.42);
  const deskLedge = new THREE.Mesh(new THREE.BoxGeometry(1.48, 0.036, 0.16), pianoLacquerMat);
  deskLedge.position.set(0, 0.018, 0.04);
  const deskBack = new THREE.Mesh(new THREE.BoxGeometry(1.12, 0.34, 0.026), pianoLacquerMat);
  deskBack.position.set(0, 0.17, -0.02);
  deskBack.rotation.x = -0.24;
  const sheetStandMat = new THREE.MeshStandardMaterial({
    map: sheetFreshTex,
    roughness: 0.88,
    side: THREE.DoubleSide,
  });
  const sheetStandMesh = new THREE.Mesh(new THREE.PlaneGeometry(0.68, 0.36), sheetStandMat);
  sheetStandMesh.position.set(-0.22, 0.19, 0.01);
  sheetStandMesh.rotation.x = -0.24;
  musicDesk.add(deskLedge, deskBack, sheetStandMesh);
  pianoGroup.add(musicDesk);

  // --- HEAVY BRASS METRONOME (Action 2: Rolls & Wedges Grand Piano Lid Open!) ---
  const metroStartLocal = new THREE.Vector3(
    MUSIC_METRONOME_START_POS.x - MUSIC_PIANO_CENTER.x,
    MUSIC_SOUNDBOARD_TOP_Y + 0.06,
    MUSIC_METRONOME_START_POS.z - MUSIC_PIANO_CENTER.z,
  );
  const metroWedgedLocal = new THREE.Vector3(
    MUSIC_METRONOME_WEDGED_POS.x - MUSIC_PIANO_CENTER.x,
    MUSIC_SOUNDBOARD_TOP_Y + 0.08,
    MUSIC_METRONOME_WEDGED_POS.z - MUSIC_PIANO_CENTER.z,
  );

  const metronomeGroup = new THREE.Group();
  metronomeGroup.position.copy(metroStartLocal);

  const metroBodyMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0xcf9b3e,
      roughness: 0.30,
      metalness: 0.82,
      emissive: 0x3b2404,
      emissiveIntensity: 0,
    }),
  );
  const metroBase = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.06, 0.22), mahoganyMat);
  metroBase.position.y = 0.03;
  metroBase.castShadow = true;
  const metroPyramid = new THREE.Mesh(new THREE.CylinderGeometry(0.065, 0.145, 0.38, 4), metroBodyMat);
  metroPyramid.rotation.y = Math.PI / 4;
  metroPyramid.position.y = 0.25;
  metroPyramid.castShadow = true;
  const metroFace = new THREE.Mesh(
    new THREE.PlaneGeometry(0.085, 0.26),
    new THREE.MeshStandardMaterial({ color: 0xede0c2, roughness: 0.55 }),
  );
  metroFace.position.set(0, 0.25, 0.095);
  metroFace.rotation.x = -0.18;

  const metroRodPivot = new THREE.Group();
  metroRodPivot.position.set(0, 0.13, 0.105);
  const metroRod = new THREE.Mesh(new THREE.CylinderGeometry(0.007, 0.007, 0.28, 6), brassMat);
  metroRod.position.y = 0.14;
  const metroWeight = new THREE.Mesh(new THREE.BoxGeometry(0.044, 0.042, 0.022), brassMat);
  metroWeight.position.y = 0.20;
  metroRodPivot.add(metroRod, metroWeight);

  metronomeGroup.add(metroBase, metroPyramid, metroFace, metroRodPivot);
  pianoGroup.add(metronomeGroup);

  // --- HINGED GRAND PIANO LID (Pivots Along West Edge x = -1.14!) ---
  const lidPivot = new THREE.Group();
  lidPivot.position.set(-1.14, 1.14, 0);

  const lidShape = createGrandPianoBodyShape();
  const lidGeo = new THREE.ExtrudeGeometry(lidShape, {
    depth: 0.042,
    bevelEnabled: true,
    bevelThickness: 0.01,
    bevelSize: 0.01,
    bevelSegments: 1,
  });
  lidGeo.rotateX(-Math.PI / 2);
  lidGeo.translate(1.14, 0, 0);
  const lidMesh = new THREE.Mesh(lidGeo, pianoLacquerMat);
  lidMesh.castShadow = true;
  lidMesh.receiveShadow = true;
  lidPivot.add(lidMesh);
  pianoGroup.add(lidPivot);

  // Wooden Lid Prop Stick (intact in 1956 -> snapped in half in 2056!)
  const propStick1956 = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.022, 1.38, 8), mahoganyMat);
  propStick1956.position.set(0.76, 1.56, 0.28);
  propStick1956.rotation.z = 0.24;
  propStick1956.castShadow = true;
  pianoGroup.add(propStick1956);

  const snappedStick2056 = new THREE.Group();
  snappedStick2056.visible = false;
  const stickHalfA = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.022, 0.62, 8), mahoganyMat);
  stickHalfA.rotation.z = Math.PI / 2;
  stickHalfA.rotation.y = 0.42;
  stickHalfA.position.set(1.42, 0.02, 0.25);
  const stickHalfB = new THREE.Mesh(new THREE.CylinderGeometry(0.016, 0.018, 0.56, 8), mahoganyMat);
  stickHalfB.rotation.z = Math.PI / 2;
  stickHalfB.rotation.y = -0.68;
  stickHalfB.position.set(0.82, 0.018, 0.56);
  snappedStick2056.add(stickHalfA, stickHalfB);
  pianoGroup.add(snappedStick2056);

  group.add(pianoGroup);

  // ==========================================================================
  // 6. PIANO BENCH (1956) VS ROTTED FLOOR HOLE & COLLAPSED BENCH (2056)
  // ==========================================================================
  const bench1956Group = new THREE.Group();
  bench1956Group.position.set(MUSIC_BENCH_POS.x, 0, MUSIC_BENCH_POS.z);
  const benchFrame = new THREE.Mesh(new THREE.BoxGeometry(1.32, 0.08, 0.62), pianoLacquerMat);
  benchFrame.position.y = MUSIC_BENCH_TOP_Y - 0.09;
  benchFrame.castShadow = true;
  const cushionMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x6f212b, roughness: 0.86 }),
  );
  const benchCushion = new THREE.Mesh(new THREE.BoxGeometry(1.28, 0.075, 0.58), cushionMat);
  benchCushion.position.y = MUSIC_BENCH_TOP_Y - 0.036;
  benchCushion.receiveShadow = true;
  bench1956Group.add(benchFrame, benchCushion);
  [
    [-0.56, -0.24],
    [0.56, -0.24],
    [-0.56, 0.24],
    [0.56, 0.24],
  ].forEach(([lx, lz]) => {
    const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.036, 0.026, 0.42, 8), pianoLacquerMat);
    leg.position.set(lx, 0.21, lz);
    leg.castShadow = true;
    bench1956Group.add(leg);
  });
  group.add(bench1956Group);

  // 2056 Collapsed Floor Hole & Splintered Piano Bench
  const collapsedHole2056 = new THREE.Group();
  collapsedHole2056.position.set(MUSIC_BENCH_POS.x, 0, MUSIC_BENCH_POS.z);
  collapsedHole2056.visible = false;

  const pitMat = new THREE.MeshBasicMaterial({
    color: 0x05070d,
    polygonOffset: true,
    polygonOffsetFactor: -2,
  });
  const pitMesh = new THREE.Mesh(new THREE.CircleGeometry(0.92, 16), pitMat);
  pitMesh.rotation.x = -Math.PI / 2;
  pitMesh.scale.set(1.18, 0.72, 1);
  pitMesh.position.y = 0.025;
  collapsedHole2056.add(pitMesh);

  const rimMat = new THREE.MeshStandardMaterial({ color: 0x1c1718, roughness: 0.96 });
  const rimMesh = new THREE.Mesh(new THREE.RingGeometry(0.86, 1.04, 16), rimMat);
  rimMesh.rotation.x = -Math.PI / 2;
  rimMesh.scale.set(1.18, 0.72, 1);
  rimMesh.position.y = 0.023;
  collapsedHole2056.add(rimMesh);

  const brokenWoodMat = new THREE.MeshStandardMaterial({ color: 0x382c26, roughness: 0.94 });
  [
    [-0.78, -0.22, 0.42, 0.16, 0.24, 0.18],
    [0.72, -0.18, 0.48, 0.15, -0.32, -0.22],
    [-0.44, 0.42, 0.56, 0.14, 0.16, -0.14],
    [0.42, 0.36, 0.50, 0.16, -0.25, 0.16],
  ].forEach(([bx, bz, bw, bd, ry, rz]) => {
    const plank = new THREE.Mesh(new THREE.BoxGeometry(bw, 0.036, bd), brokenWoodMat);
    plank.position.set(bx, 0.035, bz);
    plank.rotation.set(0.18, ry, rz);
    collapsedHole2056.add(plank);
  });

  const sunkenBench = new THREE.Group();
  sunkenBench.position.set(0.08, 0.08, 0.02);
  sunkenBench.rotation.set(0.36, -0.24, -0.44);
  const sFrame = new THREE.Mesh(new THREE.BoxGeometry(1.18, 0.075, 0.54), brokenWoodMat);
  const sCushion = new THREE.Mesh(new THREE.BoxGeometry(1.12, 0.06, 0.48), cushionMat);
  sCushion.position.y = 0.05;
  const sLeg1 = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.024, 0.36, 8), brokenWoodMat);
  sLeg1.position.set(-0.46, -0.16, 0.18);
  const sLeg2 = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.024, 0.36, 8), brokenWoodMat);
  sLeg2.position.set(0.46, -0.16, -0.18);
  sLeg2.rotation.z = 0.5;
  sunkenBench.add(sFrame, sCushion, sLeg1, sLeg2);
  collapsedHole2056.add(sunkenBench);
  group.add(collapsedHole2056);

  // ==========================================================================
  // 7. WEST WALL TALL ARCHED WINDOW ALCOVE & WALL-MOUNTED VELVET CURTAIN (ZERO FLOATING POLE!)
  // ==========================================================================
  const westWindowGroup = new THREE.Group();
  const westWinZ = -0.65;
  westWindowGroup.position.set(-hw + 0.04, 0, westWinZ);

  // Sculpted wooden arch reveal & deep sill sitting cleanly BELOW the y=4.06 crown cornice!
  const archFrameLeft = new THREE.Mesh(new THREE.BoxGeometry(0.28, 1.92, 0.16), walnutMat);
  archFrameLeft.position.set(0.04, 2.02, -1.04);
  const archFrameRight = new THREE.Mesh(new THREE.BoxGeometry(0.28, 1.92, 0.16), walnutMat);
  archFrameRight.position.set(0.04, 2.02, 1.04);
  const archSill = new THREE.Mesh(new THREE.BoxGeometry(0.36, 0.12, 2.38), pilasterMat);
  archSill.position.set(0.11, 1.08, 0);
  archSill.castShadow = true;
  archSill.receiveShadow = true;

  // Rounded classical arch ring crowning the West window cleanly inside the wall height (top y=3.95 < 4.15!)
  const archRing = new THREE.Mesh(
    new THREE.TorusGeometry(1.02, 0.09, 10, 24, Math.PI),
    walnutMat,
  );
  archRing.rotation.y = Math.PI / 2;
  archRing.position.set(0.08, 2.94, 0);

  // Glowing tall arched window pane (warm late-afternoon 1956 <-> cool moonlit 2056)
  const westPaneMat = new THREE.MeshStandardMaterial({
    color: 0xf7cf8a,
    emissive: 0xffba5c,
    emissiveIntensity: 0.68,
    roughness: 0.18,
  });
  winPaneMats.push(westPaneMat);

  const westRectPane = new THREE.Mesh(new THREE.PlaneGeometry(1.96, 1.88), westPaneMat);
  westRectPane.rotation.y = Math.PI / 2;
  westRectPane.position.set(0.0, 2.02, 0);

  const westArchPane = new THREE.Mesh(new THREE.CircleGeometry(0.98, 24, 0, Math.PI), westPaneMat);
  westArchPane.rotation.y = Math.PI / 2;
  westArchPane.position.set(0.0, 2.94, 0);

  // Mullions inside arched West window
  const wmV = new THREE.Mesh(new THREE.BoxGeometry(0.07, 2.82, 0.055), walnutMat);
  wmV.position.set(0.04, 2.48, 0);
  const wmH1 = new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.055, 1.98), walnutMat);
  wmH1.position.set(0.04, 2.02, 0);
  const wmH2 = new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.055, 1.98), walnutMat);
  wmH2.position.set(0.04, 2.94, 0);

  // REAL WALL-MOUNTED BRASS DRAPERY ROD & FORGED BRACKETS (anchored straight into the West wall!)
  const wallRod = new THREE.Mesh(new THREE.CylinderGeometry(0.026, 0.026, 2.86, 10), brassMat);
  wallRod.rotation.x = Math.PI / 2;
  wallRod.position.set(0.32, 3.16, 0.06);
  wallRod.castShadow = true;
  [-1.24, 1.36].forEach((bz) => {
    const bracketArm = new THREE.Mesh(new THREE.BoxGeometry(0.36, 0.05, 0.05), brassMat);
    bracketArm.position.set(0.16, 3.16, bz);
    const bracketPlate = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.18, 0.14), brassMat);
    bracketPlate.position.set(0.01, 3.16, bz);
    const finial = new THREE.Mesh(new THREE.SphereGeometry(0.054, 10, 8), brassMat);
    finial.position.set(0.32, 3.16, bz + (bz < 0 ? -0.18 : 0.18));
    westWindowGroup.add(bracketArm, bracketPlate, finial);
  });

  // Static left (North) crimson velvet framing curtain along the West arched window
  const velvetMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0x7b1d28,
      roughness: 0.88,
      metalness: 0.04,
      emissive: 0x26080c,
      emissiveIntensity: 0,
    }),
  );
  for (let i = 0; i < 3; i++) {
    const staticFold = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.15, 3.08, 10), velvetMat);
    staticFold.position.set(0.28 + (i % 2) * 0.05, 1.62, -1.18 + i * 0.14);
    staticFold.castShadow = true;
    westWindowGroup.add(staticFold);
  }

  westWindowGroup.add(
    archFrameLeft,
    archFrameRight,
    archSill,
    archRing,
    westRectPane,
    westArchPane,
    wmV,
    wmH1,
    wmH2,
    wallRod,
  );
  group.add(westWindowGroup);

  // Subtle warm sunlight / cool moonlight light from the West arched window
  const westSunLight = new THREE.PointLight(0xffb862, 1.9, 10.5, 1.5);
  westSunLight.position.set(-hw + 1.4, 2.55, westWinZ);
  group.add(westSunLight);
  sunLights.push(westSunLight);

  const westMoonLight = new THREE.PointLight(0x84baff, 0.04, 11.5, 1.5);
  westMoonLight.position.set(-hw + 1.4, 2.55, westWinZ);
  group.add(westMoonLight);
  moonLights.push(westMoonLight);

  // Interactive Right (South) Crimson Velvet Curtain hanging from the West wall rod -> drops onto piano West cheek!
  const curtainGroup = new THREE.Group();

  // Gathered upright crimson velvet drape anchored along the South side of the West arched window
  const gatheredDrapeGroup = new THREE.Group();
  for (let i = 0; i < 4; i++) {
    const fold = new THREE.Mesh(
      new THREE.CylinderGeometry(0.12, 0.16, 3.08, 10),
      velvetMat,
    );
    fold.position.set(
      -hw + 0.34 + i * 0.075,
      1.64,
      0.26 + i * 0.12,
    );
    fold.rotation.z = -0.05 + i * 0.02;
    fold.castShadow = true;
    gatheredDrapeGroup.add(fold);
  }
  curtainGroup.add(gatheredDrapeGroup);

  // Brass wall tieback hook + gold braided cord wrapping snugly around the curtain + hanging tassel (MUSIC_TASSEL_POS)
  const wallTieHook = new THREE.Mesh(new THREE.TorusGeometry(0.052, 0.014, 8, 12), brassMat);
  wallTieHook.position.set(-hw + 0.09, 1.02, 0.78);
  wallTieHook.rotation.y = Math.PI / 2;
  curtainGroup.add(wallTieHook);

  const tasselPivot = new THREE.Group();
  tasselPivot.position.set(MUSIC_TASSEL_POS.x, 0.64, MUSIC_TASSEL_POS.z);

  const tasselGoldMat = new THREE.MeshStandardMaterial({
    color: 0xe6bc5c,
    roughness: 0.46,
    metalness: 0.48,
    emissive: 0x4a3108,
    emissiveIntensity: 0,
  });
  const cordCurve = new THREE.CatmullRomCurve3([
    new THREE.Vector3(-0.62, 0.38, 0.24),
    new THREE.Vector3(-0.18, 0.26, -0.04),
    new THREE.Vector3(-0.04, 0.12, 0.02),
    new THREE.Vector3(0, 0, 0),
  ]);
  const tiebackCord = new THREE.Mesh(
    new THREE.TubeGeometry(cordCurve, 12, 0.022, 8, false),
    tasselGoldMat,
  );
  const tasselKnot = new THREE.Mesh(new THREE.SphereGeometry(0.046, 10, 8), tasselGoldMat);
  tasselKnot.position.set(0, -0.04, 0);
  const tasselSkirt = new THREE.Mesh(new THREE.ConeGeometry(0.066, 0.22, 12), tasselGoldMat);
  tasselSkirt.position.set(0, -0.17, 0);
  tasselPivot.add(tiebackCord, tasselKnot, tasselSkirt);
  curtainGroup.add(tasselPivot);

  // Fallen Heavy Velvet Drape Ramp (drapes organically from the West arched window rod onto the piano's West cheek!)
  const fallenDrapeGroup = new THREE.Group();
  fallenDrapeGroup.visible = false;

  // Step 1: Heavy bunched crimson velvet folds billowing onto parquet beside the West window (x = -5.18, z = 0.12, topY = 0.48)
  const foldStep1 = new THREE.Mesh(new THREE.BoxGeometry(1.12, 0.48, 1.16), velvetMat);
  foldStep1.position.set(-5.18, 0.24, 0.12);
  foldStep1.castShadow = true;
  foldStep1.receiveShadow = true;
  fallenDrapeGroup.add(foldStep1);
  for (let i = 0; i < 4; i++) {
    const ridge = new THREE.Mesh(new THREE.CylinderGeometry(0.10, 0.115, 1.14, 10), velvetMat);
    ridge.rotation.x = Math.PI / 2;
    ridge.position.set(-5.54 + i * 0.24, 0.44, 0.12);
    fallenDrapeGroup.add(ridge);
  }

  // Step 2: Velvet draped solidly up onto the grand piano's West cheek (x = -4.46, z = 0.12, topY = 0.84)
  const foldStep2 = new THREE.Mesh(new THREE.BoxGeometry(1.02, 0.84, 1.04), velvetMat);
  foldStep2.position.set(-4.46, 0.42, 0.12);
  foldStep2.castShadow = true;
  foldStep2.receiveShadow = true;
  fallenDrapeGroup.add(foldStep2);
  for (let i = 0; i < 3; i++) {
    const ridge = new THREE.Mesh(new THREE.CylinderGeometry(0.09, 0.10, 1.02, 10), velvetMat);
    ridge.rotation.x = Math.PI / 2;
    ridge.position.set(-4.74 + i * 0.26, 0.80, 0.12);
    fallenDrapeGroup.add(ridge);
  }

  // Sweeping velvet fabric connecting the West wall brass rod organically down onto the piano flank!
  const swoopCurveA = new THREE.CatmullRomCurve3([
    new THREE.Vector3(-hw + 0.34, 3.14, 0.42),
    new THREE.Vector3(-5.64, 2.02, 0.24),
    new THREE.Vector3(-5.15, 0.78, 0.14),
    new THREE.Vector3(-4.36, 0.86, 0.12),
  ]);
  const drapeSwoopA = new THREE.Mesh(
    new THREE.TubeGeometry(swoopCurveA, 20, 0.18, 10, false),
    velvetMat,
  );
  drapeSwoopA.scale.set(1, 1, 1.55);
  drapeSwoopA.castShadow = true;

  const swoopCurveB = new THREE.CatmullRomCurve3([
    new THREE.Vector3(-hw + 0.34, 3.14, 0.06),
    new THREE.Vector3(-5.52, 1.80, -0.04),
    new THREE.Vector3(-4.92, 0.68, 0.02),
    new THREE.Vector3(-4.32, 0.84, 0.04),
  ]);
  const drapeSwoopB = new THREE.Mesh(
    new THREE.TubeGeometry(swoopCurveB, 18, 0.15, 10, false),
    velvetMat,
  );
  drapeSwoopB.scale.set(1, 1, 1.35);
  drapeSwoopB.castShadow = true;
  fallenDrapeGroup.add(drapeSwoopA, drapeSwoopB);

  // Fallen gold tassel resting on the parquet beside the velvet folds
  const fallenTassel = new THREE.Mesh(new THREE.ConeGeometry(0.055, 0.18, 10), tasselGoldMat);
  fallenTassel.rotation.z = Math.PI / 2;
  fallenTassel.position.set(-5.62, 0.055, 0.92);
  fallenDrapeGroup.add(fallenTassel);

  curtainGroup.add(fallenDrapeGroup);
  group.add(curtainGroup);

  // ==========================================================================
  // 8. LEFT LISTENING CORNER: 1950s VINYL CREDENZA + TURNTABLE + OTTOMAN STEP + ARMCHAIR + TEA TABLE
  // ==========================================================================
  const turntableCabinet = new THREE.Group();
  turntableCabinet.position.set(MUSIC_TURNTABLE_POS.x, 0, MUSIC_TURNTABLE_POS.z);

  // Mid-century 1950s low walnut credenza with open vinyl LP cubbies!
  const cabTop = new THREE.Mesh(new THREE.BoxGeometry(1.32, 0.06, 1.56), mahoganyMat);
  cabTop.position.y = MUSIC_TURNTABLE_TOP_Y - 0.03;
  cabTop.castShadow = true;
  cabTop.receiveShadow = true;

  const cabBottom = new THREE.Mesh(new THREE.BoxGeometry(1.26, 0.06, 1.48), mahoganyMat);
  cabBottom.position.y = 0.17;
  cabBottom.castShadow = true;

  const cabBack = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.56, 1.48), mahoganyMat);
  cabBack.position.set(-0.58, 0.45, 0);
  const cabSideN = new THREE.Mesh(new THREE.BoxGeometry(1.26, 0.56, 0.06), mahoganyMat);
  cabSideN.position.set(0, 0.45, -0.71);
  const cabSideS = new THREE.Mesh(new THREE.BoxGeometry(1.26, 0.56, 0.06), mahoganyMat);
  cabSideS.position.set(0, 0.45, 0.71);
  const cabDivider = new THREE.Mesh(new THREE.BoxGeometry(1.18, 0.52, 0.045), walnutMat);
  cabDivider.position.set(0, 0.45, 0.05);

  // Tapered mid-century 1950s brass-tipped legs
  [
    [-0.52, -0.64],
    [0.52, -0.64],
    [-0.52, 0.64],
    [0.52, 0.64],
  ].forEach(([lx, lz]) => {
    const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.028, 0.018, 0.16, 8), brassMat);
    leg.position.set(lx, 0.08, lz);
    turntableCabinet.add(leg);
  });
  turntableCabinet.add(cabTop, cabBottom, cabBack, cabSideN, cabSideS, cabDivider);

  // Colorful upright 1950s Vinyl LP sleeves lined neatly inside the open credenza cubbies!
  const lpColors = [0xc24933, 0x2c5e7a, 0xd8a33a, 0x3b6e4c, 0x8e2d48, 0xe2d2b0, 0x454f7a, 0xb86d35];
  const lpMats = lpColors.map((hex) =>
    registerAgeable(new THREE.MeshStandardMaterial({ color: hex, roughness: 0.68 })),
  );
  for (let i = 0; i < 16; i++) {
    const lz = -0.60 + i * 0.078;
    if (Math.abs(lz - 0.05) < 0.055) continue;
    const sleeve = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.44, 0.032), lpMats[i % lpMats.length]);
    sleeve.position.set(0.36, 0.42, lz);
    sleeve.rotation.x = (i % 5 === 0 ? 0.09 : 0) - 0.03;
    turntableCabinet.add(sleeve);
  }

  // Two vintage vinyl LP sleeves leaning casually against the credenza on the floor
  const leanLP1 = new THREE.Mesh(new THREE.BoxGeometry(0.025, 0.36, 0.36), lpMats[1]);
  leanLP1.position.set(0.72, 0.18, -0.42);
  leanLP1.rotation.z = 0.22;
  leanLP1.rotation.y = 0.12;
  const leanLP2 = new THREE.Mesh(new THREE.BoxGeometry(0.025, 0.36, 0.36), lpMats[2]);
  leanLP2.position.set(0.76, 0.18, -0.26);
  leanLP2.rotation.z = 0.28;
  leanLP2.rotation.y = -0.16;
  turntableCabinet.add(leanLP1, leanLP2);

  // 1950s Vintage Turntable Deck resting on top of the credenza
  const deckGroup = new THREE.Group();
  deckGroup.position.set(-0.04, MUSIC_TURNTABLE_TOP_Y, -0.06);
  const deckPlinth = new THREE.Mesh(
    new THREE.BoxGeometry(0.68, 0.10, 0.58),
    registerAgeable(new THREE.MeshStandardMaterial({ color: 0xe6dac4, roughness: 0.46 })),
  );
  deckPlinth.position.y = 0.05;
  deckPlinth.castShadow = true;

  const vinylDiscMat = new THREE.MeshStandardMaterial({ color: 0x121215, roughness: 0.24, metalness: 0.35 });
  const vinylLabelMat = new THREE.MeshStandardMaterial({ color: 0xa6302a, roughness: 0.65 });

  const vinylPivot = new THREE.Group();
  vinylPivot.position.set(-0.06, 0.108, 0);
  const vinylDisc = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.22, 0.012, 24), vinylDiscMat);
  const vinylLabel = new THREE.Mesh(new THREE.CylinderGeometry(0.072, 0.072, 0.015, 16), vinylLabelMat);
  const spindle = new THREE.Mesh(new THREE.CylinderGeometry(0.008, 0.008, 0.035, 8), brassMat);
  spindle.position.y = 0.012;
  vinylPivot.add(vinylDisc, vinylLabel, spindle);

  const tonearmPivot = new THREE.Group();
  tonearmPivot.position.set(0.24, 0.135, -0.18);
  const armMat = new THREE.MeshStandardMaterial({ color: 0xd0d4da, roughness: 0.28, metalness: 0.85 });
  const armRod = new THREE.Mesh(new THREE.CylinderGeometry(0.009, 0.009, 0.34, 8), armMat);
  armRod.rotation.x = Math.PI / 2;
  armRod.position.set(-0.08, 0, 0.14);
  armRod.rotation.z = 0.42;
  const cartridge = new THREE.Mesh(new THREE.BoxGeometry(0.035, 0.024, 0.055), mahoganyMat);
  cartridge.position.set(-0.15, -0.01, 0.27);
  tonearmPivot.add(armRod, cartridge);

  const pilotLampMat = new THREE.MeshStandardMaterial({
    color: 0xffc066,
    emissive: 0xff8a22,
    emissiveIntensity: 1.6,
    roughness: 0.2,
  });
  const pilotLamp = new THREE.Mesh(new THREE.SphereGeometry(0.022, 8, 8), pilotLampMat);
  pilotLamp.position.set(0.26, 0.105, 0.22);

  deckGroup.add(deckPlinth, vinylPivot, tonearmPivot, pilotLamp);
  turntableCabinet.add(deckGroup);
  group.add(turntableCabinet);

  // Stylish Vintage Upholstered Ottoman / Vinyl Storage Footstool (effortless step for Sol!)
  const crateGroup = new THREE.Group();
  crateGroup.position.set(MUSIC_CRATE_POS.x, 0, MUSIC_CRATE_POS.z);
  const ottBase = new THREE.Mesh(new THREE.BoxGeometry(0.76, 0.24, 0.72), walnutMat);
  ottBase.position.y = 0.22;
  ottBase.castShadow = true;
  ottBase.receiveShadow = true;
  const ottCushionMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x9b5a34, roughness: 0.84 }),
  );
  const ottCushion = new THREE.Mesh(new THREE.BoxGeometry(0.82, 0.09, 0.78), ottCushionMat);
  ottCushion.position.y = MUSIC_CRATE_TOP_Y - 0.045;
  ottCushion.castShadow = true;
  ottCushion.receiveShadow = true;
  [
    [-0.32, -0.28],
    [0.32, -0.28],
    [-0.32, 0.28],
    [0.32, 0.28],
  ].forEach(([lx, lz]) => {
    const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.016, 0.12, 8), brassMat);
    leg.position.set(lx, 0.06, lz);
    crateGroup.add(leg);
  });
  crateGroup.add(ottBase, ottCushion);
  group.add(crateGroup);

  // Cozy 1950s Warm-Fabric Listening Armchair + Folded Throw Blanket (South-West corner)
  const armchairGroup = new THREE.Group();
  armchairGroup.position.set(-4.92, 0, 4.30);
  armchairGroup.rotation.y = 0.68;

  const chairFabricMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xb67438, roughness: 0.90 }),
  );
  const throwBlanketMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x8b2a34, roughness: 0.94 }),
  );
  const chairSeat = new THREE.Mesh(new THREE.BoxGeometry(0.86, 0.22, 0.80), chairFabricMat);
  chairSeat.position.set(0, 0.34, 0.02);
  chairSeat.castShadow = true;
  chairSeat.receiveShadow = true;

  const chairBack = new THREE.Mesh(new THREE.BoxGeometry(0.86, 0.64, 0.18), chairFabricMat);
  chairBack.position.set(0, 0.68, -0.32);
  chairBack.rotation.x = -0.16;
  chairBack.castShadow = true;

  [-0.42, 0.42].forEach((ax) => {
    const arm = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.32, 0.78), chairFabricMat);
    arm.position.set(ax, 0.50, 0.0);
    arm.castShadow = true;
    armchairGroup.add(arm);
  });
  [
    [-0.36, -0.30],
    [0.36, -0.30],
    [-0.36, 0.32],
    [0.36, 0.32],
  ].forEach(([lx, lz]) => {
    const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.018, 0.24, 8), mahoganyMat);
    leg.position.set(lx, 0.12, lz);
    armchairGroup.add(leg);
  });

  // Folded knitted throw blanket draped warmly over the right armrest
  const throwTop = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.06, 0.48), throwBlanketMat);
  throwTop.position.set(0.42, 0.68, 0.06);
  const throwHang = new THREE.Mesh(new THREE.BoxGeometry(0.055, 0.42, 0.46), throwBlanketMat);
  throwHang.position.set(0.51, 0.47, 0.06);
  throwHang.rotation.z = 0.08;
  armchairGroup.add(chairSeat, chairBack, throwTop, throwHang);

  // 2056 Torn upholstery patch on armchair seat (visible only in 2056)
  const chairTear2056 = new THREE.Mesh(
    new THREE.PlaneGeometry(0.32, 0.22),
    new THREE.MeshStandardMaterial({ color: 0x2c2320, roughness: 0.98 }),
  );
  chairTear2056.rotation.x = -Math.PI / 2;
  chairTear2056.position.set(-0.08, 0.456, 0.08);
  chairTear2056.visible = false;
  armchairGroup.add(chairTear2056);
  group.add(armchairGroup);

  // Small Round Wooden Side Table beside Armchair with Porcelain Teacup & Glass Ashtray
  const teaTable = new THREE.Group();
  teaTable.position.set(-3.55, 0, 4.35);
  const ttTop = new THREE.Mesh(new THREE.CylinderGeometry(0.34, 0.32, 0.045, 20), mahoganyMat);
  ttTop.position.y = 0.54;
  ttTop.castShadow = true;
  ttTop.receiveShadow = true;
  for (let i = 0; i < 3; i++) {
    const ang = (i * Math.PI * 2) / 3 + 0.4;
    const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.014, 0.54, 8), mahoganyMat);
    leg.position.set(Math.cos(ang) * 0.20, 0.27, Math.sin(ang) * 0.20);
    leg.rotation.z = -Math.cos(ang) * 0.14;
    leg.rotation.x = Math.sin(ang) * 0.14;
    teaTable.add(leg);
  }
  const ceramicMat = registerAgeable(new THREE.MeshStandardMaterial({ color: 0xf4eee0, roughness: 0.28 }));
  const saucer = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.06, 0.014, 14), ceramicMat);
  saucer.position.set(-0.08, 0.57, -0.04);
  const teacup = new THREE.Mesh(new THREE.CylinderGeometry(0.052, 0.038, 0.065, 12), ceramicMat);
  teacup.position.set(-0.08, 0.605, -0.04);
  const ashtray = new THREE.Mesh(
    new THREE.CylinderGeometry(0.068, 0.06, 0.028, 12),
    registerAgeable(new THREE.MeshStandardMaterial({ color: 0xb87a2e, roughness: 0.24, metalness: 0.15 })),
  );
  ashtray.position.set(0.12, 0.576, 0.08);
  teaTable.add(ttTop, saucer, teacup, ashtray);
  group.add(teaTable);

  // ==========================================================================
  // 9. RIGHT INSTRUMENTS & GREENERY CORNER: CELLO, MUSIC STAND, POTTED PLANT, FLOOR LAMP & COAT RACK
  // ==========================================================================

  // --- A. Sculpted Wooden Cello ("Violoncello") resting on its Wooden Stand ---
  const celloGroup = new THREE.Group();
  celloGroup.position.set(3.65, 0, -3.55);
  celloGroup.rotation.y = -0.68;

  // A-frame wooden cello stand
  const standLeft = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.64, 0.045), walnutMat);
  standLeft.position.set(-0.18, 0.30, -0.06);
  standLeft.rotation.set(0.24, 0, -0.14);
  const standRight = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.64, 0.045), walnutMat);
  standRight.position.set(0.18, 0.30, -0.06);
  standRight.rotation.set(0.24, 0, 0.14);
  const standFoot = new THREE.Mesh(new THREE.BoxGeometry(0.44, 0.04, 0.34), walnutMat);
  standFoot.position.set(0, 0.02, 0.04);
  celloGroup.add(standLeft, standRight, standFoot);

  const celloBodyGroup = new THREE.Group();
  celloBodyGroup.position.set(0, 0.26, 0.02);
  celloBodyGroup.rotation.x = -0.18;

  const spruceMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xb46224, roughness: 0.34, metalness: 0.08 }),
  );
  const celloEbonyMat = new THREE.MeshStandardMaterial({ color: 0x1a1615, roughness: 0.38 });

  // Curved figure-8 spruce bouts + waist
  const lowerBout = new THREE.Mesh(new THREE.CylinderGeometry(0.23, 0.23, 0.12, 20), spruceMat);
  lowerBout.rotation.x = Math.PI / 2;
  lowerBout.scale.set(1.0, 1, 1.12);
  lowerBout.position.set(0, 0.30, 0);
  lowerBout.castShadow = true;

  const upperBout = new THREE.Mesh(new THREE.CylinderGeometry(0.175, 0.175, 0.115, 18), spruceMat);
  upperBout.rotation.x = Math.PI / 2;
  upperBout.scale.set(1.0, 1, 1.08);
  upperBout.position.set(0, 0.66, 0);
  upperBout.castShadow = true;

  const waist = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.26, 0.112), spruceMat);
  waist.position.set(0, 0.48, 0);

  // Dark f-holes, maple bridge, ebony tailpiece & fingerboard
  [-0.085, 0.085].forEach((fx) => {
    const fhole = new THREE.Mesh(new THREE.BoxGeometry(0.016, 0.12, 0.01), celloEbonyMat);
    fhole.position.set(fx, 0.44, 0.062);
    fhole.rotation.z = fx < 0 ? -0.16 : 0.16;
    celloBodyGroup.add(fhole);
  });
  const bridge = new THREE.Mesh(new THREE.BoxGeometry(0.10, 0.04, 0.022), pilasterMat);
  bridge.position.set(0, 0.42, 0.072);
  const tailpiece = new THREE.Mesh(new THREE.BoxGeometry(0.055, 0.22, 0.018), celloEbonyMat);
  tailpiece.position.set(0, 0.24, 0.068);
  const neck = new THREE.Mesh(new THREE.BoxGeometry(0.052, 0.56, 0.044), spruceMat);
  neck.position.set(0, 1.06, -0.01);
  const fingerboard = new THREE.Mesh(new THREE.BoxGeometry(0.048, 0.62, 0.022), celloEbonyMat);
  fingerboard.position.set(0, 0.90, 0.045);
  const scroll = new THREE.Mesh(new THREE.SphereGeometry(0.042, 10, 8), spruceMat);
  scroll.position.set(0, 1.36, -0.01);
  [-0.06, 0.06].forEach((px) => {
    const peg = new THREE.Mesh(new THREE.CylinderGeometry(0.008, 0.008, 0.09, 6), celloEbonyMat);
    peg.rotation.z = Math.PI / 2;
    peg.position.set(px, 1.28, -0.01);
    celloBodyGroup.add(peg);
  });
  const endpin = new THREE.Mesh(new THREE.CylinderGeometry(0.008, 0.008, 0.26, 6), brassMat);
  endpin.position.set(0, -0.05, 0);

  // Wooden bow propped alongside the cello
  const bowStick = new THREE.Mesh(new THREE.CylinderGeometry(0.007, 0.007, 0.92, 6), mahoganyMat);
  bowStick.position.set(0.24, 0.56, 0.04);
  bowStick.rotation.z = 0.18;

  celloBodyGroup.add(lowerBout, upperBout, waist, bridge, tailpiece, neck, fingerboard, scroll, endpin, bowStick);
  celloGroup.add(celloBodyGroup);
  group.add(celloGroup);

  // --- B. Wooden Music Stand ("Leggio") with Open Sheet Music (upright 1956 -> toppled 2056!) ---
  const musicStandGroup = new THREE.Group();
  musicStandGroup.position.set(2.75, 0, -2.55);
  musicStandGroup.rotation.y = -0.58;

  const msShaft = new THREE.Mesh(new THREE.CylinderGeometry(0.02, 0.028, 1.12, 8), mahoganyMat);
  msShaft.position.y = 0.58;
  msShaft.castShadow = true;
  for (let i = 0; i < 3; i++) {
    const ang = (i * Math.PI * 2) / 3;
    const foot = new THREE.Mesh(new THREE.BoxGeometry(0.04, 0.04, 0.28), mahoganyMat);
    foot.position.set(Math.sin(ang) * 0.14, 0.04, Math.cos(ang) * 0.14);
    foot.rotation.y = ang;
    musicStandGroup.add(foot);
  }
  const msDesk = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.36, 0.028), mahoganyMat);
  msDesk.position.set(0, 1.18, 0.02);
  msDesk.rotation.x = -0.52;
  msDesk.castShadow = true;
  const msLedge = new THREE.Mesh(new THREE.BoxGeometry(0.58, 0.03, 0.07), mahoganyMat);
  msLedge.position.set(0, 1.04, 0.11);
  const msSheet = new THREE.Mesh(new THREE.PlaneGeometry(0.50, 0.32), sheetStandMat);
  msSheet.position.set(0, 1.20, 0.045);
  msSheet.rotation.x = -0.52;
  musicStandGroup.add(msShaft, msDesk, msLedge, msSheet);
  group.add(musicStandGroup);

  // --- C. Lush Potted Indoor Ficus/Fern (1956 thriving green -> 2056 withered dry branches & dead leaves!) ---
  const plantGroup = new THREE.Group();
  plantGroup.position.set(4.62, 0, -4.42);

  const potMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xa45436, roughness: 0.62 }),
  );
  const potBody = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.21, 0.44, 16), potMat);
  potBody.position.y = 0.22;
  potBody.castShadow = true;
  potBody.receiveShadow = true;
  const potRim = new THREE.Mesh(new THREE.TorusGeometry(0.28, 0.032, 8, 18), potMat);
  potRim.rotation.x = Math.PI / 2;
  potRim.position.y = 0.44;
  const soil = new THREE.Mesh(
    new THREE.CylinderGeometry(0.25, 0.25, 0.04, 14),
    new THREE.MeshStandardMaterial({ color: 0x332419, roughness: 0.96 }),
  );
  soil.position.y = 0.42;
  plantGroup.add(potBody, potRim, soil);

  // 1956 Lush green ficus/fern canopy
  const lushPlant1956 = new THREE.Group();
  const stemMat = new THREE.MeshStandardMaterial({ color: 0x4b3523, roughness: 0.88 });
  const leafDarkMat = new THREE.MeshStandardMaterial({ color: 0x2d5e36, roughness: 0.68 });
  const leafBrightMat = new THREE.MeshStandardMaterial({ color: 0x447d46, roughness: 0.64 });

  const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.028, 0.042, 0.68, 8), stemMat);
  trunk.position.y = 0.72;
  lushPlant1956.add(trunk);

  const foliageSpecs: [number, number, number, number, boolean][] = [
    [0, 1.24, 0, 0.30, true],
    [-0.22, 1.05, 0.14, 0.24, false],
    [0.24, 1.08, -0.10, 0.25, true],
    [0.14, 0.96, 0.22, 0.22, false],
    [-0.18, 0.92, -0.18, 0.23, true],
    [0.02, 1.44, -0.05, 0.22, true],
    [-0.28, 0.82, 0.02, 0.19, false],
    [0.28, 0.86, 0.08, 0.20, false],
  ];
  foliageSpecs.forEach(([fx, fy, fz, fr, bright]) => {
    const cluster = new THREE.Mesh(
      new THREE.DodecahedronGeometry(fr, 1),
      bright ? leafBrightMat : leafDarkMat,
    );
    cluster.position.set(fx, fy, fz);
    cluster.scale.set(1.15, 0.82, 1.05);
    cluster.castShadow = true;
    lushPlant1956.add(cluster);
  });
  plantGroup.add(lushPlant1956);

  // 2056 Withered bare twisted branches + fallen dry brown leaves around the ceramic planter
  const dryPlant2056 = new THREE.Group();
  dryPlant2056.visible = false;
  const dryTwigMat = new THREE.MeshStandardMaterial({ color: 0x4a3e35, roughness: 0.96 });
  const deadLeafMat = new THREE.MeshStandardMaterial({ color: 0x6b4b32, roughness: 0.95, side: THREE.DoubleSide });

  const dryTrunk = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.038, 0.64, 7), dryTwigMat);
  dryTrunk.position.y = 0.70;
  dryTrunk.rotation.z = 0.14;
  dryPlant2056.add(dryTrunk);
  [
    [-0.14, 0.94, 0.06, 0.55, 0.42],
    [0.16, 1.02, -0.08, -0.62, -0.35],
    [0.06, 1.12, 0.12, -0.28, 0.55],
  ].forEach(([tx, ty, tz, rz, rx]) => {
    const branch = new THREE.Mesh(new THREE.CylinderGeometry(0.008, 0.016, 0.48, 6), dryTwigMat);
    branch.position.set(tx, ty, tz);
    branch.rotation.set(rx, 0, rz);
    dryPlant2056.add(branch);
  });
  for (let i = 0; i < 12; i++) {
    const ang = (i / 12) * Math.PI * 2 + 0.3;
    const rad = 0.34 + (i % 3) * 0.16;
    const leaf = new THREE.Mesh(new THREE.CircleGeometry(0.055, 5), deadLeafMat);
    leaf.rotation.x = -Math.PI / 2;
    leaf.rotation.z = ang;
    leaf.position.set(Math.cos(ang) * rad, 0.018, Math.sin(ang) * rad);
    dryPlant2056.add(leaf);
  }
  plantGroup.add(dryPlant2056);
  group.add(plantGroup);

  // --- D. Warm 1950s Brass Salon Floor Lamp in Instruments Corner ---
  const floorLampGroup = new THREE.Group();
  floorLampGroup.position.set(4.78, 0, -2.85);
  const lampBase = new THREE.Mesh(new THREE.CylinderGeometry(0.20, 0.24, 0.06, 16), brassMat);
  lampBase.position.y = 0.03;
  const lampStem = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.028, 1.82, 10), brassMat);
  lampStem.position.y = 0.93;
  const lampShadeMat = new THREE.MeshStandardMaterial({
    color: 0xf4dec0,
    emissive: 0xffa642,
    emissiveIntensity: 0.85,
    roughness: 0.75,
    side: THREE.DoubleSide,
  });
  sconceGlowMats.push(lampShadeMat);
  const lampShade = new THREE.Mesh(new THREE.CylinderGeometry(0.18, 0.34, 0.38, 16, 1, true), lampShadeMat);
  lampShade.position.y = 1.90;
  floorLampGroup.add(lampBase, lampStem, lampShade);
  group.add(floorLampGroup);

  const floorLampLight = new THREE.PointLight(0xffac4d, 2.8, 10.0, 1.5);
  floorLampLight.position.set(4.78, 1.92, -2.75);
  group.add(floorLampLight);
  warmLights.push(floorLampLight);

  // --- E. Classic Wooden Coat Rack ("Appendiabiti") with Draped 1950s Coat beside East Exit Door ---
  const coatRackGroup = new THREE.Group();
  coatRackGroup.position.set(5.38, 0, 1.52);

  const rackPole = new THREE.Mesh(new THREE.CylinderGeometry(0.032, 0.044, 1.76, 10), mahoganyMat);
  rackPole.position.y = 0.90;
  rackPole.castShadow = true;
  const rackFinial = new THREE.Mesh(new THREE.SphereGeometry(0.055, 10, 8), brassMat);
  rackFinial.position.y = 1.80;
  for (let i = 0; i < 4; i++) {
    const ang = (i * Math.PI) / 2 + Math.PI / 4;
    const foot = new THREE.Mesh(new THREE.BoxGeometry(0.055, 0.08, 0.28), mahoganyMat);
    foot.position.set(Math.sin(ang) * 0.14, 0.06, Math.cos(ang) * 0.14);
    foot.rotation.y = ang;
    const hook = new THREE.Mesh(new THREE.CylinderGeometry(0.012, 0.012, 0.16, 6), brassMat);
    hook.position.set(Math.sin(ang) * 0.08, 1.66, Math.cos(ang) * 0.08);
    hook.rotation.z = -Math.sin(ang) * 0.72;
    hook.rotation.x = Math.cos(ang) * 0.72;
    coatRackGroup.add(foot, hook);
  }

  // Draped 1950s camel-wool overcoat + burgundy scarf hanging naturally from one hook
  const coatMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x8c6d4e, roughness: 0.92 }),
  );
  const coatBody = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.22, 0.96, 12), coatMat);
  coatBody.position.set(-0.10, 1.12, 0.08);
  coatBody.scale.set(0.95, 1, 0.78);
  coatBody.rotation.z = 0.08;
  coatBody.castShadow = true;
  const coatSleeve = new THREE.Mesh(new THREE.CylinderGeometry(0.055, 0.048, 0.56, 8), coatMat);
  coatSleeve.position.set(-0.20, 1.20, 0.16);
  coatSleeve.rotation.z = 0.22;
  const scarfDrape = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.62, 0.06), throwBlanketMat);
  scarfDrape.position.set(-0.08, 1.32, 0.18);
  scarfDrape.rotation.z = -0.06;

  // Classic 1950s felt fedora perched jauntily on top of the coat rack
  const hatMat = registerAgeable(new THREE.MeshStandardMaterial({ color: 0x4b3f36, roughness: 0.88 }));
  const hatBrim = new THREE.Mesh(new THREE.CylinderGeometry(0.19, 0.20, 0.022, 16), hatMat);
  hatBrim.position.set(0.02, 1.82, -0.02);
  hatBrim.rotation.z = -0.14;
  const hatCrown = new THREE.Mesh(new THREE.CylinderGeometry(0.10, 0.12, 0.12, 14), hatMat);
  hatCrown.position.set(0.03, 1.88, -0.02);
  hatCrown.rotation.z = -0.14;

  coatRackGroup.add(rackPole, rackFinial, coatBody, coatSleeve, scarfDrape, hatBrim, hatCrown);
  group.add(coatRackGroup);

  // ==========================================================================
  // 10. 2056 DECAY OVERLAY: SCATTERED SHEET MUSIC, CRACKED VINYLS, BLOWN-IN LEAVES & COBWEBS
  // ==========================================================================
  const decayProps2056 = new THREE.Group();
  decayProps2056.visible = false;

  // Yellowed sheet music scattered around the piano & fallen music stand
  const agedSheetMat = new THREE.MeshStandardMaterial({
    map: sheetAgedTex,
    roughness: 0.94,
    side: THREE.DoubleSide,
  });
  [
    [-1.45, 2.38, 0.34],
    [0.54, 1.92, -0.52],
    [2.15, -1.78, 0.85],
    [3.12, -2.18, -0.36],
    [2.48, -2.95, 0.62],
    [-2.85, 2.55, -0.28],
    [1.35, 0.65, -0.95],
  ].forEach(([sx, sz, ry], idx) => {
    const sh = new THREE.Mesh(new THREE.PlaneGeometry(0.38, 0.28), agedSheetMat);
    sh.rotation.x = -Math.PI / 2;
    sh.rotation.z = ry;
    sh.position.set(sx, 0.021 + idx * 0.001, sz);
    decayProps2056.add(sh);
  });

  // Scattered 1950s black vinyl records & sleeves spilled onto the parquet near the credenza!
  [
    [-4.35, 1.78, 0.25],
    [-3.72, 2.48, -0.45],
    [-4.12, 3.68, 0.82],
  ].forEach(([vx, vz, ry], idx) => {
    const disc = new THREE.Mesh(new THREE.CylinderGeometry(0.18, 0.18, 0.008, 18), vinylDiscMat);
    disc.position.set(vx, 0.022 + idx * 0.002, vz);
    const lbl = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.06, 0.011, 12), lpMats[idx % lpMats.length]);
    lbl.position.set(vx, 0.023 + idx * 0.002, vz);
    const sleeve = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.012, 0.34), lpMats[(idx + 2) % lpMats.length]);
    sleeve.position.set(vx + 0.22, 0.018, vz + 0.16);
    sleeve.rotation.y = ry;
    decayProps2056.add(disc, lbl, sleeve);
  });

  // Dry autumn leaves blown in beneath the cracked North windows
  const autumnLeafColors = [0x6e4728, 0x82552d, 0x563922];
  const autumnLeafMats = autumnLeafColors.map(
    (hex) => new THREE.MeshStandardMaterial({ color: hex, roughness: 0.96, side: THREE.DoubleSide }),
  );
  [
    [-3.25, -4.62],
    [-2.74, -4.25],
    [-2.32, -4.74],
    [-2.95, -3.88],
    [1.84, -4.55],
    [2.32, -4.18],
    [2.68, -4.64],
    [2.12, -3.72],
    [1.56, -4.12],
    [2.95, -4.35],
  ].forEach(([lx, lz], idx) => {
    const lf = new THREE.Mesh(
      new THREE.CircleGeometry(0.065 + (idx % 3) * 0.016, 5),
      autumnLeafMats[idx % autumnLeafMats.length],
    );
    lf.rotation.x = -Math.PI / 2;
    lf.rotation.z = idx * 0.92;
    lf.position.set(lx, 0.021 + (idx % 3) * 0.001, lz);
    decayProps2056.add(lf);
  });

  group.add(decayProps2056);

  // High corner cobwebs appearing cleanly in 2056
  [
    [-hw + 0.65, 3.45, -hd + 0.65, Math.PI / 4],
    [4.95, 3.45, -hd + 0.55, -0.35],
    [-hw + 0.65, 3.35, 2.35, Math.PI * 0.6],
    [hw - 0.62, 3.35, -2.05, -Math.PI * 0.35],
  ].forEach(([wx, wy, wz, ry]) => {
    const web = new THREE.Mesh(
      new THREE.PlaneGeometry(1.26, 1.26),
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

  // ==========================================================================
  // RUNTIME KINEMATIC & VISUAL ANIMATION STATE
  // ==========================================================================
  let metronomeAnimT = 0;
  let metronomeSettled = false;
  let curtainAnimT = 0;
  let curtainSettled = false;
  let lidCurrentAngle = 0.66;
  let tonearmJoltTimer = 0;
  let brokenStringBuzzTimer = 0;

  const emitTasselThreadBurst = (strength = 1.0) => {
    const count = Math.round(5 * strength);
    for (let i = 0; i < count; i++) {
      const m = new THREE.Mesh(
        new THREE.BoxGeometry(0.012, 0.055, 0.012),
        tasselGoldMat,
      );
      m.position.set(
        MUSIC_TASSEL_POS.x + (Math.random() - 0.5) * 0.14,
        0.52 + (Math.random() - 0.5) * 0.12,
        MUSIC_TASSEL_POS.z + (Math.random() - 0.5) * 0.14,
      );
      group.add(m);
      const ang = Math.random() * Math.PI * 2;
      const spd = 0.7 + Math.random() * 1.1;
      threadParticles.push({
        mesh: m,
        vx: Math.cos(ang) * spd,
        vy: 1.05 + Math.random() * 0.85,
        vz: Math.sin(ang) * spd,
        age: 0,
        maxAge: 0.48 + Math.random() * 0.24,
      });
    }
  };

  const pressKeyAtWorldX = (worldX: number): number => {
    let bestIdx = 0;
    let bestDist = Infinity;
    for (let i = 0; i < whiteKeys.length; i++) {
      const d = Math.abs(whiteKeys[i].worldX - worldX);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    whiteKeys[bestIdx].pressAmount = 1.0;
    if (bestIdx > 0) whiteKeys[bestIdx - 1].pressAmount = Math.max(whiteKeys[bestIdx - 1].pressAmount, 0.35);
    if (bestIdx < whiteKeys.length - 1) {
      whiteKeys[bestIdx + 1].pressAmount = Math.max(whiteKeys[bestIdx + 1].pressAmount, 0.35);
    }
    return bestIdx / Math.max(1, whiteKeys.length - 1);
  };

  const triggerTurntableBump = () => {
    tonearmJoltTimer = 1.65;
  };

  const triggerBrokenStringBrush = () => {
    brokenStringBuzzTimer = 0.75;
  };

  const reset = (curtainDropped: boolean, metronomeWedged: boolean) => {
    curtainAnimT = curtainDropped ? 1 : 0;
    curtainSettled = curtainDropped;
    metronomeAnimT = metronomeWedged ? 1 : 0;
    metronomeSettled = metronomeWedged;
    lidCurrentAngle = 0.66;
    tonearmJoltTimer = 0;
    brokenStringBuzzTimer = 0;
    metronomeGroup.position.copy(metronomeWedged ? metroWedgedLocal : metroStartLocal);
    metronomeGroup.rotation.set(0, 0, metronomeWedged ? -0.18 : 0);
    gatheredDrapeGroup.visible = !curtainDropped;
    tasselPivot.visible = !curtainDropped;
    fallenDrapeGroup.visible = curtainDropped;
    for (const wk of whiteKeys) {
      wk.pressAmount = 0;
      wk.mesh.position.y = wk.baseY;
    }
  };

  const update = (
    state: MusicUpdateState,
    timelineBlend: number,
    elapsed: number,
    dt: number,
    feedback: MusicInteractionFeedback,
  ): MusicUpdateResult => {
    const b = timelineBlend;
    const isPast = b < 0.5;
    const warmFactor = Math.max(0, 1 - b * 1.15);
    const moonPower = THREE.MathUtils.smoothstep(b, 0.12, 0.95);

    let metronomeJustWedged = false;
    let curtainJustDropped = false;

    // 1. Architecture, Wallpaper & Piano Lacquer Century Aging
    floorMat.color.copy(FLOOR_1956).lerp(FLOOR_2056, b);
    floorMat.roughness = THREE.MathUtils.lerp(0.64, 0.86, b);
    floorMat.clearcoat = THREE.MathUtils.lerp(0.34, 0.05, b);

    const targetWallpaper = isPast ? wallpaperFreshTex : wallpaperAgedTex;
    if (wallMat.map !== targetWallpaper) {
      wallMat.map = targetWallpaper;
      wallMat.needsUpdate = true;
    }
    wallMat.color.copy(WALL_1956).lerp(WALL_2056, b);
    walnutMat.color.copy(WALNUT_1956).lerp(WALNUT_2056, b);
    pilasterMat.color.copy(PILASTER_1956).lerp(PILASTER_2056, b);

    pianoLacquerMat.clearcoat = THREE.MathUtils.lerp(0.92, 0.16, b);
    pianoLacquerMat.roughness = THREE.MathUtils.lerp(0.14, 0.68, b);
    pianoLacquerMat.color.setHex(isPast ? 0x141215 : 0x24262e);

    // 2. Warm 1956 Golden Afternoon Sunbeams + Lamps vs Cool 2056 Moonlight
    warmLights.forEach((l, idx) => {
      const baseInt = idx === warmLights.length - 1 ? 2.8 : idx === 0 ? 2.4 : 2.1;
      l.intensity = baseInt * warmFactor * (1 + Math.sin(elapsed * 4.5 + idx) * 0.035);
    });
    sconceGlowMats.forEach((m) => {
      m.emissiveIntensity = warmFactor * 1.05;
      m.color.setHex(isPast ? 0xffe6b8 : 0x485060);
    });
    transomGlassMat.color.setHex(isPast ? 0xffd79b : 0x2a456e);
    transomGlassMat.emissive.setHex(isPast ? 0xffa842 : 0x223c66);
    transomGlassMat.emissiveIntensity = isPast ? 0.72 : 0.45;

    winPaneMats.forEach((pm) => {
      pm.color.setHex(isPast ? 0xf7cf8a : 0x1c3a6a);
      pm.emissive.setHex(isPast ? 0xffb859 : 0x193664);
      pm.emissiveIntensity = isPast ? 0.70 : 0.72;
    });
    sunLights.forEach((sl, idx) => {
      sl.intensity = (idx === 2 ? 1.9 : 2.6) * warmFactor;
    });
    sunShaftMats.forEach((sm) => {
      sm.opacity = warmFactor * 0.14;
    });
    sunPoolMats.forEach((pm) => {
      pm.opacity = warmFactor * 0.24;
    });
    moonLights.forEach((ml) => {
      ml.intensity = THREE.MathUtils.lerp(0.04, 4.9, moonPower);
    });
    moonShaftMats.forEach((sm) => {
      sm.opacity = moonPower * 0.17;
    });
    moonPoolMats.forEach((pm) => {
      pm.opacity = moonPower * 0.32;
    });
    cobwebs.forEach((w) => {
      (w.material as THREE.MeshBasicMaterial).opacity = moonPower * 0.52;
    });

    // Subtle floating golden dust motes drifting through the room
    dustMat.color.setHex(isPast ? 0xffe4aa : 0x9ec0e8);
    dustMat.opacity = isPast ? 0.48 : 0.26;
    dustPoints.position.y = Math.sin(elapsed * 0.45) * 0.12;
    dustPoints.position.x = Math.cos(elapsed * 0.28) * 0.08;

    // 3. Era-specific Furnishings Transformation (1956 lived-in home <-> 2056 abandoned century)
    tautStringsGroup.visible = isPast;
    snappedStringsGroup.visible = !isPast;
    bench1956Group.visible = isPast;
    collapsedHole2056.visible = !isPast;
    decayProps2056.visible = !isPast;
    propStick1956.visible = isPast;
    snappedStick2056.visible = !isPast;
    sheetStandMat.map = isPast ? sheetFreshTex : sheetAgedTex;

    // Potted ficus lush <-> withered dry twigs
    lushPlant1956.visible = isPast;
    dryPlant2056.visible = !isPast;

    // Broken North window panes in 2056
    brokenGlass2056Groups.forEach((g) => {
      g.visible = !isPast;
    });

    // Wall art: oval portrait hangs crooked & right poster falls onto parquet in 2056
    ovalPortraitGroup.rotation.z = isPast ? 0 : 0.24;
    posterLeft.rotation.z = isPast ? 0 : -0.11;
    posterRightWall.visible = isPast;
    posterRightFallen2056.visible = !isPast;

    // Music stand (leggio): upright in 1956 -> toppled flat on parquet in 2056!
    if (isPast) {
      musicStandGroup.position.set(2.75, 0, -2.55);
      musicStandGroup.rotation.set(0, -0.58, 0);
    } else {
      musicStandGroup.position.set(2.82, 0.08, -2.42);
      musicStandGroup.rotation.set(0.08, -0.44, 1.46);
    }

    // Armchair & teacup subtle abandonment shift in 2056
    armchairGroup.rotation.y = isPast ? 0.68 : 0.56;
    chairTear2056.visible = !isPast;
    teacup.rotation.z = isPast ? 0 : 1.38;
    teacup.position.set(isPast ? -0.08 : -0.04, isPast ? 0.605 : 0.59, isPast ? -0.04 : -0.02);
    celloBodyGroup.rotation.z = isPast ? 0 : 0.09;

    pianoBrassKey.visible = !state.hasMusicKey && !state.doorUnlocked;
    keyGlintLight.intensity = pianoBrassKey.visible ? (isPast ? 0.55 : 0.95) : 0;

    // 4. Piano Keyboard Individual Key Spring-Back Animation
    for (const wk of whiteKeys) {
      if (wk.pressAmount > 0.001) {
        wk.pressAmount = Math.max(0, wk.pressAmount - dt * 6.5);
        wk.mesh.position.y = wk.baseY - wk.pressAmount * 0.026;
      } else {
        wk.mesh.position.y = wk.baseY;
      }
    }

    // 5. Snapped 2056 Piano Strings Subtle Vibration When Nyx Weaves Through
    if (brokenStringBuzzTimer > 0) {
      brokenStringBuzzTimer = Math.max(0, brokenStringBuzzTimer - dt);
      const buzz = Math.sin(elapsed * 58) * 0.04 * (brokenStringBuzzTimer / 0.75);
      snappedStringMeshes.forEach((m, idx) => {
        m.rotation.z = (idx % 2 === 0 ? 1 : -1) * buzz;
      });
    } else if (!isPast) {
      snappedStringMeshes.forEach((m) => {
        m.rotation.z = 0;
      });
    }

    // 6. Action 1: Velvet Curtain Tassel Scratch & Heavy Drape Cascade
    if (state.musicCurtainDropped) {
      if (!curtainSettled) {
        curtainAnimT = Math.min(1, curtainAnimT + dt * 2.4);
        if (curtainAnimT >= 1) {
          curtainSettled = true;
          curtainJustDropped = true;
        }
      }
      gatheredDrapeGroup.visible = false;
      tasselPivot.visible = false;
      fallenDrapeGroup.visible = true;
      const easeOut = 1 - Math.pow(1 - curtainAnimT, 3);
      fallenDrapeGroup.scale.set(1, 0.35 + easeOut * 0.65, 1);
    } else {
      gatheredDrapeGroup.visible = true;
      tasselPivot.visible = true;
      fallenDrapeGroup.visible = false;
      const prox = feedback.proximityTarget === 'music_tassel' ? 1 : 0;
      tasselGoldMat.emissiveIntensity =
        (prox * 0.35 + (feedback.tasselScratching ? 0.45 : 0)) * (isPast ? 1 : 0);
      const sway = feedback.tasselScratching
        ? Math.sin(elapsed * 26) * 0.24
        : prox > 0 && isPast
          ? Math.sin(elapsed * 4.8) * 0.08
          : Math.sin(elapsed * 1.4) * 0.025;
      tasselPivot.rotation.z = sway;
      tasselPivot.rotation.x = feedback.tasselScratching ? Math.cos(elapsed * 22) * 0.14 : 0;
    }

    // 7. Action 2: Heavy Brass Metronome Tick (1956) & Roll-to-Wedge Animation
    if (state.musicMetronomeWedged) {
      if (!metronomeSettled) {
        metronomeAnimT = Math.min(1, metronomeAnimT + dt * 2.1);
        const t = metronomeAnimT;
        metronomeGroup.position.lerpVectors(metroStartLocal, metroWedgedLocal, t);
        metronomeGroup.position.y += Math.sin(t * Math.PI) * 0.16;
        metronomeGroup.rotation.z = -t * 0.18 + Math.sin(t * Math.PI * 2) * 0.22 * (1 - t);
        if (metronomeAnimT >= 1) {
          metronomeSettled = true;
          metronomeJustWedged = true;
        }
      } else {
        metronomeGroup.position.copy(metroWedgedLocal);
        metronomeGroup.rotation.set(0, 0, -0.18);
      }
      metroRodPivot.rotation.z = 0.08;
      metroBodyMat.emissiveIntensity = 0;
    } else {
      metronomeGroup.position.copy(metroStartLocal);
      const prox = feedback.proximityTarget === 'music_metronome' ? 1 : 0;
      const push = feedback.contactTarget === 'music_metronome' ? feedback.contactCharge : 0;
      metronomeGroup.rotation.z = -push * 0.28 + (prox > 0 && isPast ? Math.sin(elapsed * 6.5) * 0.03 : 0);
      metroBodyMat.emissiveIntensity = isPast ? prox * 0.34 : 0;
      metroRodPivot.rotation.z = isPast ? Math.sin(elapsed * 3.98) * 0.42 : 0.12;
    }

    // 8. Hinged Grand Piano Lid Angle
    const targetLidAngle = isPast ? 0.66 : state.musicMetronomeWedged ? 0.44 : 0.0;
    lidCurrentAngle = THREE.MathUtils.damp(lidCurrentAngle, targetLidAngle, 14.0, dt);
    lidPivot.rotation.z = lidCurrentAngle;

    // 9. 1950s Turntable Spinning LP & Tonearm Jolt
    if (tonearmJoltTimer > 0) {
      tonearmJoltTimer = Math.max(0, tonearmJoltTimer - dt);
    }
    if (isPast) {
      const spinRate = tonearmJoltTimer > 1.1 ? 0.4 : 2.1;
      vinylPivot.rotation.y -= dt * spinRate;
      const joltWave = tonearmJoltTimer > 0 ? Math.sin(tonearmJoltTimer * 18) * 0.14 * (tonearmJoltTimer / 1.65) : 0;
      tonearmPivot.rotation.y = 0.06 + joltWave;
      tonearmPivot.rotation.x = tonearmJoltTimer > 1.0 ? -0.14 : 0;
    } else {
      tonearmPivot.rotation.y = -0.28;
      tonearmPivot.rotation.x = 0;
    }
    pilotLampMat.emissiveIntensity = warmFactor * 1.6;

    // 10. Flying Golden Tassel Threads
    for (let i = threadParticles.length - 1; i >= 0; i--) {
      const p = threadParticles[i];
      p.age += dt;
      if (p.age >= p.maxAge) {
        p.mesh.geometry.dispose();
        group.remove(p.mesh);
        threadParticles.splice(i, 1);
        continue;
      }
      p.vy -= 5.4 * dt;
      p.mesh.position.x += p.vx * dt;
      p.mesh.position.y = Math.max(0.02, p.mesh.position.y + p.vy * dt);
      p.mesh.position.z += p.vz * dt;
      p.mesh.rotation.x += dt * 7;
      p.mesh.rotation.z += dt * 5;
    }

    return { metronomeJustWedged, curtainJustDropped };
  };

  return {
    group,
    ageableMaterials,
    cobwebs,
    walnutMat,
    pilasterMat,
    emitTasselThreadBurst,
    pressKeyAtWorldX,
    triggerTurntableBump,
    triggerBrokenStringBrush,
    update,
    reset,
  };
}
