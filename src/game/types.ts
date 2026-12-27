export type CatId = 'nyx' | 'sol';

export type TimelineYear = '1956' | '2056';

export type TimelineView = 'shared' | 'past' | 'future';

export type RunMode = 'local' | 'coop-host' | 'coop-guest';

export interface Vec2 {
  x: number;
  z: number;
}

export interface WallBox {
  id: string;
  x: number;
  z: number;
  w: number;
  d: number;
  h: number;
  kind?: 'wall' | 'cutaway';
}

export interface JumpPlatformDef {
  id: string;
  x: number;
  z: number;
  w: number;
  d: number;
  topY: number;
  /** Optional solid side collider below topY */
  solidBody?: boolean;
  /** Which timeline sees this platform */
  timeline?: TimelineView;
  /** Only active once water has rotted the floor under the bookshelf in 2022 */
  requiresWaterRot?: boolean;
}

export interface RoomBlueprint {
  title: string;
  width: number;
  depth: number;
  spawnSol: Vec2;
  spawnNyx: Vec2;
  doorPos: Vec2;
  walls: WallBox[];
  // Key aligned puzzle landmarks (same coordinates across 1920 & 2022)
  bookshelfPos: Vec2;
  bookshelfTopY: number;
  sideTablePos: Vec2;
  sideTableTopY: number;
  crackPos: Vec2;
  chestPos: Vec2;
  chestTopY: number;
  woodenBoxLandPos: Vec2;
  brassKeyPos: Vec2;
  vineLedges: JumpPlatformDef[];
}

export type CatPostureState =
  | 'standing_idle'
  | 'sitting_down'
  | 'sitting_idle'
  | 'standing_up'
  | 'walk'
  | 'trot'
  | 'gallop'
  | 'airborne'
  | 'crouch';

export interface CatActorState {
  id: CatId;
  x: number;
  y: number;
  z: number;
  rotY: number;
  vx: number;
  vy: number;
  vz: number;
  speed: number;
  grounded: boolean;
  inVent: boolean;
  abilityActive: boolean;
  sprinting?: boolean;
  posture?: CatPostureState;
}

export type RoomId = 'room1' | 'room2' | 'room3' | 'room4';

export type LadderStop = 'left' | 'center' | 'right';

export interface RoomRuntimeState {
  /** Active room identifier ('room1'..'room4') */
  roomId: RoomId;
  /** Room 1 · Action 1 (1956 Sol): Knocked terracotta vine pot onto damp floor crack */
  waterSpilled: boolean;
  /** Room 1 · Action 2 (1956 Sol): Scratched & snapped taut hemp rope binding the central chest */
  chestRopeCut: boolean;
  /** Room 1 · Action 3 (2056 Nyx): Knocked the closed wooden box off the upright bookshelf top */
  woodenBoxDropped: boolean;
  /** Room 1 · Action 4a (2056 Nyx): Carrying the small brass chest key in mouth */
  hasChestKey: boolean;
  /** Room 1 · Action 4b (2056 Nyx): Central chest unlocked & opened (requires chestRopeCut + hasChestKey) */
  chestOpened: boolean;
  /** Room 1 · Action 4c (2056 Nyx): Carrying the wrought-iron door key in mouth */
  hasDoorKey: boolean;
  /** Room 2 · Sliding library ladder stop on the brass rail ('center' until rope cut, then 'right') */
  ladderStop: LadderStop;
  /** Room 2 · Action 2: Sol scratched & snapped the taut hemp tether rope in 1956, releasing the pulley counterweight */
  ropeCut: boolean;
  /** Room 2 · Action 1: Nyx inspected the open moonlit notebook atop Sinistra in 2056 */
  notebookRead: boolean;
  /** Room 2 · Action 3: Sol swatted the highlighted red book atop Destra in 1956 */
  redBookDropped: boolean;
  /** Room 2 · Action 4: Nyx freed the snagged brass counterweight at Centro in 2056 */
  counterweightFreed: boolean;
  /** Room 3 · Action 1 (1956 Sol): Pushed open the wooden latch on the small window above the pantry */
  kitchenLatchOpened: boolean;
  /** Room 3 · Action 2a (1956 Sol): Knocked first heavy preserves jar into the dumbwaiter basket */
  kitchenJar1Dropped: boolean;
  /** Room 3 · Action 2b (1956 Sol): Knocked second heavy preserves jar into the dumbwaiter basket (lowers to mid-height!) */
  kitchenJar2Dropped: boolean;
  /** Room 3 · Action 3 (2056 Nyx): Carrying the brass key from the collapsed pantry in mouth */
  hasKitchenKey: boolean;
  /** Room 4 · Action 1 (1956 Sol): Scratched & freed the velvet curtain tassel cord so drape falls onto piano flank */
  musicCurtainDropped: boolean;
  /** Room 4 · Action 2 (1956 Sol): Pushed heavy brass metronome off music stand so it wedges lid open in 2056 */
  musicMetronomeWedged: boolean;
  /** Room 4 · Action 3 (2056 Nyx): Carrying the brass door key retrieved from inside the grand piano harp */
  hasMusicKey: boolean;
  /** Finale (Room 1..4): Exit door / high service window is unlocked and open */
  doorUnlocked: boolean;
}

export type PuzzleInteractId =
  | 'water_pitcher'
  | 'chest_rope'
  | 'wooden_box'
  | 'brass_key_pickup'
  | 'chest_unlock'
  | 'door_key_pickup'
  | 'parlor_door_unlock'
  | 'study_rope'
  | 'study_notebook'
  | 'study_red_book'
  | 'study_counterweight'
  | 'kitchen_latch'
  | 'kitchen_jar_1'
  | 'kitchen_jar_2'
  | 'kitchen_key_pickup'
  | 'kitchen_window_unlock'
  | 'music_tassel'
  | 'music_metronome'
  | 'music_key_pickup'
  | 'music_door_unlock';

export interface FloatingInteractPrompt {
  id: PuzzleInteractId;
  worldX: number;
  worldY: number;
  worldZ: number;
  screenX: number;
  screenY: number;
  visible: boolean;
  keyHint: string;
}

export interface GameHudSnapshot {
  roomId: RoomId;
  roomLabel: string;
  activeCat: CatId;
  year: TimelineYear;
  doorUnlocked: boolean;
  prompt: FloatingInteractPrompt | null;
}

export type WebRTCMessage =
  | {
      type: 'run:init';
      hostCat: CatId;
      roomState: RoomRuntimeState;
    }
  | {
      type: 'cat:pose';
      cat: CatActorState;
    }
  | {
      type: 'cat:meow';
      catId: CatId;
      x: number;
      z: number;
    }
  | {
      type: 'puzzle:interact';
      catId: CatId;
      targetId: PuzzleInteractId;
    }
  | {
      type: 'room:state';
      state: RoomRuntimeState;
    }
  | {
      type: 'room:completed';
    };
