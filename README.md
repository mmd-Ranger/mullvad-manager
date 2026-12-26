# Mullvad Manager

بهترین سرور WireGuard مولواد (Mullvad) را از روی سرور خودتان پیدا کنید و اوتباند آماده پنل PasarGuard (Xray) بگیرید.

> این پروژه غیررسمی است و ارتباطی با Mullvad یا PasarGuard ندارد.

## امکانات

- دریافت لیست سرورهای فعال از API مولواد
- پینگ موازی همه سرورهای کشور انتخابی
- مرتب‌سازی بر اساس packet loss و پینگ
- تست کیفیت اختیاری (گزینه `t`): دانلود، آپلود، تأخیر، jitter و پایداری
- ساخت اوتباند JSON آماده کپی
- بدون تغییر route سرور (تست سرعت در namespace موقت اجرا می‌شود)

## نصب و اجرا

با کاربر root:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmd-Ranger/Mullvad-Manager/main/install.sh)
```

با همین دستور برنامه نصب و بلافاصله اجرا می‌شود. هر بار دوباره بزنید، آخرین نسخه را می‌گیرد و اجرا می‌کند.

## اجرای دوباره

```bash
mullvad-manager
```

Secret Key و Address را از فایل `.conf` وایرگارد مولواد بردارید. خروجی را در بخش `outbounds` پنل paste کنید.

## حذف

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmd-Ranger/Mullvad-Manager/main/uninstall.sh)
```

## امنیت

- Secret Key و Address در `~/.mullvad-manager.cred` با دسترسی 600 ذخیره می‌شوند.
- خروجی اوتباند شامل Secret Key است. آن را منتشر نکنید.

## نکته

پینگ کمتر همیشه به معنی سرعت بیشتر نیست.
