# Mimir

macOS menu bar app — Claude Code, Codex ve Antigravity için quota takibi.

## Geliştirme

```bash
./script/build_and_run.sh        # build + Developer ID imza + /Applications'a kur + çalıştır
./script/build_and_run.sh logs   # log stream ile çalıştır
```

Ayrı bir dev uygulaması yok: yerel build makinedeki Mimir'in yerine kurulur (aynı bundle id,
widget dahil). Sürümü release dalınınkidir (`uat/*` dahil öbür dallarda son tag); Info.plist'teki `MimirLocalBuild`
Google Analytics for Firebase ve Crashlytics’i susturur. Build numarası son yayınlanan tag'inkidir (+ zaman damgası), yani
sıradaki beta/stable çıkınca Sparkle yerel build'i o notarize sürümle değiştirir.

## Release (CI üzerinden)

Releaseler tamamen GitHub Actions'ta yapılır (`.github/workflows/release.yml`).
Geliştiricinin yaptığı:

1. `docs/CHANGELOG.md`'ye yeni sürüm bölümünü ekle — **hem `## English` hem `## Türkçe`
   altında** `### [X.Y]` başlığıyla (release notları buradan çekilir, EN sonra TR).
2. Eray yayını onaylayınca sürüm dalının ucuna tag at ve yalnızca tag'i push'la. Tag yayını
   başlatır ve sonradan silinemez, değiştirilemez:

```bash
git switch release/X.Y && git pull --ff-only && git tag vX.Y && git push origin vX.Y
```

3. Yayının çıktığını doğrula (GitHub release + `appcast.xml`), sonra sürüm dalını sormadan PR ile
   `main`'e al. **Merge commit** kullan, squash değil: tag'li commit `main`'in geçmişinde kalmalı.
4. Sürümün milestone'unu kapat, `release/X.Y` ve `uat/X.Y` dallarını sil.

Beta: aynı dalda `vX.Y-beta.N` tag'i (CHANGELOG başlığı `### [X.Y-beta.N]`), beta kanalına gider.
Her beta Eray'ın ayrı onayını ister. Beta'dan sonra `main`'e merge edilmez, dal sürer; 3. ve 4.
adımlar yalnızca final içindir.

### Dallar

- **`main`:** yalnızca yayınlanan kod. Elle doğrudan commit atılmaz; her değişiklik PR ile girer.
  Tek istisna, CI'ın yayında kendi attığı `appcast.xml` ve `CITATION.cff` commit'idir.
- **`release/X.Y`:** sıradaki sürüm; bütün betaları ve finali buradan çıkar. Yalnızca In review'dan
  geçen işler girer.
- **`feature/<ad>`:** geliştirme burada yapılır. Sürüm dalından açılır, PR ile oraya girer, merge
  edilince silinir.
- **`uat/X.Y`:** Eray'ın test edeceği işler burada toplanır, Mac'e `./script/build_and_run.sh` ile
  kurulur. Her test turunda sürüm dalından yeniden kurulur, hiçbir zaman merge edilmez.
- Hepsi GitHub'a push'lanır; hiçbir dal yalnızca yerelde kalmaz.
- Acil düzeltme: `main`'den `release/X.Y.Z` açılır, `vX.Y.Z` tag'i orada atılır, yayın doğrulanınca
  PR ile `main`'e girer; sonra `main` açık sürüm dalına merge edilir.
- README/docs değişikliği hemen görünsün diye main'e ayrı bir PR ile de alınır (cherry-pick).

### Review ve merge

- Issue'nun `Need UAT?` alanı en geç In review'dan önce `Yes` ya da `No` yapılır; boş alan izin
  sayılmaz. `Yes` yalnızca giriş/yetki, kullanıcı verisi ve büyük tasarım değişikliği (yeni ekran ya da
  düzeni baştan değişen ekran) içindir; işin bunlara dokunup dokunmadığı belli değilse de `Yes`.
  Kalan her iş `No`'dur, küçük ekran ve metin değişiklikleri dahil; ajan ekranı açıp dener.
- **`No`:** testler temizse ve ajan değişikliğini baştan okuyup sorun bulmadıysa feature dalını
  sormadan sürüm dalına merge eder.
- **`Yes`:** ajan neyin test edileceğini adım adım yazar, işi `erayendes`'e atar. Eray isteyince
  bekleyen işler `uat/X.Y`'de toplanır; onayladığı işin feature dalı sürüm dalına merge edilir.
- Giriş/yetki, kullanıcı verisi ya da veri taşıma koduna dokunan işi, Eray'a gitmeden önce başka
  bir ajan da inceler.

### CI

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
