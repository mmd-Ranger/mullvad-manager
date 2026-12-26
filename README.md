# Mullvad Manager

بهترین سرور WireGuard مولواد (Mullvad) را از روی سرور خودتان پیدا کنید و اوتباند آماده پنل PasarGuard (Xray) بگیرید.

> این پروژه غیررسمی است و ارتباطی با Mullvad یا PasarGuard ندارد.

## امکانات

- دریافت لیست سرورهای فعال از API مولواد
- پینگ موازی همه سرورهای کشور انتخابی
- مرتب‌سازی بر اساس packet loss و پینگ
- ساخت اوتباند JSON آماده کپی
- بدون ساخت اینترفیس یا تغییر route سرور

## نصب

با کاربر root:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmd-Ranger/Mullvad-Manager/main/install.sh)
```

## اجرا

```bash
mullvad-manager
```

Secret Key و Address را از فایل `.conf` وایرگارد مولواد بردارید. خروجی را در بخش `outbounds` پنل paste کنید.

## آپدیت

همان دستور نصب را دوباره اجرا کنید.

## حذف

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmd-Ranger/Mullvad-Manager/main/uninstall.sh)
```

## امنیت

- Secret Key و Address در `~/.mullvad-manager.cred` با دسترسی 600 ذخیره می‌شوند.
- خروجی اوتباند شامل Secret Key است. آن را منتشر نکنید.

## نکته

پینگ کمتر همیشه به معنی سرعت بیشتر نیست.
