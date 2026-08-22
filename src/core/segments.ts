// 七段数码管：段名 / 数字-段映射 / 段签名反查 / 几何布局（真值来源，与原型一致）
export const SEG_NAMES = ['a', 'b', 'c', 'd', 'e', 'f', 'g'] as const
export type SegName = (typeof SEG_NAMES)[number]

export const DIGIT_SEGS: Record<string, string[]> = {
  '0': ['a', 'b', 'c', 'd', 'e', 'f'],
  '1': ['b', 'c'],
  '2': ['a', 'b', 'g', 'e', 'd'],
  '3': ['a', 'b', 'g', 'c', 'd'],
  '4': ['f', 'g', 'b', 'c'],
  '5': ['a', 'f', 'g', 'c', 'd'],
  '6': ['a', 'f', 'g', 'e', 'd', 'c'],
  '7': ['a', 'b', 'c'],
  '8': ['a', 'b', 'c', 'd', 'e', 'f', 'g'],
  '9': ['a', 'b', 'c', 'd', 'f', 'g'],
}

export const SIG2DIGIT: Record<string, number> = {}
for (const d of Object.keys(DIGIT_SEGS)) {
  SIG2DIGIT[DIGIT_SEGS[d].slice().sort().join('')] = Number(d)
}

export interface SegGeo {
  o: 'h' | 'v'
  x: number
  y: number
}

// 火柴数字盒内的七段坐标（与原型 66x122 盒一致，供 Digit 组件定位）
export const SEG_GEO: Record<string, SegGeo> = {
  a: { o: 'h', x: 8, y: 0 },
  f: { o: 'v', x: 0, y: 8 },
  b: { o: 'v', x: 57, y: 8 },
  g: { o: 'h', x: 8, y: 57 },
  e: { o: 'v', x: 0, y: 64 },
  c: { o: 'v', x: 57, y: 64 },
  d: { o: 'h', x: 8, y: 113 },
}
