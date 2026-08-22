import { View } from '@tarojs/components'
import { SEG_NAMES, SEG_GEO } from '../core/segments'
import type { DigitToken } from '../core/board'
import { useGameStore } from '../store/gameStore'
import './Digit.scss'

interface DigitProps {
  ti: number
  token: DigitToken
}

export default function Digit({ ti, token }: DigitProps) {
  const toggleSegment = useGameStore((s) => s.toggleSegment)
  return (
    <View className='digit'>
      {SEG_NAMES.map((seg) => {
        const g = SEG_GEO[seg]
        const on = token.on.has(seg)
        return (
          <View
            key={seg}
            className={`seg ${g.o} ${on ? 'on' : 'off'}`}
            style={{ left: `${g.x}px`, top: `${g.y}px` }}
            onClick={() => toggleSegment(ti, seg)}
          />
        )
      })}
    </View>
  )
}
