import { DIGIT_SEGS, SEG_NAMES } from './segments'
import type { BoardToken, Token } from './board'

export interface HintMove {
  ti: number
  seg: string
}

export interface Hint {
  removes: HintMove[]
  adds: HintMove[]
}

// 对比当前棋盘与目标解，给出「需移走 / 需放入」的段集合
export function computeHint(board: BoardToken[], solution: Token[]): Hint {
  const removes: HintMove[] = []
  const adds: HintMove[] = []
  for (let ti = 0; ti < board.length; ti++) {
    const t = board[ti]
    if (t.type !== 'digit') continue
    const want = new Set(DIGIT_SEGS[solution[ti]])
    SEG_NAMES.forEach((seg) => {
      const has = t.on.has(seg)
      const need = want.has(seg)
      if (has && !need) removes.push({ ti, seg })
      if (!has && need) adds.push({ ti, seg })
    })
  }
  return { removes, adds }
}
