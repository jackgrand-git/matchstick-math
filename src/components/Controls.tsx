import { View } from '@tarojs/components'
import Taro from '@tarojs/taro'
import { useGameStore } from '../store/gameStore'
import './Controls.scss'

export default function Controls() {
  const levelIdx = useGameStore((s) => s.levelIdx)
  const loadLevel = useGameStore((s) => s.loadLevel)
  const undo = useGameStore((s) => s.undo)
  const redo = useGameStore((s) => s.redo)
  const redoStack = useGameStore((s) => s.redoStack)
  const resetLevel = useGameStore((s) => s.resetLevel)
  const showHint = useGameStore((s) => s.showHint)
  const check = useGameStore((s) => s.check)
  const settings = useGameStore((s) => s.settings)

  const onCheck = () => {
    const r = check()
    if (r === 'solved') Taro.showToast({ title: '答对啦！', icon: 'success' })
    else if (r === 'pool') Taro.showToast({ title: '火柴池里还有火柴', icon: 'none' })
    else if (r === 'invalid') Taro.showToast({ title: '有数字还没拼好', icon: 'none' })
    else Taro.showToast({ title: '还不对，再想想～', icon: 'none' })
  }

  const onHint = () => {
    const h = showHint()
    if (!h || (!h.removes.length && !h.adds.length)) {
      Taro.showToast({ title: '已经摆好啦,点「检查」吧', icon: 'none' })
      return
    }
    Taro.showToast({
      title: `提示:移走 ${h.removes.length} 根,放入 ${h.adds.length} 根${settings.mode === 'challenge' ? '「挑战模式提示会算时间哦」' : ''}`,
      icon: 'none',
      duration: 2500,
    })
  }

  const onReset = () => {
    resetLevel()
    Taro.showToast({ title: '已重置', icon: 'none' })
  }

  return (
    <View className='controls'>
      <View className='btn' onClick={() => levelIdx > 0 && loadLevel(levelIdx - 1)}>
        上一题
      </View>
      <View className='btn' onClick={undo}>
        撤销
      </View>
      <View
        className={redoStack.length === 0 ? 'btn btn--disabled' : 'btn'}
        onClick={redoStack.length === 0 ? undefined : redo}
      >
        重做
      </View>
      <View className='btn' onClick={onReset}>
        重置
      </View>
      <View className='btn btn--orange' onClick={onHint}>
        提示
      </View>
      <View className='btn btn--green' onClick={onCheck}>
        检查
      </View>
      <View className='btn btn--blue' onClick={() => loadLevel(levelIdx + 1)}>
        下一题
      </View>
    </View>
  )
}
