# GPG鍵管理

GPG鍵はYubiKey 5 NFCで管理している。

| Use case                  | Key capability          | Key location        |
| ------------------------- | ----------------------- | --------------------|
| GitHub commit/tag signing | `[S]` signing           | per-device sub-keys |
| その他の GPG 暗号         | `[E]` encryption        | YubiKey 5 NFC       |
| OpenPGP key management    | `[C]` certification     | YubiKey 5 NFC       |

## WSL

- WSL の Git 署名は Windows 側のGnuPGを使用する
- PIN は Windows gpg-agent でキャッシュしているはず（`default-cache-ttl 34560000`）。
