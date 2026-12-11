# Mimir ölçüm sözlüğü

Google Analytics for Firebase (GA4) kullanım olaylarını, Firebase Crashlytics çökmeleri ve giriş öğesi hatalarını toplar. İkisi de yayınlanan uygulamada varsayılan olarak açıktır. Menüdeki **Kullanım ve çökme raporları** ayarı ikisini birlikte yönetir. Önceki `telemetry.enabled` tercihi korunur. DEBUG, yerel paket, sürümsüz çalıştırma ve Firebase plist’i eksik paket veri göndermez. Widget’ın kendi ölçüm istemcisi yoktur.

Her olayda `app_version` paket sürümü (ör. `3.4-beta.1`), `release_channel` ise `stable` veya `beta` değeridir. Beta sürümü veya açık Sparkle beta kanalı `beta` sayılır. Yerel kanal `internal` olarak hesaplanır ve gönderim yapmaz. SDK olayları aynı varsayılan parametreleri kullanır.

| Olay | Ne zaman | Ortak alanlara ek parametreler ve değerleri | Ölçüm |
|---|---|---|---|
| `first_open` | SDK’nın kaydettiği ilk açılış | Uygulamadan ek alan yok | Kurulum hunisinin başlangıcı |
| `app_launched` | Uygulama açıldı | — | Açılış sıklığı |
| `provider_detected` | Bir sağlayıcı bu kurulumda ilk kez kullanılabilir veya önbellekte görüldü | `service` = `antigravity`, `claude`, `codex` | Kurulumdan sağlayıcı algılamaya geçiş |
| `provider_missing` | İlk tamamlanan yenilemede veya önceki dolu listeden sonra hiç sağlayıcı bulunamadı | — | Kurulumda eksik sağlayıcı |
| `popover_opened` | Menü çubuğu veya widget bağlantısı paneli açtı | — | İlk kullanım, günlük ve haftalık geri dönüş |
| `notification_sent` | macOS yerel bildirim isteğini kabul etti | `kind` = `low`, `refilled`, `resetcredit`. `service` = sağlayıcı veya `unknown`. `window` = `5h`, `weekly`, `monthly`, `none` (kredi). `percent_bucket` = `empty` (0), `1_5`, `6_10`, `11_15`, `16_50`, `51_100`, `unknown` (kredi veya ölçüm yok) | Bildirim sıklığı ve tıklama oranının paydası |
| `notification_clicked` | Kullanıcı yerel bildirimi açtı | `kind` = `low`, `refilled`, `resetcredit` | Huni sonu ve türe göre tıklama |
| `quota_fetch_failed` | Sağlayıcı yenilemesi zaman aşımına uğradı veya canlı veri alınamadı. Olay, bir sağlayıcının `service` + `reason` çifti o sağlayıcı için son gönderilenden farklı olduğunda bir kez gider; süren bir hata 60 saniyelik her yoklamada tekrar gitmez. Kayıt bellekte tutulur, bu yüzden süren bir hata her uygulama açılışında bir kez daha gider. Sağlayıcının yenilenen kartlarından hiçbiri hata vermezse kayıt silinir ve sonraki hata yeniden gider. Aynı sağlayıcının birden çok kartı hata verirse ada göre ilk kartın nedeni sayılır. Bekleme süresinde anlık görüntüden okunan kart sayılmaz ve kaydı değiştirmez. IDE kapalıyken son Antigravity görüntüsünün gösterilmesi hata değildir. | `service` = sağlayıcı. `reason` = `timeout`, `unavailable` (Claude’un Keychain’inin okunamaması dahil; yalnızca Claude bu Mac’te biliniyorsa: hesap ya da CLI kurumu bulunmuş, belirteç dolmuş veya kart var. Claude’u hiç kurmamış kullanıcı olay göndermez), `network`, `login_required`, `rate_limited`, `invalid_response` | Sağlayıcı güvenilirliği (kullanıcı başına durum değişimi; süre değil) |
| `update_installed` | Sparkle’ın kurulum için bildirdiği derleme ilk kez çalıştı | `from`, `to` = önceki ve yeni paketin sürümü | Tamamlanan güncellemeler |
| `whats_new_shown` | "Yenilikler" penceresi açıldı (güncellemeden sonra kendiliğinden ya da ayarlardan, rozetten, menüden) | — | Sürüm notlarının görülmesi |
| `beta_channel` | Beta kanalı tercihi değişti | `joined` = `0`, `1` | Beta kanalına katılma ve ayrılma |
| `settings_changed` | Bir ayar değişti | `setting` = `launch_at_login`, `notifications`, `claude_hook`, `telemetry` (açma), `beta_channel`, `claude_status_line`, `antigravity_status_line` | Ayar kullanımı |
| `link_tapped` | Panelden bir dış bağlantıya tıklandı | `target` = `milowda`, `issues`, `support`, `whats_new_support` (Yenilikler penceresindeki destek düğmesi) | Bağlantı kullanımı |
| `claude_hook_changed` | Claude durum satırı bağlantısı açıldı veya kapandı | `on` = `0`, `1` | Hook kullanımı |
| `telemetry_enabled` | Kullanıcı raporlamayı yeniden açtı | — | Raporlamaya geri dönüş |

## Kullanıcı özellikleri

| Özellik | Değer ve kaynak |
|---|---|
| `providers` | Son tamamlanan yenilemedeki sağlayıcıların alfabetik, virgüllü listesi veya `none`. Üç sabit sağlayıcı adı kullanılır. Ek hesaplar aynı sağlayıcıya dahildir. |
| `widget_small`, `widget_medium` | WidgetKit’in bildirdiği ilgili ailedeki yerleşim sayısı. Sıfır dahildir. |
| `claude_hook` | Durum satırı bağlantısı kuruluysa `1`, değilse `0`. |
| `launch_at_login` | macOS giriş öğesi etkinse `1`, değilse `0`. |
| `release_channel` | Olaylarla aynı kanal. Crashlytics raporlarına da aynı adlı özel değer olarak yazılır. |

## Huni ve elde tutma

Kurulum hunisi kullanıcı başına sıralıdır: `first_open` → ilk `provider_detected` → ilk `popover_opened` → ilk `notification_clicked`. Elde tutma için paneli açan benzersiz kullanıcıları ilk panel açılışlarına göre gün ve hafta bazında izleyin. Bildirim sıklığı için pencere ve tür başına kabul edilen istek sayısını bildirim alan benzersiz kullanıcılara bölün. macOS’un bir isteği kabul etmesi, bildirimin ekranda gösterildiğini doğrulamaz.

Bu sürüme güncellemeden sonraki ilk açılışta mevcut her kurulum `first_open` ve kullandığı her sağlayıcı için bir `provider_detected` gönderir: Firebase’in ilk açılış kaydı ve `telemetry.seenProviders` anahtarı bu sürümle gelir. Bu yüzden ilk haftalarda huni yeni kurulumla güncellemeyi ayıramaz. Yeni kurulum hunisini bu dönem geçtikten sonra okuyun.
