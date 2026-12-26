# Mullvad Manager

مدیریت اتصال‌های WireGuard مولواد (Mullvad) برای استفاده به عنوان اوتباند در پنل PasarGuard (Xray).

> این پروژه غیررسمی است و ارتباطی با Mullvad یا PasarGuard ندارد.

## امکانات

- پینگ سرورهای کشور انتخابی و تست کیفیت اختیاری (گزینه `t`)
- ساخت وایرگارد روی خود سرور، با اجرای خودکار بعد از ریبوت
- تغییر لوکیشن، قطع، وصل و حذف از منو
- ساخت JSON اوتباند `freedom` متصل به اینترفیس
- بدون تغییر route پیش‌فرض سرور

## نصب و اجرا

روی **سرور نود** و با کاربر root:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmd-Ranger/Mullvad-Manager/main/install.sh)
```

اجرای دوباره: `mullvad-manager`

اگر نود داخل Docker است، باید `network_mode: host` باشد.

## حذف

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmd-Ranger/Mullvad-Manager/main/uninstall.sh)
```

## نکته‌ها

- قبل از حذف یک اتصال، اوتباند آن را از پنل پاک کنید.
- برای هر اتصال بهتر است کلید جدا بسازید.
- کلیدها در `/etc/wireguard` و `~/.mullvad-manager.cred` ذخیره می‌شوند.
