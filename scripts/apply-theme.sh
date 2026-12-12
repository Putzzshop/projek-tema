#!/usr/bin/env bash
set -euo pipefail

THEME_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PANEL_DIR="${1:-panel}"

if [ ! -d "$PANEL_DIR/resources/scripts" ]; then
    echo "Error: Direktori panel tidak valid di '$PANEL_DIR'"
    exit 1
fi

echo "==> Menyalin file tema dan aset ke $PANEL_DIR..."
mkdir -p "$PANEL_DIR/public/assets/custom-theme"
cp "$THEME_DIR/src/custom-theme.ts" "$PANEL_DIR/resources/scripts/custom-theme.ts"
cp "$THEME_DIR/src/custom.css" "$PANEL_DIR/resources/scripts/custom.css"

if [ -d "$THEME_DIR/assets" ]; then
    find "$THEME_DIR/assets" -maxdepth 1 -type f -exec cp {} "$PANEL_DIR/public/assets/custom-theme/" \;
fi

if [ -d "$THEME_DIR/assets/favicons" ] && [ "$(ls -A "$THEME_DIR/assets/favicons")" ]; then
    mkdir -p "$PANEL_DIR/public/favicons"
    cp -r "$THEME_DIR/assets/favicons/"* "$PANEL_DIR/public/favicons/"
fi

echo "==> Meng-inject import tema, font, dan warna Tailwind..."
PANEL_DIR="$PANEL_DIR" node << 'EOF'
const fs = require('fs');
const path = require('path');

const panelDir = process.env.PANEL_DIR;

// 1. Patch resources/scripts/index.tsx
const indexPath = path.join(panelDir, 'resources/scripts/index.tsx');
let indexContent = fs.readFileSync(indexPath, 'utf8');

if (!indexContent.includes("custom-theme")) {
    const lines = indexContent.split('\n');
    let lastImportIdx = -1;
    for (let i = 0; i < lines.length; i++) {
        if (/^\s*import\s/.test(lines[i])) {
            lastImportIdx = i;
        }
    }

    const injectImports = [
        "import './custom.css';",
        "import { initCustomTheme } from './custom-theme';",
    ];

    if (lastImportIdx >= 0) {
        lines.splice(lastImportIdx + 1, 0, ...injectImports);
    } else {
        lines.unshift(...injectImports);
    }

    lines.push('', 'initCustomTheme();');
    fs.writeFileSync(indexPath, lines.join('\n'), 'utf8');
    console.log('Patched index.tsx');
}

// 2. Patch resources/views/templates/wrapper.blade.php
const wrapperPath = path.join(panelDir, 'resources/views/templates/wrapper.blade.php');
let wrapperContent = fs.readFileSync(wrapperPath, 'utf8');

if (!wrapperContent.includes('Plus+Jakarta+Sans')) {
    const fontTags = [
        '        <link rel="preconnect" href="https://fonts.googleapis.com">',
        '        <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>',
        '        <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700&display=swap" rel="stylesheet">',
    ].join('\n');

    wrapperContent = wrapperContent.replace('</head>', `${fontTags}\n    </head>`);
    fs.writeFileSync(wrapperPath, wrapperContent, 'utf8');
    console.log('Patched wrapper.blade.php');
}

// 3. Patch tailwind.config.js (palet warna dark slate + violet)
const twPath = path.join(panelDir, 'tailwind.config.js');
if (fs.existsSync(twPath)) {
    let twContent = fs.readFileSync(twPath, 'utf8');

    const newGray = `const gray = {
    50: '#f8fafc',
    100: '#f1f5f9',
    200: '#e2e8f0',
    300: '#cbd5e1',
    400: '#94a3b8',
    500: '#64748b',
    600: '#334155',
    700: '#1e293b',
    800: '#0f172a',
    900: '#090d16',
};`;

    if (/const gray\s*=\s*\{[\s\S]*?\};/.test(twContent)) {
        twContent = twContent.replace(/const gray\s*=\s*\{[\s\S]*?\};/, newGray);
        twContent = twContent.replace(/primary:\s*colors\.[a-zA-Z]+/g, 'primary: colors.violet');
        twContent = twContent.replace(/blue:\s*colors\.[a-zA-Z]+/g, 'blue: colors.violet');
        twContent = twContent.replace(/cyan:\s*colors\.[a-zA-Z]+/g, 'cyan: colors.violet');
        fs.writeFileSync(twPath, twContent, 'utf8');
        console.log('Patched tailwind.config.js');
    } else {
        console.log('Skip tailwind.config.js color replacement (custom CSS tetap aktif).');
    }
}
EOF

echo "==> Selesai menyuntikkan tema!"
