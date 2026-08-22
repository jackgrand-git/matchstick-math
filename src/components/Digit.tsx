import { View } from '@tarojs/components'
import { SEG_NAMES, SEG_GEO } from '../core/segments'
import type { DigitToken } from '../core/board'
import type { HintMove } from '../core/hints'
import { useGameStore } from '../store/gameStore'
import './Digit.scss'

interface DigitProps {
  ti: number
  token: DigitToken
  hintMoves?: HintMove[]
}

export default function Digit({ ti, token, hintMoves }: DigitProps) {
  const toggleSegment = useGameStore((s) => s.toggleSegment)
  const hintSegs = new Set((hintMoves ?? []).map((m) => m.seg))
  return (
    <View className='digit'>
      {SEG_NAMES.map((seg) => {
        const g = SEG_GEO[seg]
        const on = token.on.has(seg)
        const hinted = on && hintSegs.has(seg)
        return (
          <View
            key={seg}
            className={`seg ${g.o} ${on ? 'on' : 'off'}${hinted ? ' seg--hint' : ''}`}
            style={{ left: `${g.x}px`, top: `${g.y}px` }}
            onClick={() => toggleSegment(ti, seg)}
          />
        )
      })}
    </View>
  )
}
