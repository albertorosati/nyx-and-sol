import {
  KITCHEN_EXIT_WINDOW_POS,
  KITCHEN_EXIT_WINDOW_Y,
  KITCHEN_JAR1_POS,
  KITCHEN_JAR2_POS,
  KITCHEN_JAR_SHELF_Y,
  KITCHEN_KEY_POS,
  KITCHEN_LATCH_POS,
  KITCHEN_PANTRY_SILL_Y,
} from './kitchenRoom';
import {
  MUSIC_DOOR_POS,
  MUSIC_KEYBOARD_TOP_Y,
  MUSIC_KEY_POS,
  MUSIC_METRONOME_START_POS,
  MUSIC_SOUNDBOARD_TOP_Y,
  MUSIC_TASSEL_POS,
} from './musicRoom';
import {
  LADDER_STOP_X,
  STUDY_BAY_TOP_Y,
  STUDY_BOOKCASE_Z,
  STUDY_RAIL_Z,
  STUDY_ROPE_POS,
} from './studyRoom';
import {
  CatActorState,
  CatId,
  PuzzleInteractId,
  RoomBlueprint,
  RoomRuntimeState,
  TimelineView,
} from './types';

export function timelineVisibleForCat(timeline: TimelineView | undefined, cat: CatId): boolean {
  if (!timeline || timeline === 'shared') return true;
  if (timeline === 'past') return cat === 'sol';
  if (timeline === 'future') return cat === 'nyx';
  return true;
}

export function resolveCircleRectCollision(
  x: number,
  z: number,
  radius: number,
  rx: number,
  rz: number,
  rw: number,
  rd: number,
): { x: number; z: number; hit: boolean } {
  const halfW = rw / 2;
  const halfD = rd / 2;
  const closestX = Math.max(rx - halfW, Math.min(x, rx + halfW));
  const closestZ = Math.max(rz - halfD, Math.min(z, rz + halfD));
  const dx = x - closestX;
  const dz = z - closestZ;
  const distSq = dx * dx + dz * dz;
  if (distSq >= radius * radius) {
    return { x, z, hit: false };
  }
  const dist = Math.sqrt(distSq);
  if (dist > 0.0001) {
    const push = radius - dist;
    return { x: x + (dx / dist) * push, z: z + (dz / dist) * push, hit: true };
  }
  const penX = halfW + radius - Math.abs(x - rx);
  const penZ = halfD + radius - Math.abs(z - rz);
  if (penX < penZ) {
    return { x: x + (x >= rx ? penX : -penX), z, hit: true };
  }
  return { x, z: z + (z >= rz ? penZ : -penZ), hit: true };
}

export interface ProximityInteractTarget {
  id: PuzzleInteractId;
  worldX: number;
  worldY: number;
  worldZ: number;
  /** Normalized 0..1 proximity strength for subtle world-only object reactions & curious cat gaze */
  proximity: number;
}

export interface SpontaneousContactResult {
  id: PuzzleInteractId;
  mode: 'push' | 'hold' | 'scratch' | 'step';
  requiredSec: number;
  immediate?: boolean;
}

function pointToSegmentDist2D(
  px: number,
  pz: number,
  ax: number,
  az: number,
  bx: number,
  bz: number,
): { dist: number; cx: number; cz: number } {
  const vx = bx - ax;
  const vz = bz - az;
  const lenSq = vx * vx + vz * vz;
  const t = lenSq > 1e-6 ? Math.max(0, Math.min(1, ((px - ax) * vx + (pz - az) * vz) / lenSq)) : 0;
  const cx = ax + vx * t;
  const cz = az + vz * t;
  return { dist: Math.hypot(px - cx, pz - cz), cx, cz };
}

function pushAlignment(
  catX: number,
  catZ: number,
  targetX: number,
  targetZ: number,
  inputDirX: number,
  inputDirZ: number,
): number {
  const inputMag = Math.hypot(inputDirX, inputDirZ);
  if (inputMag < 0.08) return 0;
  const dx = targetX - catX;
  const dz = targetZ - catZ;
  const d = Math.hypot(dx, dz);
  if (d < 0.001) return 1;
  return (dx / d) * (inputDirX / inputMag) + (dz / d) * (inputDirZ / inputMag);
}

export interface Room1InteractionOptions {
  woodenBoxLanded?: boolean;
  chestReadyForKey?: boolean;
}

function pointToRectDist2D(
  px: number,
  pz: number,
  rx: number,
  rz: number,
  rw: number,
  rd: number,
): { dist: number; cx: number; cz: number } {
  const halfW = rw / 2;
  const halfD = rd / 2;
  const cx = Math.max(rx - halfW, Math.min(px, rx + halfW));
  const cz = Math.max(rz - halfD, Math.min(pz, rz + halfD));
  return { dist: Math.hypot(px - cx, pz - cz), cx, cz };
}

/**
 * Finds the nearest eligible interactive object within natural curiosity radius (~1.8-2.3m)
 * so the object shows subtle world-only reactions (edge sheen, gentle sway, fluttering page)
 * and the cat curiously orients its head & ears toward it — ZERO text or UI badges!
 */
