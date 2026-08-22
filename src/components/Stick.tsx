import { View } from '@tarojs/components'
import './Stick.scss'

interface StickProps {
  size?: 'sm' | 'md' | 'lg'
}

export default function Stick({ size = 'md' }: StickProps) {
  return <View className={`stick stick--${size}`} />
}
