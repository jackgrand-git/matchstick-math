import { create } from 'zustand'
import { buildBoard, cloneBoard, allValid, boardTrue } from '../core/board'
import type { BoardToken, DigitToken } from '../core/board'
import { computeHint } from '../core/hints'
import type { Hint } from '../core/hints'
import { genPuzzle, diffForLevel, FIXED_LEVELS } from '../core/generator'
import type { Level } from '../core/generator'

export interface UndoEntry {
  board: BoardToken[]
  pool: number
  moves: number
}

export interface Settings {
  sound: boolean
  digits: 1 | 2 | 3
  mode: 'easy' | 'challenge'
}

export type CheckResult = 'solved' | 'pool' | 'invalid' | 'wrong'

export interface TimerState {
  startAt: number
  elapsed: number
}

export interface GameState {
  levelIdx: number
  level: Level
  board: BoardToken[]
  pool: number
  moves: number
  undoStack: UndoEntry[]
  redoStack: UndoEntry[]
  settings: Settings
  solved: boolean
  hint: Hint | null
  timer: TimerState | null
  loadLevel: (idx: number) => void
  resetLevel: () => void
  toggleSegment: (ti: number, seg: string) => void
  undo: () => void
  redo: () => void
  toggleSound: () => void
  setDigits: (d: 1 | 2 | 3) => void
  setMode: (mode: 'easy' | 'challenge') => void
  showHint: () => Hint
  clearHint: () => void
  check: () => CheckResult
}

// 第 1 关在 1 位数时用固定题面便于回归；否则按难度动态生成
function makeLevel(idx: number, digits: 1 | 2 | 3, mode: 'easy' | 'challenge'): Level {
  if (mode === 'easy' && idx === 0 && digits === 1) return { ...FIXED_LEVELS[0], id: 1 }
  const base = diffForLevel(idx)
  const diff: 1 | 2 | 3 = mode === 'challenge' ? (Math.min(3, base + 1) as 1 | 2 | 3) : base
  const p = genPuzzle(diff, digits)
  if (!p) return { ...FIXED_LEVELS[0], id: idx + 1 }
  return { id: idx + 1, start: p.start, solution: p.sol, diff }
}

export const useGameStore = create<GameState>((set, get) => ({
  levelIdx: 0,
  level: makeLevel(0, 1, 'easy'),
  board: buildBoard(FIXED_LEVELS[0].start),
  pool: 0,
  moves: 0,
  undoStack: [],
  redoStack: [],
  settings: { sound: true, digits: 1, mode: 'easy' },
  solved: false,
  hint: null,
  timer: null,

  loadLevel: (idx) => {
    const level = makeLevel(idx, get().settings.digits, get().settings.mode)
    set({
      levelIdx: idx,
      level,
      board: buildBoard(level.start),
      pool: 0,
      moves: 0,
      undoStack: [],
      redoStack: [],
      solved: false,
      hint: null,
      timer: null,
    })
  },

  resetLevel: () => {
    get().loadLevel(get().levelIdx)
  },

  toggleSegment: (ti, seg) => {
    const { board, pool, moves, undoStack, settings, timer } = get()
    const t = board[ti]
    if (t.type !== 'digit') return
    const on = t.on.has(seg)
    if (!on && pool <= 0) return
    const nb = cloneBoard(board)
    const nt = nb[ti] as DigitToken
    const entry: UndoEntry = { board: cloneBoard(board), pool, moves }
    const nextTimer =
      settings.mode === 'challenge' && timer === null
        ? { startAt: Date.now(), elapsed: 0 }
        : timer
    if (on) {
      nt.on.delete(seg)
      set({
        board: nb,
        pool: pool + 1,
        moves,
        undoStack: [...undoStack, entry],
        redoStack: [],
        solved: false,
        timer: nextTimer,
      })
    } else {
      nt.on.add(seg)
      const nextPool = pool - 1
      const nextMoves = moves + 1
      const solved = nextPool === 0 && allValid(nb) && boardTrue(nb)
      set({
        board: nb,
        pool: nextPool,
        moves: nextMoves,
        undoStack: [...undoStack, entry],
        redoStack: [],
        solved,
        timer: nextTimer,
      })
    }
  },

  undo: () => {
    const { undoStack, redoStack, board, pool, moves } = get()
    if (!undoStack.length) return
    const prev = undoStack[undoStack.length - 1]
    set({
      undoStack: undoStack.slice(0, -1),
      redoStack: [...redoStack, { board: cloneBoard(board), pool, moves }],
      board: cloneBoard(prev.board),
      pool: prev.pool,
      moves: prev.moves,
      solved: false,
    })
  },

  redo: () => {
    const { undoStack, redoStack, board, pool, moves } = get()
    if (!redoStack.length) return
    const next = redoStack[redoStack.length - 1]
    set({
      redoStack: redoStack.slice(0, -1),
      undoStack: [...undoStack, { board: cloneBoard(board), pool, moves }],
      board: cloneBoard(next.board),
      pool: next.pool,
      moves: next.moves,
      solved: next.pool === 0 && allValid(next.board) && boardTrue(next.board),
    })
  },

  toggleSound: () => {
    set((s) => ({ settings: { ...s.settings, sound: !s.settings.sound } }))
  },

  setDigits: (d) => {
    set((s) => ({ settings: { ...s.settings, digits: d } }))
    get().loadLevel(get().levelIdx)
  },

  setMode: (mode) => {
    set((s) => ({
      settings: { ...s.settings, mode },
      timer: mode === 'easy' ? null : s.timer,
    }))
  },

  showHint: () => {
    const { board, level } = get()
    const hint = computeHint(board, level.solution)
    set({ hint })
    return hint
  },

  clearHint: () => {
    set({ hint: null })
  },

  check: () => {
    const { board, pool, timer } = get()
    if (pool > 0) return 'pool'
    if (!allValid(board)) return 'invalid'
    if (boardTrue(board)) {
      set({
        solved: true,
        timer: timer ? { ...timer, elapsed: Date.now() - timer.startAt } : timer,
      })
      return 'solved'
    }
    return 'wrong'
  },
}))
