import { View, Text } from '@tarojs/components'
import { useGameStore } from '../store/gameStore'
import Stick from './Stick'
import './Pool.scss'

export default function Pool() {
  const pool = useGameStore((s) => s.pool)
  return (
    <View className='pool'>
      <View className='pool-head'>
        <Text>火柴池</Text>
        <Text className='pool-count'>{pool}</Text>
      </View>
      <View className='pool-slots'>
        {pool === 0 ? (
          <Text className='pool-empty'>空空的～点亮的火柴移进来</Text>
        ) : (
          Array.from({ length: pool }).map((_, i) => <Stick key={i} size='sm' />)
        )}
      </View>
    </View>
  )
}
