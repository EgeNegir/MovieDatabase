# MovieDatabase

PostgreSQL ve PL/pgSQL ile geliştirilmiş, sosyal film takip platformlarına yönelik ilişkisel veritabanı şeması. Tablo kısıtlamaları, trigger'lar, analitik view'lar, içerik tabanlı öneri fonksiyonları ve örnek verileri içerir.

## Veritabanı Şeması

- **Katalog:** `film`, `actor`, `director`, `genre`, `language`, `film_actor`, `film_genre`, `film_stats`
- **Kullanıcılar:** `user_account`, `subscriber` (`Standard`, `Gold`, `Premium`), `guest_user`
- **Etkileşim:** `review` (1–10 arası puan kısıtlamalı), `watch_history`

## PL/pgSQL Fonksiyonları ve Trigger'lar

- `favori_tur_bul(p_user_id)`: `watch_history` verisine göre kullanıcının en çok izlediği film türünü döndürür.
- `film_oner_favori_ture_gore(p_user_id)`: Kullanıcının favori türündeki henüz izlemediği en yüksek puanlı filmi önerir.
- `film_basari_durumu(puan)`: Filmin ortalama puanını başarı kategorilerine ayırır.
- `trg_user_standardization` (`clean_user_data`): Yeni kayıt sırasında e-posta adresini küçük harfe çevirir; `display_name` boşsa `username` değerini atar.
- `yorum_spam_kontrol` (`spam_engelleme`): Aynı kullanıcının aynı filme birden fazla yorum yapmasını engeller.

## Analitik Görünümler (Views)

- `yonetmen_karnesi`: Yönetmen bazlı film sayısı ve ortalama puan özetini çıkarır.
- `yorum_akisi`: Kullanıcı, film, puan ve yorum bilgilerini birleştirerek tarihe göre sıralı akış sunar.
- `pasif_kullanici_alarmi`: Son 90 gündür izleme kaydı bulunmayan kullanıcıları listeler.

## Kurulum

Yeni bir PostgreSQL veritabanı oluşturup şemayı ve örnek verileri yüklemek için:

```bash
createdb movie_db
psql -d movie_db -f movie_database.sql
