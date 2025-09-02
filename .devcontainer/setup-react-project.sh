#!/bin/bash
# React + Vite + TailwindCSS プロジェクトセットアップスクリプト

set -e

PROJECT_NAME=${1:-"my-react-app"}

echo "🚀 React + Vite + TailwindCSS プロジェクトを作成中: $PROJECT_NAME"

# Viteでプロジェクト作成
npm create vite@latest $PROJECT_NAME -- --template react-ts

cd $PROJECT_NAME

echo "📦 依存関係をインストール中..."
npm install

echo "🎨 TailwindCSSをインストール中..."
npm install -D tailwindcss postcss autoprefixer
npx tailwindcss init -p

echo "⚙️  TailwindCSSを設定中..."

# tailwind.config.jsを更新
cat > tailwind.config.js << 'EOF'
/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {},
  },
  plugins: [],
}
EOF

# src/index.cssを更新
cat > src/index.css << 'EOF'
@tailwind base;
@tailwind components;
@tailwind utilities;

:root {
  font-family: Inter, system-ui, Avenir, Helvetica, Arial, sans-serif;
  line-height: 1.5;
  font-weight: 400;

  color-scheme: light dark;
  color: rgba(255, 255, 255, 0.87);
  background-color: #242424;

  font-synthesis: none;
  text-rendering: optimizeLegibility;
  -webkit-font-smoothing: antialiased;
  -moz-osx-font-smoothing: grayscale;
  -webkit-text-size-adjust: 100%;
}

body {
  margin: 0;
  display: flex;
  place-items: center;
  min-width: 320px;
  min-height: 100vh;
}

#root {
  max-width: 1280px;
  margin: 0 auto;
  padding: 2rem;
  text-align: center;
}
EOF

# package.jsonのスクリプトを更新（ホスト設定）
cat > package.json << EOF
{
  "name": "$PROJECT_NAME",
  "private": true,
  "version": "0.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite --host 0.0.0.0",
    "build": "tsc && vite build",
    "lint": "eslint . --ext ts,tsx --report-unused-disable-directives --max-warnings 0",
    "preview": "vite preview --host 0.0.0.0"
  },
  "dependencies": {
    "react": "^18.2.0",
    "react-dom": "^18.2.0"
  },
  "devDependencies": {
    "@types/react": "^18.2.66",
    "@types/react-dom": "^18.2.22",
    "@typescript-eslint/eslint-plugin": "^7.2.0",
    "@typescript-eslint/parser": "^7.2.0",
    "@vitejs/plugin-react": "^4.2.1",
    "autoprefixer": "^10.4.19",
    "eslint": "^8.57.0",
    "eslint-plugin-react-hooks": "^4.6.0",
    "eslint-plugin-react-refresh": "^0.4.6",
    "postcss": "^8.4.38",
    "tailwindcss": "^3.4.4",
    "typescript": "^5.2.2",
    "vite": "^5.2.0"
  }
}
EOF

# サンプルのApp.tsxを作成（TailwindCSS使用例）
cat > src/App.tsx << 'EOF'
import { useState } from 'react'
import './App.css'

function App() {
  const [count, setCount] = useState(0)

  return (
    <div className="min-h-screen bg-gradient-to-br from-blue-500 to-purple-600 flex items-center justify-center">
      <div className="bg-white rounded-lg shadow-xl p-8 max-w-md w-full mx-4">
        <h1 className="text-3xl font-bold text-gray-800 mb-6 text-center">
          React + Vite + TailwindCSS
        </h1>
        
        <div className="text-center mb-6">
          <button
            className="bg-blue-500 hover:bg-blue-600 text-white font-bold py-2 px-4 rounded-lg transition-colors duration-200 shadow-md"
            onClick={() => setCount((count) => count + 1)}
          >
            カウント: {count}
          </button>
        </div>
        
        <div className="text-gray-600 text-sm space-y-2">
          <p className="flex items-center">
            <span className="text-green-500 mr-2">✅</span>
            React 18 + TypeScript
          </p>
          <p className="flex items-center">
            <span className="text-green-500 mr-2">✅</span>
            Vite 高速ビルド
          </p>
          <p className="flex items-center">
            <span className="text-green-500 mr-2">✅</span>
            TailwindCSS スタイリング
          </p>
          <p className="flex items-center">
            <span className="text-green-500 mr-2">✅</span>
            Claude Code サポート
          </p>
        </div>
      </div>
    </div>
  )
}

export default App
EOF

echo ""
echo "✅ プロジェクト作成完了！"
echo ""
echo "🎯 次のステップ:"
echo "  cd $PROJECT_NAME"
echo "  npm run dev"
echo ""
echo "📡 開発サーバーは http://localhost:5173 で起動します"
echo "🚀 Happy coding with React + Vite + TailwindCSS! 🎉"