export function findProximityInteractable(
  room: RoomBlueprint,
  state: RoomRuntimeState,
  cat: CatActorState,
  opts?: Room1InteractionOptions,
): ProximityInteractTarget | null {
  if (state.roomId === 'room4') {
    if (cat.id === 'sol') {
      let best: ProximityInteractTarget | null = null;
      let bestDist = Infinity;

      // 1. Velvet curtain gold tassel cord beside piano's West flank (Sol 1956)
      if (!state.musicCurtainDropped && cat.y < 0.78) {
        const d = Math.hypot(cat.x - MUSIC_TASSEL_POS.x, cat.z - MUSIC_TASSEL_POS.z);
        if (d < 2.2 && d < bestDist) {
          bestDist = d;
          best = {
            id: 'music_tassel',
            worldX: MUSIC_TASSEL_POS.x,
            worldY: 0.56,
            worldZ: MUSIC_TASSEL_POS.z,
            proximity: Math.max(0, Math.min(1, 1 - d / 2.2)),
          };
        }
      }

      // 2. Heavy brass metronome perched on piano music stand (Sol 1956, reachable from keyboard!)
      if (!state.musicMetronomeWedged && cat.y >= MUSIC_KEYBOARD_TOP_Y - 0.55) {
        const d = Math.hypot(
          cat.x - MUSIC_METRONOME_START_POS.x,
          cat.z - MUSIC_METRONOME_START_POS.z,
        );
        if (d < 2.0 && d < bestDist) {
          bestDist = d;
          best = {
            id: 'music_metronome',
            worldX: MUSIC_METRONOME_START_POS.x,
            worldY: MUSIC_SOUNDBOARD_TOP_Y + 0.24,
            worldZ: MUSIC_METRONOME_START_POS.z,
            proximity: Math.max(0, Math.min(1, 1 - d / 2.0)),
          };
        }
      }
      return best;
    }

    // Nyx 2056: Brass door key inside the grand piano harp (once lid is propped by metronome!)
    if (
      state.musicMetronomeWedged &&
      !state.hasMusicKey &&
      !state.doorUnlocked &&
      cat.y >= MUSIC_KEYBOARD_TOP_Y - 0.35
    ) {
      const d = Math.hypot(cat.x - MUSIC_KEY_POS.x, cat.z - MUSIC_KEY_POS.z);
      if (d < 2.2) {
        return {
          id: 'music_key_pickup',
          worldX: MUSIC_KEY_POS.x,
          worldY: MUSIC_SOUNDBOARD_TOP_Y + 0.08,
          worldZ: MUSIC_KEY_POS.z,
          proximity: Math.max(0, Math.min(1, 1 - d / 2.2)),
        };
      }
    }

    // Nyx 2056: East exit double door when carrying brass key in mouth
    if (state.hasMusicKey && !state.doorUnlocked && cat.y < 0.45) {
      const d = Math.hypot(cat.x - MUSIC_DOOR_POS.x, cat.z - MUSIC_DOOR_POS.z);
      if (d < 2.6) {
        return {
          id: 'music_door_unlock',
          worldX: MUSIC_DOOR_POS.x,
          worldY: 0.72,
          worldZ: MUSIC_DOOR_POS.z,
          proximity: Math.max(0, Math.min(1, 1 - d / 2.6)),
        };
      }
    }
    return null;
  }

  if (state.roomId === 'room3') {
    if (cat.id === 'sol') {
      let best: ProximityInteractTarget | null = null;
      let bestDist = Infinity;

      // 1. Small wooden window latch above pantry (Sol 1920)
      if (!state.kitchenLatchOpened && cat.y >= KITCHEN_PANTRY_SILL_Y - 0.65) {
        const d = Math.hypot(cat.x - KITCHEN_LATCH_POS.x, cat.z - KITCHEN_LATCH_POS.z);
        if (d < 2.1 && d < bestDist) {
          bestDist = d;
          best = {
            id: 'kitchen_latch',
            worldX: KITCHEN_LATCH_POS.x,
            worldY: KITCHEN_PANTRY_SILL_Y + 0.18,
            worldZ: KITCHEN_LATCH_POS.z,
            proximity: Math.max(0, Math.min(1, 1 - d / 2.1)),
          };
        }
      }

      // 2. Two heavy glass preserves jars on high shelf beside dumbwaiter (Sol 1920, any order!)
      if (cat.y >= KITCHEN_JAR_SHELF_Y - 0.65) {
        if (!state.kitchenJar1Dropped) {
          const d1 = Math.hypot(cat.x - KITCHEN_JAR1_POS.x, cat.z - KITCHEN_JAR1_POS.z);
          if (d1 < 2.05 && d1 < bestDist) {
            bestDist = d1;
            best = {
              id: 'kitchen_jar_1',
              worldX: KITCHEN_JAR1_POS.x,
              worldY: KITCHEN_JAR_SHELF_Y + 0.16,
              worldZ: KITCHEN_JAR1_POS.z,
              proximity: Math.max(0, Math.min(1, 1 - d1 / 2.05)),
            };
          }
        }
        if (!state.kitchenJar2Dropped) {
          const d2 = Math.hypot(cat.x - KITCHEN_JAR2_POS.x, cat.z - KITCHEN_JAR2_POS.z);
          if (d2 < 2.05 && d2 < bestDist) {
            bestDist = d2;
            best = {
              id: 'kitchen_jar_2',
              worldX: KITCHEN_JAR2_POS.x,
              worldY: KITCHEN_JAR_SHELF_Y + 0.16,
              worldZ: KITCHEN_JAR2_POS.z,
              proximity: Math.max(0, Math.min(1, 1 - d2 / 2.05)),
            };
          }
        }
      }

      return best;
    }

    // 2022 Nyx
    // 3. Brass key inside collapsed pantry (once Sol opened the window latch in 1920)
    if (
      state.kitchenLatchOpened &&
      !state.hasKitchenKey &&
      !state.doorUnlocked &&
      cat.y < 0.52
    ) {
      const d = Math.hypot(cat.x - KITCHEN_KEY_POS.x, cat.z - KITCHEN_KEY_POS.z);
      if (d < 2.2) {
        return {
          id: 'kitchen_key_pickup',
          worldX: KITCHEN_KEY_POS.x,
          worldY: 0.14,
          worldZ: KITCHEN_KEY_POS.z,
          proximity: Math.max(0, Math.min(1, 1 - d / 2.2)),
        };
      }
    }

    // 4. High service exit window brass catch while carrying brass key in mouth
    if (state.hasKitchenKey && !state.doorUnlocked && cat.y >= KITCHEN_EXIT_WINDOW_Y - 0.85) {
      const d = Math.hypot(cat.x - KITCHEN_EXIT_WINDOW_POS.x, cat.z - KITCHEN_EXIT_WINDOW_POS.z);
      if (d < 2.3) {
        return {
          id: 'kitchen_window_unlock',
          worldX: KITCHEN_EXIT_WINDOW_POS.x,
          worldY: KITCHEN_EXIT_WINDOW_Y + 0.22,
          worldZ: KITCHEN_EXIT_WINDOW_POS.z,
          proximity: Math.max(0, Math.min(1, 1 - d / 2.3)),
        };
      }
    }

    return null;
  }

  if (state.roomId === 'room2') {
    // 1. Taut Hemp Rope (Sol in 1920 before ropeCut)
    if (cat.id === 'sol' && !state.ropeCut && cat.y < 0.65) {
      const seg = pointToSegmentDist2D(
        cat.x,
        cat.z,
        STUDY_ROPE_POS.x,
        STUDY_ROPE_POS.z,
        -0.46,
        STUDY_RAIL_Z,
      );
      if (seg.dist < 2.15) {
        return {
          id: 'study_rope',
          worldX: seg.cx,
          worldY: 0.26,
          worldZ: seg.cz,
          proximity: Math.max(0, Math.min(1, 1 - seg.dist / 2.15)),
        };
      }
    }

    // 2. Open Moonlit Notebook atop Sinistra (Nyx in 2022)
    if (cat.id === 'nyx' && !state.notebookRead && cat.y >= STUDY_BAY_TOP_Y - 0.65) {
      const d = Math.hypot(cat.x - LADDER_STOP_X.left, cat.z - (STUDY_BOOKCASE_Z + 0.08));
      if (d < 2.1) {
        return {
          id: 'study_notebook',
          worldX: LADDER_STOP_X.left,
          worldY: STUDY_BAY_TOP_Y + 0.14,
          worldZ: STUDY_BOOKCASE_Z + 0.08,
          proximity: Math.max(0, Math.min(1, 1 - d / 2.1)),
        };
      }
    }

    // 3. Highlighted Red Book atop Destra (Sol in 1920 after notebookRead)
    if (
      cat.id === 'sol' &&
      state.notebookRead &&
      !state.redBookDropped &&
      cat.y >= STUDY_BAY_TOP_Y - 0.65
    ) {
      const tx = LADDER_STOP_X.right + 0.11;
      const tz = STUDY_BOOKCASE_Z + 0.02;
      const d = Math.hypot(cat.x - tx, cat.z - tz);
      if (d < 2.1) {
        return {
          id: 'study_red_book',
          worldX: tx,
          worldY: STUDY_BAY_TOP_Y + 0.24,
          worldZ: tz,
          proximity: Math.max(0, Math.min(1, 1 - d / 2.1)),
        };
      }
    }

    // 4. Snagged Brass Counterweight at Centro (Nyx in 2022 after redBookDropped)
    if (
      cat.id === 'nyx' &&
      state.redBookDropped &&
      !state.counterweightFreed &&
      cat.y >= 1.35
    ) {
      const tx = LADDER_STOP_X.center;
      const tz = STUDY_BOOKCASE_Z + 0.56;
      const d = Math.hypot(cat.x - tx, cat.z - tz);
      if (d < 2.35) {
        return {
          id: 'study_counterweight',
          worldX: tx,
          worldY: STUDY_BAY_TOP_Y + 0.18,
          worldZ: tz,
          proximity: Math.max(0, Math.min(1, 1 - d / 2.35)),
        };
      }
    }

    return null;
  }

  // --- ROOM 1 (Il Salotto): 100% Physical, Zero Magic ---
  const woodenBoxLanded = opts?.woodenBoxLanded ?? state.woodenBoxDropped;
  const chestReadyForKey = opts?.chestReadyForKey ?? state.chestOpened;

  if (cat.id === 'sol') {
    let best: ProximityInteractTarget | null = null;
    let bestDist = Infinity;

    // 1. Ceramic water pitcher on low side table (1920 Sol)
    if (!state.waterSpilled) {
      const tx = room.sideTablePos.x;
      const tz = room.sideTablePos.z - 0.14;
      const d = Math.hypot(cat.x - tx, cat.z - tz);
      if (d < 2.05 && d < bestDist) {
        bestDist = d;
        best = {
          id: 'water_pitcher',
          worldX: tx,
          worldY: room.sideTableTopY + 0.24,
          worldZ: tz,
          proximity: Math.max(0, Math.min(1, 1 - d / 2.05)),
        };
      }
    }

    // 2. Braided hemp rope binding central chest (1920 Sol, independent order)
    if (!state.chestRopeCut && cat.y < 0.65) {
      const rect = pointToRectDist2D(cat.x, cat.z, room.chestPos.x, room.chestPos.z, 1.12, 0.78);
      if (rect.dist < 1.85 && rect.dist < bestDist) {
        bestDist = rect.dist;
        best = {
          id: 'chest_rope',
          worldX: rect.cx,
          worldY: 0.42,
          worldZ: rect.cz,
          proximity: Math.max(0, Math.min(1, 1 - rect.dist / 1.85)),
        };
      }
    }

    return best;
  }

  // 2022 Nyx
  // 3. Closed wooden box atop bookshelf top-left edge (once tilted & climbable)
  if (!state.woodenBoxDropped && cat.y >= room.bookshelfTopY - 0.78) {
    const tx = room.bookshelfPos.x + 0.16;
    const tz = room.bookshelfPos.z + 0.36;
    const d = Math.hypot(cat.x - tx, cat.z - tz);
    if (d < 2.05) {
      return {
        id: 'wooden_box',
        worldX: tx,
        worldY: room.bookshelfTopY + 0.14,
        worldZ: tz,
        proximity: Math.max(0, Math.min(1, 1 - d / 2.05)),
      };
    }
  }

  // 4. Small brass key rolled onto parquet after wooden box breaks open
  if (
    state.woodenBoxDropped &&
    woodenBoxLanded &&
    !state.hasChestKey &&
    !state.chestOpened &&
    cat.y < 0.55
  ) {
    const d = Math.hypot(cat.x - room.brassKeyPos.x, cat.z - room.brassKeyPos.z);
    if (d < 2.0) {
      return {
        id: 'brass_key_pickup',
        worldX: room.brassKeyPos.x,
        worldY: 0.06,
        worldZ: room.brassKeyPos.z,
        proximity: Math.max(0, Math.min(1, 1 - d / 2.0)),
      };
    }
  }

  // 5. Central chest keyhole while carrying brass key in mouth
  if (state.hasChestKey && !state.chestOpened && cat.y < 0.55) {
    const rect = pointToRectDist2D(cat.x, cat.z, room.chestPos.x, room.chestPos.z, 1.12, 0.78);
    if (rect.dist < 1.95) {
      return {
        id: 'chest_unlock',
        worldX: room.chestPos.x,
        worldY: 0.44,
        worldZ: room.chestPos.z + 0.38,
        proximity: Math.max(0, Math.min(1, 1 - rect.dist / 1.95)),
      };
    }
  }

  // 6. Wrought-iron door key resting inside opened chest
  if (
    state.chestOpened &&
    chestReadyForKey &&
    !state.hasDoorKey &&
    !state.doorUnlocked &&
    cat.y < 0.55
  ) {
    const rect = pointToRectDist2D(cat.x, cat.z, room.chestPos.x, room.chestPos.z, 1.12, 0.78);
    if (rect.dist < 1.95) {
      return {
        id: 'door_key_pickup',
        worldX: room.chestPos.x,
        worldY: 0.48,
        worldZ: room.chestPos.z,
        proximity: Math.max(0, Math.min(1, 1 - rect.dist / 1.95)),
      };
    }
  }

  // 7. North double doors lock while carrying wrought-iron door key in mouth
  if (state.hasDoorKey && !state.doorUnlocked && cat.y < 0.55) {
    const dx = cat.x - room.doorPos.x;
    const dz = cat.z - (room.doorPos.z + 0.55);
    const d = Math.hypot(dx, dz);
    if (d < 2.5) {
      return {
        id: 'parlor_door_unlock',
        worldX: room.doorPos.x,
        worldY: 0.85,
        worldZ: room.doorPos.z,
        proximity: Math.max(0, Math.min(1, 1 - d / 2.5)),
      };
    }
  }

  return null;
}

