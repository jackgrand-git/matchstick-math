import { defineConfig } from '@tarojs/cli'

export default defineConfig(async (merge, { command, mode }) => {
  const baseConfig = {
    projectName: 'matchstick-math',
    date: '2026-7-19',
    designWidth: 750,
    deviceRatio: { 640: 2.34 / 2, 750: 1, 828: 1.81 / 2, 375: 2 / 1 },
    sourceRoot: 'src',
    outputRoot: 'dist',
    plugins: [],
    defineConstants: {},
    copy: { patterns: [], options: {} },
    framework: 'react',
    compiler: 'webpack5',
    cache: { enable: false },
    sass: { resource: [] },
    mini: {
      webpackChain(chain: any) {
        chain.plugin('definePlugin').tap((args: any[]) => {
          args[0]['process.env.NODE_ENV'] = JSON.stringify(
            process.env.NODE_ENV || 'production'
          )
          return args
        })
      },
      postcss: {
        autoprefixer: { enable: true }
      }
    },
    h5: {
      publicPath: '/',
      staticDirectory: 'static',
      output: {
        filename: 'js/[name].[hash:8].js',
        chunkFilename: 'js/[name].[chunkhash:8].js'
      },
      miniCssExtractPluginOption: {
        ignoreOrder: true,
        filename: 'css/[name].[hash].css'
      },
      postcss: {
        autoprefixer: { enable: true }
      },
      chainWebpack(chain: any) {
        chain.plugin('definePlugin').tap((args: any[]) => {
          args[0]['process.env.NODE_ENV'] = JSON.stringify(
            process.env.NODE_ENV || 'production'
          )
          return args
        })
      }
    }
  }

  if (process.env.NODE_ENV === 'development') {
    return merge({}, baseConfig, {
      h5: {
        devServer: {
          port: 10086,
          host: '0.0.0.0',
          https: false,
          open: false
        }
      },
      defineConstants: { 'process.env.NODE_ENV': '"development"' }
    })
  }

  return merge({}, baseConfig, {
    defineConstants: { 'process.env.NODE_ENV': '"production"' }
  })
})