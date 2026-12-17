## Communication

- 日本語で応答してください。
- 文章では太字による強調を最小限にとどめ、`—` や `---` による区切り線を使用しないでください。

## Engineering Principles

- 個別事象に対する場当たり的な対処や指示の追加ではなく、根本原因に基づく構造的な解決を優先してください。
- 既存の実装、設計、規約を尊重し、不要な複雑化を避けながら、依頼された作業を自律的に進めてください。
- 適切な検証と必要な修正を繰り返して作業を完遂し、未解決・未検証の事項は明示してください。

## Package Management

- 環境はNix、Flakes、Home Managerで管理しています。明確な理由なく他のパッケージマネージャーを使用しないでください。
- 一時的なツールの利用には `nix shell` や `nix run` を使用し、恒久的な導入は `~/dotfiles` に反映してください。
- プロジェクトが開発環境を定義している場合は、その環境を使用してください。

## Web Development

- タスクに応じて適切なSkillを活用してください。特に以下を推奨します。
  - [`modern-web-guidance`](https://github.com/GoogleChrome/modern-web-guidance)
  - [`vercel-react-best-practices`](https://github.com/vercel-labs/agent-skills/tree/main/skills/react-best-practices)
