# jareeda operations (h6)

Everything runs on the h6 server. Nothing depends on a laptop.

| Job | Where | Schedule |
|---|---|---|
| Deploy (`./deploy.sh`) | cron on h6, as the site user | every 5 min, deploys only when `chore/laravel-13.48` has new commits |
| BNA news sync (`scripts/bna-sync.sh`) | cron on h6, as the site user | every 30 min |

Manual deploy: `sudo -u <site user> /home/jareeda.doy.tech/app/deploy.sh --force`

Logs: `/home/jareeda.doy.tech/logs/deploy.log`, `/home/jareeda.doy.tech/logs/bna-sync.log`.

# تشغيل جريدة على خادم h6

كل شيء يعمل على خادم h6، ولا شيء يعتمد على جهاز شخصي.

| المهمة | المكان | التوقيت |
|---|---|---|
| النشر (`./deploy.sh`) | cron على h6 بمستخدم الموقع | كل 5 دقائق، ينشر فقط عند وجود تحديثات جديدة في الفرع `chore/laravel-13.48` |
| مزامنة أخبار بنا (`scripts/bna-sync.sh`) | cron على h6 بمستخدم الموقع | كل 30 دقيقة |

النشر اليدوي: `sudo -u <مستخدم الموقع> /home/jareeda.doy.tech/app/deploy.sh --force`

---
Made with Love ❤️ in Bahrain 🇧🇭 · Architect By Doy
