import { DIGIT_SEGS, SIG2DIGIT } from './segments'

export type Token = string

export interface DigitToken {
  type: 'digit'
  on: Set<string>
}

export interface OpToken {
  type: 'op'
  sym: string
}

export type BoardToken = DigitToken | OpToken

export function buildBoard(tokens: Token[]): BoardToken[] {
  return tokens.map((tok) => {
    if (tok === '+' || tok === '-' || tok === '=') return { type: 'op', sym: tok }
    return { type: 'digit', on: new Set(DIGIT_SEGS[tok]) }
  })
}

export function cloneBoard(b: BoardToken[]): BoardToken[] {
  return b.map((t) =>
    t.type === 'op' ? { type: 'op', sym: t.sym } : { type: 'digit', on: new Set(t.on) }
  )
}

export function digitOf(t: DigitToken): number | null {
  const sig = Array.from(t.on).sort().join('')
  return Object.prototype.hasOwnProperty.call(SIG2DIGIT, sig) ? SIG2DIGIT[sig] : null
}

export function boardToChars(b: BoardToken[]): Token[] {
  return b.map((t) => (t.type === 'op' ? t.sym : String(digitOf(t))))
}

export function allValid(b: BoardToken[]): boolean {
  return b.every((t) => t.type === 'op' || digitOf(t) !== null)
}

export type Part = { t: 'n'; v: number } | { t: 'o'; v: string }

export interface ParsedBoard {
  ok: boolean
  parts: Part[]
}

export function parseBoard(b: BoardToken[]): ParsedBoard {
  const parts: Part[] = []
  let num = ''
  let ok = true
  b.forEach((t) => {
    if (t.type === 'digit') {
      const d = digitOf(t)
      if (d === null) ok = false
      else num += d
    } else {
      if (num !== '') {
        parts.push({ t: 'n', v: parseInt(num, 10) })
        num = ''
      }
      parts.push({ t: 'o', v: t.sym })
    }
  })
  if (num !== '') parts.push({ t: 'n', v: parseInt(num, 10) })
  return { ok, parts }
}

function evalSide(arr: Part[]): number {
  if (!arr.length) return NaN
  let acc = (arr[0] as { t: 'n'; v: number }).v
  for (let i = 1; i < arr.length; i += 2) {
    const op = (arr[i] as { t: 'o'; v: string }).v
    const rhs = (arr[i + 1] as { t: 'n'; v: number }).v
    acc = op === '+' ? acc + rhs : acc - rhs
  }
  return acc
}

export function boardTrue(b: BoardToken[]): boolean {
  const r = parseBoard(b)
  if (!r.ok) return false
  const sides: Part[][] = [[]]
  let si = 0
  r.parts.forEach((p) => {
    if (p.t === 'o' && p.v === '=') {
      sides.push([])
      si++
    } else {
      sides[si].push(p)
    }
  })
  if (sides.length < 2) return false
  const vals = sides.map(evalSide)
  if (vals.some((v) => isNaN(v))) return false
  return vals.every((v) => v === vals[0])
}
