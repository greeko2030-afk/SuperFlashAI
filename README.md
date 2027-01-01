# Superflash (ধাপ ১)

## ফোল্ডার
- `lib/screens`  UI
- `lib/pipeline` Plan -> Code -> Review (Gemini)
- `lib/memory`   Error & Solution Memory
- `lib/github`   GitHub push ও build result
- `kernel/`      C/Assembly kernel
- `.github/workflows/build.yml` APK ও kernel build

## চালানো
1. ফাইলগুলো GitHub repo-র root এ push করুন (`.github` ফোল্ডারসহ)।
2. Actions ট্যাবে "Superflash Build" দেখুন।
3. শেষ হলে Artifacts থেকে `superflash-apk` নামান।

API key বা GitHub token কখনো কোডে বা APK-র ভেতরে রাখবেন না।
