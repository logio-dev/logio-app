import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// ★ 版の目印（ビルドのたびに作る）。ビルドした日本時間から作り、
//   ① アプリの中に __APP_VERSION__ として埋め込む ② 同じ値を dist/version.json に書き出す。
//   開いたままの古い画面は /version.json を読み、自分の版と違えば「アップデートがあります」の帯を出す（src/App.jsx の useAppUpdate）
function appVersion() {
  const jst = new Date(Date.now() + 9 * 60 * 60 * 1000); // 日本時間（getUTC〜で読む）
  const p = (n) => String(n).padStart(2, '0');
  const y = jst.getUTCFullYear(), m = jst.getUTCMonth() + 1, d = jst.getUTCDate();
  const info = {
    version: `${y}${p(m)}${p(d)}-${p(jst.getUTCHours())}${p(jst.getUTCMinutes())}${p(jst.getUTCSeconds())}`, // 例 20261207-093015
    date: `${y}.${m}.${d}`, // 帯に出す日付。例 2026.12.7
  }
  const json = JSON.stringify(info) + '\n'
  return {
    name: 'app-version',
    config: () => ({ define: { __APP_VERSION__: JSON.stringify(info.version) } }),
    // npm run dev のときも /version.json を返す（同じ版なので帯は出ない）
    configureServer(server) {
      server.middlewares.use('/version.json', (req, res) => {
        res.setHeader('Content-Type', 'application/json')
        res.setHeader('Cache-Control', 'no-store')
        res.end(json)
      })
    },
    generateBundle() {
      this.emitFile({ type: 'asset', fileName: 'version.json', source: json })
    },
  }
}

// https://vitejs.dev/config/
export default defineConfig({
  plugins: [react(), appVersion()],
})
