import { RoomBlueprint, RoomId, RoomRuntimeState } from './types';

/**
 * Single handcrafted Victorian Parlor ("Il Salotto Vittoriano") aligned across
 * 1920 (Sol, warm amber) and 2022 (Nyx, cool moonlight):
 * - 100% physically grounded puzzle: water pitcher on side table -> rotted sunken parquet under
 *   bookshelf's left foot in 2022 -> tilted bookshelf with 3 slid-out wooden drawers -> wooden box
 *   falls & breaks open -> brass key in Nyx's mouth -> rope-bound chest (cut by Sol in 1920) ->
 *   iron door key in Nyx's mouth -> North double doors!
 */
export function createVictorianParlorBlueprint(): RoomBlueprint {
  const width = 12.6;
  const depth = 10.4;
  const hw = width / 2;
  const hd = depth / 2;
  const t = 0.5;

  return {
    title: 'Il Salotto Vittoriano',
    width,
    depth,
    spawnSol: { x: -1.15, z: 2.35 },
    spawnNyx: { x: 1.95, z: 2.35 },
    doorPos: { x: 0, z: -hd + 0.72 },
    walls: [
      // Full-height back walls (North & West)
      { id: 'wall_n', x: 0, z: -hd - t / 2, w: width + t * 2, d: t, h: 4.15, kind: 'wall' },
      { id: 'wall_w', x: -hw - t / 2, z: 0, w: t, d: depth + t, h: 4.15, kind: 'wall' },
      // Low cutaway diorama curbs (South & East) for unobstructed 3/4 view
      { id: 'wall_s', x: 0, z: hd + t / 2, w: width + t * 2, d: t, h: 0.34, kind: 'cutaway' },
      { id: 'wall_e', x: hw + t / 2, z: 0, w: t, d: depth + t, h: 0.34, kind: 'cutaway' },
    ],
    // Aligned key puzzle landmarks (same spot in 1920 & 2022)
    bookshelfPos: { x: -hw + 0.48, z: -1.42 }, // (-5.82, -1.42)
    bookshelfTopY: 2.04,
    sideTablePos: { x: -hw + 0.85, z: -0.18 }, // (-5.45, -0.18) right beside bookshelf's left side
    sideTableTopY: 0.56,
    waterPuddlePos: { x: -hw + 0.74, z: -0.82 }, // (-5.56, -0.82) right under bookshelf's left foot
    chestPos: { x: 0.35, z: 1.15 }, // Central antique chest on the burgundy carpet
    chestTopY: 0.72,
    woodenBoxLandPos: { x: -4.25, z: -1.16 },
    brassKeyPos: { x: -3.62, z: -0.92 },
    // 3 dusty wooden drawers/shelves slid out from the tilted bookshelf in 2022 once floor rots!
    // Forms an effortless cat staircase from the side table (0.56m) right up to the bookshelf top (2.04m)
    drawerLedges: [
      {
        id: 'drawer_ledge_1',
        x: -5.12,
        z: -0.82,
        w: 0.88,
        d: 0.76,
        topY: 0.96,
        timeline: 'future',
        requiresWaterRot: true,
      },
      {
        id: 'drawer_ledge_2',
        x: -5.08,
        z: -1.36,
        w: 0.88,
        d: 0.78,
        topY: 1.38,
        timeline: 'future',
        requiresWaterRot: true,
      },
      {
        id: 'drawer_ledge_3',
        x: -5.1,
        z: -1.88,
        w: 0.88,
        d: 0.78,
        topY: 1.74,
        timeline: 'future',
        requiresWaterRot: true,
      },
    ],
  };
}

export function createInitialRoomState(roomId: RoomId = 'room1'): RoomRuntimeState {
  return {
    roomId,
    waterSpilled: false,
    chestRopeCut: false,
    woodenBoxDropped: false,
    hasChestKey: false,
    chestOpened: false,
    hasDoorKey: false,
    ladderStop: 'center',
    ropeCut: false,
    notebookRead: false,
    redBookDropped: false,
    counterweightFreed: false,
    doorUnlocked: false,
  };
}
