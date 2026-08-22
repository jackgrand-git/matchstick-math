import { useEffect, useState } from 'react'
import { View, Text } from '@tarojs/components'
import { useGameStore } from '../../store/gameStore'
import Equation from '../../components/Equation'
import Pool from '../../components/Pool'
import Controls from '../../components/Controls'
import './index.scss'

export default function Game() {
  const levelIdx = useGameStore((s) => s.levelIdx)
  const board = useGameStore((s) => s.board)
  const moves = useGameStore((s) => s.moves)
  const pool = useGameStore((s) => s.pool)
  const settings = useGameStore((s) => s.settings)
  const solved = useGameStore((s) => s.solved)
  const hint = useGameStore((s) => s.hint)
  const timer = useGameStore((s) => s.timer)
  const toggleSound = useGameStore((s) => s.toggleSound)
  const setDigits = useGameStore((s) => s.setDigits)
  const setMode = useGameStore((s) => s.setMode)

  // challenge 计时中每 0.5s 刷新一次当前时间,显示实时 elapsed
  const [now, setNow] = useState(0)
  useEffect(() => {
    if (!timer || timer.elapsed > 0) return
    const id = setInterval(() => setNow(Date.now()), 500)
    return () => clearInterval(id)
  }, [timer])

  let helpText = '移一根火柴，让等式成立'
  if (solved) helpText = '答对啦！点「下一题」继续挑战 🎉'
  else if (hint) {
    if (hint.removes.length) helpText = '先把这根火柴移入火柴池'
    else if (hint.adds.length) helpText = pool === 0 ? '先从算式里取一根火柴放进火柴池' : '把火柴放到虚线位置'
    else helpText = '已经摆好啦，点「检查」吧！'
  }

  return (
    <View className='game'>
      <View className='topbar'>
        <Text className='title'>火柴棍数学</Text>
        <View
          className={`pill pill--mode ${settings.mode === 'challenge' ? 'pill--challenge' : ''}`}
          onClick={() => setMode(settings.mode === 'easy' ? 'challenge' : 'easy')}
        >
          {settings.mode === 'easy' ? '😊 启蒙模式' : '🔥 挑战模式'}
        </View>
        <View className='seg-select'>
          <Text className='seg-label'>位数</Text>
          {([1, 2, 3] as const).map((d) => (
            <View
              key={d}
              className={`seg-btn ${settings.digits === d ? 'on' : ''}`}
              onClick={() => setDigits(d)}
            >
              {d}
            </View>
          ))}
        </View>
        <View className='pill' onClick={toggleSound}>
          {settings.sound ? '🔊 音效' : '🔇 静音'}
        </View>
        <View className='level-badge'>
          第 <Text className='n'>{levelIdx + 1}</Text> 关
        </View>
      </View>

      <View className='chips'>
        <View className='chip'>
          得分 <Text className='v'>0</Text>
        </View>
        <View className='chip'>
          累计 <Text className='v'>0</Text>
        </View>
        <View className='chip'>
          移动 <Text className='v'>{moves}</Text>
        </View>
        {settings.mode === 'challenge' && timer && (
          <View className='chip'>
            ⏱️ <Text className='v'>{((timer.elapsed > 0 ? timer.elapsed : Math.max(0, now - timer.startAt)) / 1000).toFixed(1)}s</Text>
          </View>
        )}
      </View>

      <View className='board-wrap'>
        <Equation board={board} />
        <Pool />
      </View>

      <Controls />

      <View className='help'>
        <Text>{helpText}</Text>
      </View>
    </View>
  )
}
