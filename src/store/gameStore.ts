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
}

export type CheckResult = 'solved' | 'pool' | 'invalid' | 'wrong'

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
  loadLevel: (idx: number) => void
  resetLevel: () => void
  toggleSegment: (ti: number, seg: string) => void
  undo: () => void
  redo: () => void
  toggleSound: () => void
  showHint: () => void
  check: () => CheckResult
}

// 第 1 关用固定题面；后续关按难度动态生成（M1 固定 1 位数）
function makeLevel(idx: number): Level {
  if (idx === 0) return { ...FIXED_LEVELS[0], id: 1 }
  const diff = diffForLevel(idx)
  const p = genPuzzle(diff, 1)
  if (!p) return { ...FIXED_LEVELS[0], id: idx + 1 }
  return { id: idx + 1, start: p.start, solution: p.sol, diff }
}

export const useGameStore = create<GameState>((set, get) => ({
  levelIdx: 0,
  level: makeLevel(0),
  board: buildBoard(FIXED_LEVELS[0].start),
  pool: 0,
  moves: 0,
  undoStack: [],
  redoStack: [],
  settings: { sound: true },
  solved: false,
  hint: null,

  loadLevel: (idx) => {
    const level = makeLevel(idx)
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
    })
  },

  resetLevel: () => {
    get().loadLevel(get().levelIdx)
  },

  toggleSegment: (ti, seg) => {
    const { board, pool, moves, undoStack } = get()
    const t = board[ti]
    if (t.type !== 'digit') return
    const on = t.on.has(seg)
    if (!on && pool <= 0) return
    const nb = cloneBoard(board)
    const nt = nb[ti] as DigitToken
    const entry: UndoEntry = { board: cloneBoard(board), pool, moves }
    if (on) {
      nt.on.delete(seg)
      set({
        board: nb,
        pool: pool + 1,
        moves,
        undoStack: [...undoStack, entry],
        redoStack: [],
        hint: null,
        solved: false,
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
        hint: null,
        solved,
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
      hint: null,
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
      hint: null,
      solved: next.pool === 0 && allValid(next.board) && boardTrue(next.board),
    })
  },

  toggleSound: () => {
    set((s) => ({ settings: { ...s.settings, sound: !s.settings.sound } }))
  },

  showHint: () => {
    const { board, level } = get()
    set({ hint: computeHint(board, level.solution) })
  },

  check: () => {
    const { board, pool } = get()
    if (pool > 0) return 'pool'
    if (!allValid(board)) return 'invalid'
    if (boardTrue(board)) {
      set({ solved: true })
      return 'solved'
    }
    return 'wrong'
  },
}))