/**
 * Evaluates physical contact / intentional push / landing / hold conditions for spontaneous feline
 * interactions (100% key-free: no [E] button!). Uses ~0.15s micro-resistance on knockable items
 * so accidental grazing while lining up a jump never misfires.
 */
export function evaluateSpontaneousContact(
  room: RoomBlueprint,
  state: RoomRuntimeState,
  cat: CatActorState,
  inputDirX: number,
  inputDirZ: number,
  justLanded: boolean,
  opts?: Room1InteractionOptions,
): SpontaneousContactResult | null {
  const inputMoving = Math.hypot(inputDirX, inputDirZ) > 0.12;

  if (state.roomId === 'room4') {
    // Action 1 (Sol 1956): Scratching & playing with the velvet curtain tassel cord beside piano flank
    if (cat.id === 'sol' && !state.musicCurtainDropped && cat.y < 0.72) {
      const d = Math.hypot(cat.x - MUSIC_TASSEL_POS.x, cat.z - MUSIC_TASSEL_POS.z);
      const align = pushAlignment(
        cat.x,
        cat.z,
        MUSIC_TASSEL_POS.x,
        MUSIC_TASSEL_POS.z,
        inputDirX,
        inputDirZ,
      );
      if (d < 0.96 && (align > -0.1 || !inputMoving || justLanded)) {
        return {
          id: 'music_tassel',
          mode: 'scratch',
          requiredSec: 0.76,
        };
      }
    }

    // Action 2 (Sol 1956): Nudging the heavy brass metronome off the music stand while on keyboard
    if (
      cat.id === 'sol' &&
      !state.musicMetronomeWedged &&
      cat.y >= MUSIC_KEYBOARD_TOP_Y - 0.28
    ) {
      const d = Math.hypot(
        cat.x - MUSIC_METRONOME_START_POS.x,
        cat.z - MUSIC_METRONOME_START_POS.z,
      );
      const align = pushAlignment(
        cat.x,
        cat.z,
        MUSIC_METRONOME_START_POS.x,
        MUSIC_METRONOME_START_POS.z,
        inputDirX,
        inputDirZ,
      );
      if ((d < 0.98 && align > 0.05) || (d < 0.68 && (inputMoving || justLanded))) {
        return {
          id: 'music_metronome',
          mode: 'push',
          requiredSec: 0.14,
        };
      }
    }

    // Action 3 (Nyx 2056): Slipping under the propped lid between broken strings picks up brass key in mouth
    if (
      cat.id === 'nyx' &&
      state.musicMetronomeWedged &&
      !state.hasMusicKey &&
      !state.doorUnlocked &&
      cat.y >= MUSIC_KEYBOARD_TOP_Y - 0.24
    ) {
      const d = Math.hypot(cat.x - MUSIC_KEY_POS.x, cat.z - MUSIC_KEY_POS.z);
      if (d < 0.88) {
        return {
          id: 'music_key_pickup',
          mode: 'step',
          requiredSec: 0.05,
          immediate: d < 0.62,
        };
      }
    }

    // Finale (Nyx 2056): Approaching East exit double door carrying brass key unlocks & opens it
    if (cat.id === 'nyx' && state.hasMusicKey && !state.doorUnlocked && cat.y < 0.42) {
      if (
        Math.abs(cat.z - MUSIC_DOOR_POS.z) < 1.36 &&
        cat.x >= MUSIC_DOOR_POS.x - 1.38
      ) {
        return {
          id: 'music_door_unlock',
          mode: 'step',
          requiredSec: 0.1,
        };
      }
    }

    return null;
  }

  if (state.roomId === 'room3') {
    // Action 1 (Sol 1920): Pushing against wooden latch on the small window above the pantry (~0.15s)
    if (
      cat.id === 'sol' &&
      !state.kitchenLatchOpened &&
      cat.y >= KITCHEN_PANTRY_SILL_Y - 0.24
    ) {
      const d = Math.hypot(cat.x - KITCHEN_LATCH_POS.x, cat.z - KITCHEN_LATCH_POS.z);
      const align = pushAlignment(cat.x, cat.z, KITCHEN_LATCH_POS.x, KITCHEN_LATCH_POS.z, inputDirX, inputDirZ);
      if ((d < 0.94 && align > 0.1) || (d < 0.62 && (inputMoving || justLanded))) {
        return {
          id: 'kitchen_latch',
          mode: 'push',
          requiredSec: 0.15,
        };
      }
    }

    // Action 2 (Sol 1920): Pushing the 2 heavy preserves jars off the high shelf into the dumbwaiter (~0.15s each)
    if (cat.id === 'sol' && cat.y >= KITCHEN_JAR_SHELF_Y - 0.24) {
      const jars: Array<{ id: 'kitchen_jar_1' | 'kitchen_jar_2'; dropped: boolean; x: number; z: number }> = [
        { id: 'kitchen_jar_1', dropped: state.kitchenJar1Dropped, x: KITCHEN_JAR1_POS.x, z: KITCHEN_JAR1_POS.z },
        { id: 'kitchen_jar_2', dropped: state.kitchenJar2Dropped, x: KITCHEN_JAR2_POS.x, z: KITCHEN_JAR2_POS.z },
      ];
      let bestJar: { id: 'kitchen_jar_1' | 'kitchen_jar_2'; dist: number } | null = null;
      for (const j of jars) {
        if (j.dropped) continue;
        const d = Math.hypot(cat.x - j.x, cat.z - j.z);
        const align = pushAlignment(cat.x, cat.z, j.x, j.z, inputDirX, inputDirZ);
        if ((d < 0.82 && align > 0.12) || (d < 0.46 && (inputMoving || justLanded))) {
          if (!bestJar || d < bestJar.dist) {
            bestJar = { id: j.id, dist: d };
          }
        }
      }
      if (bestJar) {
        return {
          id: bestJar.id,
          mode: 'push',
          requiredSec: 0.15,
        };
      }
    }

    // Action 3 (Nyx 2022): Walking into collapsed pantry spontaneously picks up the brass key in mouth
    if (
      cat.id === 'nyx' &&
      state.kitchenLatchOpened &&
      !state.hasKitchenKey &&
      !state.doorUnlocked &&
      cat.y < 0.36
    ) {
      const d = Math.hypot(cat.x - KITCHEN_KEY_POS.x, cat.z - KITCHEN_KEY_POS.z);
      if (d < 0.78) {
        return {
          id: 'kitchen_key_pickup',
          mode: 'step',
          requiredSec: 0.05,
          immediate: d < 0.56,
        };
      }
    }

    // Finale (Nyx 2022): Reaching high service exit window sill carrying brass key unlocks & swings it open!
    if (
      cat.id === 'nyx' &&
      state.hasKitchenKey &&
      !state.doorUnlocked &&
      cat.y >= KITCHEN_EXIT_WINDOW_Y - 0.28
    ) {
      const d = Math.hypot(cat.x - KITCHEN_EXIT_WINDOW_POS.x, cat.z - KITCHEN_EXIT_WINDOW_POS.z);
      if (d < 0.94) {
        return {
          id: 'kitchen_window_unlock',
          mode: 'step',
          requiredSec: 0.12,
        };
      }
    }

    return null;
  }

  if (state.roomId === 'room2') {
    // Action 1 (Nyx in 2022): Stepping or jumping onto the open moonlit notebook flutters pages immediately!
    if (cat.id === 'nyx' && !state.notebookRead && cat.y >= STUDY_BAY_TOP_Y - 0.22) {
      const tx = LADDER_STOP_X.left;
      const tz = STUDY_BOOKCASE_Z + 0.08;
      const d = Math.hypot(cat.x - tx, cat.z - tz);
      if (d < 0.84) {
        return {
          id: 'study_notebook',
          mode: 'step',
          requiredSec: 0.08,
          immediate: justLanded && d < 0.86,
        };
      }
    }

    // Action 2 (Sol in 1920): Approaching/pushing into the taut hemp rope starts spontaneous ~1s claw scratching!
    if (cat.id === 'sol' && !state.ropeCut && cat.y < 0.38) {
      const seg = pointToSegmentDist2D(
        cat.x,
        cat.z,
        STUDY_ROPE_POS.x,
        STUDY_ROPE_POS.z,
        -0.46,
        STUDY_RAIL_Z,
      );
      const align = pushAlignment(cat.x, cat.z, seg.cx, seg.cz, inputDirX, inputDirZ);
      const facingRope =
        Math.sin(cat.rotY) * (seg.cx - cat.x) + Math.cos(cat.rotY) * (seg.cz - cat.z) > -0.1;
      // Start/continue scratching if pushing into the rope within 0.92m OR standing right against it (<0.68m)
      if ((seg.dist < 0.94 && align > 0.14) || (seg.dist < 0.68 && (!inputMoving || align > -0.2) && facingRope)) {
        return {
          id: 'study_rope',
          mode: 'scratch',
          requiredSec: 1.0,
        };
      }
    }

    // Action 3 (Sol in 1920): Pushing against or landing right beside the highlighted red book swats it down (~0.15s)
    if (
      cat.id === 'sol' &&
      state.notebookRead &&
      !state.redBookDropped &&
      cat.y >= STUDY_BAY_TOP_Y - 0.22
    ) {
      const tx = LADDER_STOP_X.right + 0.11;
      const tz = STUDY_BOOKCASE_Z + 0.02;
      const d = Math.hypot(cat.x - tx, cat.z - tz);
      const align = pushAlignment(cat.x, cat.z, tx, tz, inputDirX, inputDirZ);
      if ((d < 0.92 && align > 0.12) || (d < 0.56 && (inputMoving || justLanded))) {
        return {
          id: 'study_red_book',
          mode: 'push',
          requiredSec: 0.15,
        };
      }
    }

    // Action 4 (Nyx in 2022): Bumping or leaping against the snagged brass counterweight swings it free!
    if (
      cat.id === 'nyx' &&
      state.redBookDropped &&
      !state.counterweightFreed &&
      cat.y >= 1.42
    ) {
      const tx = LADDER_STOP_X.center;
      const tz = STUDY_BOOKCASE_Z + 0.56;
      const d = Math.hypot(cat.x - tx, cat.z - tz);
      const align = pushAlignment(cat.x, cat.z, tx, tz, inputDirX, inputDirZ);
      const airborneLeapHit = !cat.grounded && d < 1.04;
      if (airborneLeapHit || (d < 1.02 && align > 0.1) || (d < 0.68 && (inputMoving || justLanded))) {
        return {
          id: 'study_counterweight',
          mode: 'push',
          requiredSec: 0.15,
          immediate: airborneLeapHit,
        };
      }
    }

    return null;
  }

  // --- ROOM 1 (Il Salotto): 100% Physical, Zero Magic ---
  const woodenBoxLanded = opts?.woodenBoxLanded ?? state.woodenBoxDropped;
  const chestReadyForKey = opts?.chestReadyForKey ?? state.chestOpened;

  // Action 1 (Sol in 1920): Jumping onto side table & pushing ceramic water pitcher onto parquet (~0.15s)
  if (cat.id === 'sol' && !state.waterSpilled && cat.y >= room.sideTableTopY - 0.14) {
    const tx = room.sideTablePos.x;
    const tz = room.sideTablePos.z - 0.14;
    const d = Math.hypot(cat.x - tx, cat.z - tz);
    const align = pushAlignment(cat.x, cat.z, tx, tz, inputDirX, inputDirZ);
    if ((d < 0.8 && align > 0.12) || (d < 0.5 && (inputMoving || justLanded))) {
      return {
        id: 'water_pitcher',
        mode: 'push',
        requiredSec: 0.15,
      };
    }
  }

  // Action 2 (Sol in 1920, independent order): Claw-scratching the braided hemp rope binding the chest (~1.0s)
  if (cat.id === 'sol' && !state.chestRopeCut && cat.y < 0.34) {
    const rect = pointToRectDist2D(cat.x, cat.z, room.chestPos.x, room.chestPos.z, 1.12, 0.78);
    const align = pushAlignment(cat.x, cat.z, rect.cx, rect.cz, inputDirX, inputDirZ);
    const facingChest =
      Math.sin(cat.rotY) * (rect.cx - cat.x) + Math.cos(cat.rotY) * (rect.cz - cat.z) > -0.08;
    if ((rect.dist < 0.74 && align > 0.12) || (rect.dist < 0.58 && (!inputMoving || align > -0.2) && facingChest)) {
      return {
        id: 'chest_rope',
        mode: 'scratch',
        requiredSec: 1.0,
      };
    }
  }

  // Action 3 (Nyx in 2022): Bumping/pushing closed wooden box off the tilted bookshelf top-left edge (~0.15s)
  if (cat.id === 'nyx' && !state.woodenBoxDropped && cat.y >= room.bookshelfTopY - 0.28) {
    const tx = room.bookshelfPos.x + 0.16;
    const tz = room.bookshelfPos.z + 0.36;
    const d = Math.hypot(cat.x - tx, cat.z - tz);
    const align = pushAlignment(cat.x, cat.z, tx, tz, inputDirX, inputDirZ);
    if ((d < 0.88 && align > 0.1) || (d < 0.56 && (inputMoving || justLanded))) {
      return {
        id: 'wooden_box',
        mode: 'push',
        requiredSec: 0.15,
      };
    }
  }

  // Action 4a (Nyx in 2022): Walking over the small brass key spontaneously picks it up in her mouth
  if (
    cat.id === 'nyx' &&
    state.woodenBoxDropped &&
    woodenBoxLanded &&
    !state.hasChestKey &&
    !state.chestOpened &&
    cat.y < 0.32
  ) {
    const d = Math.hypot(cat.x - room.brassKeyPos.x, cat.z - room.brassKeyPos.z);
    if (d < 0.74) {
      return {
        id: 'brass_key_pickup',
        mode: 'step',
        requiredSec: 0.05,
        immediate: d < 0.54,
      };
    }
  }

  // Action 4b (Nyx in 2022): Approaching central chest with brass key in mouth (unlocks if rope cut, rattles if bound!)
  if (cat.id === 'nyx' && state.hasChestKey && !state.chestOpened && cat.y < 0.32) {
    const rect = pointToRectDist2D(cat.x, cat.z, room.chestPos.x, room.chestPos.z, 1.12, 0.78);
    if (rect.dist < 0.66) {
      return {
        id: 'chest_unlock',
        mode: 'step',
        requiredSec: 0.12,
      };
    }
  }

  // Action 4c (Nyx in 2022): Taking wrought-iron door key in mouth from opened chest
  if (
    cat.id === 'nyx' &&
    state.chestOpened &&
    chestReadyForKey &&
    !state.hasDoorKey &&
    !state.doorUnlocked &&
    cat.y < 0.32
  ) {
    const rect = pointToRectDist2D(cat.x, cat.z, room.chestPos.x, room.chestPos.z, 1.12, 0.78);
    if (rect.dist < 0.78) {
      return {
        id: 'door_key_pickup',
        mode: 'step',
        requiredSec: 0.1,
      };
    }
  }

  // Action 4d (Nyx in 2022): Reaching North double doors with iron key in mouth physically unlocks them
  if (cat.id === 'nyx' && state.hasDoorKey && !state.doorUnlocked && cat.y < 0.38) {
    if (
      Math.abs(cat.x - room.doorPos.x) < 1.28 &&
      cat.z <= room.doorPos.z + 1.38
    ) {
      return {
        id: 'parlor_door_unlock',
        mode: 'step',
        requiredSec: 0.1,
      };
    }
  }

  return null;
}

