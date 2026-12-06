# WANDA | وندا
پیام‌رسان فارسی

## وضعیت فعلی
نسخه آغازین اندرویدی با React و Capacitor. سرویس حساب کاربری، پروفایل، چت خصوصی و پیام‌های زنده بر پایه Supabase پیاده‌سازی شده است.

## راه‌اندازی سرویس
1. در https://supabase.com/dashboard یک پروژه بسازید.
2. از Project Settings → API، مقدار Project URL و کلید publishable (یا anon قدیمی) را بردارید.
3. در GitHub مخزن → Settings → Secrets and variables → Actions این دو Secret را ثبت کنید:
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_ANON_KEY`
4. در Supabase → SQL Editor، کل محتوای `supabase/schema.sql` را اجرا کنید.
5. در Authentication → URL Configuration، آدرس‌های مجاز برنامه را تنظیم کنید. برای آزمایش ایمیل می‌توانید تأیید ایمیل را فعال نگه دارید.

کلید publishable/anon برای کلاینت طراحی شده و با RLS محافظت می‌شود. هرگز کلید `service_role` یا رمز عبور را در برنامه، مخزن یا چت قرار ندهید.

## ساخت APK
در GitHub → Actions، گردش‌کار **Build Android APK** را اجرا کنید. پس از موفقیت، artifact با نام `wanda-debug-apk` در همان اجرا قرار می‌گیرد.

## امکانات فعلی
- ثبت‌نام و ورود ایمیلی
- پروفایل و جست‌وجوی کاربران ثبت‌نام‌شده
- گفتگوی خصوصی یک‌به‌یک
- ارسال و دریافت زنده پیام متنی

گروه‌ها، کانال‌ها، ارسال فایل، اعلان‌های push، مسدودسازی و گزارش کاربر هنوز تکمیل نشده‌اند. پیش از انتشار عمومی، تست امنیتی و حریم خصوصی لازم است.
