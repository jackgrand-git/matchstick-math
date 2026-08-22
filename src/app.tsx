import { PropsWithChildren } from 'react'
import { useLaunch } from '@tarojs/taro'

function App({ children }: PropsWithChildren<any>) {
  useLaunch(() => {
    console.log('matchstick-math launched')
  })
  return children
}

export default App