export function applyPuzzleInteraction(
  state: RoomRuntimeState,
  catId: CatId,
  targetId: PuzzleInteractId,
): boolean {
  // Room 1 interactions (100% physical)
  if (targetId === 'water_pitcher' && catId === 'sol' && !state.waterSpilled) {
    state.waterSpilled = true;
    return true;
  }

  if (targetId === 'chest_rope' && catId === 'sol' && !state.chestRopeCut) {
    state.chestRopeCut = true;
    return true;
  }

  if (targetId === 'wooden_box' && catId === 'nyx' && !state.woodenBoxDropped) {
    state.woodenBoxDropped = true;
    return true;
  }

  if (
    targetId === 'brass_key_pickup' &&
    catId === 'nyx' &&
    state.woodenBoxDropped &&
    !state.hasChestKey &&
    !state.chestOpened
  ) {
    state.hasChestKey = true;
    return true;
  }

  if (
    targetId === 'chest_unlock' &&
    catId === 'nyx' &&
    state.hasChestKey &&
    !state.chestOpened &&
    state.chestRopeCut
  ) {
    state.chestOpened = true;
    state.hasChestKey = false;
    return true;
  }

  if (
    targetId === 'door_key_pickup' &&
    catId === 'nyx' &&
    state.chestOpened &&
    !state.hasDoorKey &&
    !state.doorUnlocked
  ) {
    state.hasDoorKey = true;
    return true;
  }

  if (
    targetId === 'parlor_door_unlock' &&
    catId === 'nyx' &&
    state.hasDoorKey &&
    !state.doorUnlocked
  ) {
    state.doorUnlocked = true;
    state.hasDoorKey = false;
    return true;
  }

  // Room 2 interactions (100% untouched)
  if (targetId === 'study_rope' && catId === 'sol' && !state.ropeCut) {
    state.ropeCut = true;
    state.ladderStop = 'right';
    return true;
  }

  if (targetId === 'study_notebook' && catId === 'nyx' && !state.notebookRead) {
    state.notebookRead = true;
    return true;
  }

  if (
    targetId === 'study_red_book' &&
    catId === 'sol' &&
    state.notebookRead &&
    !state.redBookDropped
  ) {
    state.redBookDropped = true;
    return true;
  }

  if (
    targetId === 'study_counterweight' &&
    catId === 'nyx' &&
    state.redBookDropped &&
    !state.counterweightFreed
  ) {
    state.counterweightFreed = true;
    return true;
  }

  // Room 3 interactions (La Cucina — 100% physical, independent action order, zero softlocks)
  if (targetId === 'kitchen_latch' && catId === 'sol' && !state.kitchenLatchOpened) {
    state.kitchenLatchOpened = true;
    return true;
  }

  if (targetId === 'kitchen_jar_1' && catId === 'sol' && !state.kitchenJar1Dropped) {
    state.kitchenJar1Dropped = true;
    return true;
  }

  if (targetId === 'kitchen_jar_2' && catId === 'sol' && !state.kitchenJar2Dropped) {
    state.kitchenJar2Dropped = true;
    return true;
  }

  if (
    targetId === 'kitchen_key_pickup' &&
    catId === 'nyx' &&
    state.kitchenLatchOpened &&
    !state.hasKitchenKey &&
    !state.doorUnlocked
  ) {
    state.hasKitchenKey = true;
    return true;
  }

  if (
    targetId === 'kitchen_window_unlock' &&
    catId === 'nyx' &&
    state.hasKitchenKey &&
    !state.doorUnlocked
  ) {
    state.doorUnlocked = true;
    state.hasKitchenKey = false;
    return true;
  }

  // Room 4 interactions (La Sala da Musica — 100% physical, independent action order, zero softlocks)
  if (targetId === 'music_tassel' && catId === 'sol' && !state.musicCurtainDropped) {
    state.musicCurtainDropped = true;
    return true;
  }

  if (targetId === 'music_metronome' && catId === 'sol' && !state.musicMetronomeWedged) {
    state.musicMetronomeWedged = true;
    return true;
  }

  if (
    targetId === 'music_key_pickup' &&
    catId === 'nyx' &&
    state.musicMetronomeWedged &&
    !state.hasMusicKey &&
    !state.doorUnlocked
  ) {
    state.hasMusicKey = true;
    return true;
  }

  if (
    targetId === 'music_door_unlock' &&
    catId === 'nyx' &&
    state.hasMusicKey &&
    !state.doorUnlocked
  ) {
    state.doorUnlocked = true;
    state.hasMusicKey = false;
    return true;
  }

  return false;
}
