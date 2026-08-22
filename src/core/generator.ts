import {
  buildBoard,
  cloneBoard,
  boardToChars,
  allValid,
  boardTrue,
} from './board'
import type { BoardToken, Token, DigitToken } from './board'
import { SEG_NAMES } from './segments'

export { buildBoard, allValid, boardTrue } from './board'

export interface Level {
  id: number
  start: Token[]
  solution: Token[]
  diff: 1 | 2 | 3
  hint?: string
}

// M2 起从 genPuzzle 动态拿关；第 1 关保留固定题面便于回归
export const FIXED_LEVELS: Level[] = [
  {
    id: 1,
    start: ['1', '+', '1', '=', '3'],
    solution: ['1', '+', '1', '=', '2'],
    diff: 1,
    hint: '把 3 的右下那根火柴，移到左下',
  },
]

export function tokensFrom(a: number, op: string, b: number, c: number): Token[] {
  return String(a)
    .split('')
    .concat([op], String(b).split(''), ['='], String(c).split(''))
}

function randInt(n: number): number {
  return Math.floor(Math.random() * n)
}

export function randomTrueEq(diff: number, digits = 1): Token[] {
  if (digits === 1) {
    const maxRes = diff === 1 ? 5 : 9
    for (;;) {
      const op = diff === 1 ? '+' : Math.random() < 0.5 ? '+' : '-'
      let a: number
      let b: number
      let c: number
      if (op === '+') {
        a = randInt(maxRes + 1)
        b = randInt(maxRes + 1 - a)
        c = a + b
      } else {
        a = randInt(10)
        b = randInt(a + 1)
        c = a - b
      }
      if (a <= 9 && b <= 9 && c >= 0 && c <= 9) {
        return [String(a), op, String(b), '=', String(c)]
      }
    }
  }
  const lo = Math.pow(10, digits - 1)
  const hi = Math.pow(10, digits) - 1
  for (;;) {
    const op = Math.random() < 0.5 ? '+' : '-'
    let x = lo + randInt(hi - lo + 1)
    let y = lo + randInt(hi - lo + 1)
    let z: number
    if (op === '+') {
      z = x + y
    } else {
      if (y > x) {
        const t = x
        x = y
        y = t
      }
      z = x - y
    }
    if (z < 0) continue
    return tokensFrom(x, op, y, z)
  }
}

// 枚举所有「取一根 + 放一处」的单根移动，返回仍为合法数字的棋盘
// （含成立结果，便于调用方判定 1 步可解）
export function enumerateMoves(board: BoardToken[]): BoardToken[][] {
  const lit: { ti: number; seg: string }[] = []
  const unlit: { ti: number; seg: string }[] = []
  board.forEach((t, ti) => {
    if (t.type !== 'digit') return
    SEG_NAMES.forEach((seg) => {
      ;(t.on.has(seg) ? lit : unlit).push({ ti, seg })
    })
  })
  const res: BoardToken[][] = []
  lit.forEach((L) => {
    unlit.forEach((U) => {
      const nb = cloneBoard(board)
      const nd = nb[L.ti] as DigitToken
      const nu = nb[U.ti] as DigitToken
      nd.on.delete(L.seg)
      nu.on.add(U.seg)
      if (allValid(nb)) res.push(nb)
    })
  })
  return res
}

export interface Puzzle {
  start: string[]
  sol: Token[]
  diff: number
  digits: number
}

// 反向构造：成立等式 → 一次合法单根移动 → 开局为假但 1 步可解的题面
export function genPuzzle(diff: number, digits = 1): Puzzle | null {
  for (let tries = 0; tries < 400; tries++) {
    const eqTokens = randomTrueEq(diff, digits)
    const trueBoard = buildBoard(eqTokens)
    const moves = enumerateMoves(trueBoard).filter((nb) => !boardTrue(nb))
    if (!moves.length) continue
    const start = moves[randInt(moves.length)]
    return { start: boardToChars(start), sol: eqTokens, diff, digits }
  }
  return { start: ['1', '+', '1', '=', '3'], sol: ['1', '+', '1', '=', '2'], diff, digits: 1 }
}

export function diffForLevel(i: number): 1 | 2 | 3 {
  return i < 5 ? 1 : i < 12 ? 2 : 3
}
