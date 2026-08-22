import { View, Text } from '@tarojs/components'
import Taro from '@tarojs/taro'
import './index.scss'

export default function Index() {
  return (
    <View className='home'>
      <Text className='home-title'>火柴棍数学</Text>
      <Text className='home-sub'>移一根火柴，让假等式成立</Text>
      <View className='home-btn' onClick={() => Taro.navigateTo({ url: '/pages/game/index' })}>
        开始游戏
      </View>
    </View>
  )
}
