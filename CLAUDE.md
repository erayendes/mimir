# Mimir

macOS menu bar app — Claude Code, Codex ve Antigravity için quota takibi.

## Geliştirme

```bash
./script/build_and_run.sh        # build + Developer ID imza + /Applications'a kur + çalıştır
./script/build_and_run.sh logs   # log stream ile çalıştır
```

Ayrı bir dev uygulaması yok: yerel build makinedeki Mimir'in yerine kurulur (aynı bundle id,
widget dahil). Sürümü release dalınınkidir (yoksa son tag); Info.plist'teki `MimirLocalBuild`
Google Analytics for Firebase ve Crashlytics’i susturur. Build numarası son yayınlanan tag'inkidir (+ zaman damgası), yani
sıradaki beta/stable çıkınca Sparkle yerel build'i o notarize sürümle değiştirir.

## Release (CI üzerinden)

Releaseler tamamen GitHub Actions'ta yapılır (`.github/workflows/release.yml`).
Geliştiricinin yaptığı:

1. `docs/CHANGELOG.md`'ye yeni sürüm bölümünü ekle — **hem `## English` hem `## Türkçe`
   altında** `### [X.Y]` başlığıyla (release notları buradan çekilir, EN sonra TR).
2. Tag at ve push'la:

```bash
git tag vX.Y && git push && git push origin vX.Y
```

Beta: sürüm `X.Y-beta.N` (tag `vX.Y-beta.N`, dal `release/X.Y-beta.N`) — beta kanalına gider.

### Dallar

- **Uzak:** `main` + yayınlanmış son beta dalı (test edilen).
- **Yerel:** `main` + üzerinde çalışılan sıradaki beta dalı (henüz push edilmez).
- Beta tag'i atılınca: yerel dal push'lanır, uzaktaki bir önceki beta dalı silinir, yerelde
  sıradakinin dalı (`release/X.Y-beta.N+1`) açılır.
- Final (`vX.Y`): beta dalı main'e merge edilir, beta dalları silinir.
- README/docs değişikliği hemen görünsün diye main'e de cherry-pick edilir.

CI şunları yapar: build → Developer ID imzala → **notarize + staple** → dSYM'i
Crashlytics’e yükle → `Mimir.zip` paketle → Sparkle `edSignature` üret → `appcast.xml`'i
main'e commit'le → GitHub release oluştur. Artifact notarized'dır (Gatekeeper geçer).

Gerekli secret'lar: `DEVELOPER_ID_CERT(_PASSWORD)`, `NOTARIZATION_API_*`,
`SPARKLE_PRIVATE_KEY` (base64 ed25519), `GOOGLE_SERVICE_INFO_PLIST_BASE64` (Mimir için Firebase plist dosyasının base64 içeriği).
CI bu dosyayı `signing/GoogleService-Info.plist` yoluna yazar. Yerel paketleyici dosya varsa
uygulamanın kaynaklarına ekler. Olay sözlüğü [dev/ANALYTICS.md](dev/ANALYTICS.md) dosyasındadır.

### Yerel build

`./script/release.sh <version>` `BUILD_ONLY=1` ile çağrılınca sadece imzasız bundle
+ dSYM üretir (CI'ın kullandığı mod). `BUILD_ONLY` olmadan tam yerel yayın yapar ama
artifact yalnızca ad-hoc imzalı olur (notarize edilmez) — kullanıcıya dağıtım için
CI yolunu kullan. Hızlı deneme için `./script/build_and_run.sh`.
