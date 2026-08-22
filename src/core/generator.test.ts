import { describe, it, expect } from 'vitest'
import { genPuzzle, buildBoard, boardTrue, allValid, enumerateMoves } from './generator'
import type { BoardToken } from './board'

function solvableInOne(startChars: string[]): boolean {
  const b = buildBoard(startChars as any)
  return (enumerateMoves(b) as BoardToken[][]).some(nb => allValid(nb) && boardTrue(nb))
}

describe('generator', () => {
  for (const digits of [1, 2, 3] as const) {
    it(`digits ${digits}: 2000 关全部开局为假且 1 步可解`, () => {
      for (let i = 0; i < 2000; i++) {
        const p = genPuzzle(3, digits)
        expect(p).toBeTruthy()
        expect(allValid(buildBoard(p!.start as any))).toBe(true)
        expect(boardTrue(buildBoard(p!.start as any))).toBe(false)
        expect(solvableInOne(p!.start)).toBe(true)
      }
    })
  }
})
