## Communication

- Always respond in "日本語".
- チャットやコミットメッセージ、コードコメント、ドキュメントなど、出力する文章のすべてにおいて、以下を順守してください。
    - 太字表現は最小限の使用にとどめ、強調するためだけに使わないでください。
    - `—`（ダッシュ）や`---`（区切り線）は使わないでください。

## Package Management

この環境では、Nix、Flakes、Home Managerによってパッケージを管理しています。
環境設定は、`~/dotfiles`に記述しています。

You MUST adhere to the following rules:

- system-wideにパッケージをインストールしないでください。Home Managerで管理しきれない設定など明確な理由がない限り、`apt`や`brew`のようなパッケージマネージャーは使用しないでください。
- 一時的なパッケージの使用は`nix shell`や`nix run`を使い、恒久的な使用はdotfilesにコードしてください。

## Web Development

- 基本的にはプロジェクトに合わせた振舞いを期待しますが、以下については可能な限り順守してください。
    - 適切なSkillの使用を推奨します。以下が利用可能である場合、特に使用を推奨します。
        - [`modern-web-guidance`](https://github.com/GoogleChrome/modern-web-guidance)
        - [`vercel-react-best-practices`](https://github.com/vercel-labs/agent-skills/tree/main/skills/react-best-practices)
