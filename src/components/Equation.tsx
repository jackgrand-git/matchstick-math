import { View, Text } from '@tarojs/components'
import type { BoardToken } from '../core/board'
import Digit from './Digit'
import './Equation.scss'

interface EquationProps {
  board: BoardToken[]
}

export default function Equation({ board }: EquationProps) {
  return (
    <View className='equation'>
      {board.map((t, ti) =>
        t.type === 'op' ? (
          <Text key={ti} className='op'>
            {t.sym}
          </Text>
        ) : (
          <Digit key={ti} ti={ti} token={t} />
        )
      )}
    </View>
  )
}
