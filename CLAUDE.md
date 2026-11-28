# CLAUDE.md

Instruções permanentes para assistentes de IA neste repositório.

## Projeto
- `fabric_dart`: port em Dart puro (web) do Fabric.js (`referencies/fabric.js/packages/core/src`).
- Única dependência de runtime: `web: ^1.1.1` (`package:web` + `dart:js_interop`). Nada de `dart:html`.
- Convenções de port OBRIGATÓRIAS: ver `doc/PORTING_GUIDE.md`.

## Autoria de commits — REGRA PERMANENTE
- **NUNCA** adicione trailers de coautoria de IA (`Co-Authored-By: Claude ...`,
  `🤖 Generated with ...`) em commits ou descrições de PR.
