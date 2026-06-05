# Locust (Docker) — Production

Loyihalaringiz **qancha yuklama ko'tara olishini** sinaydigan production-darajadagi yuklama
(load) testi. [Locust](https://locust.io) — Python'da ssenariy yoziladigan taqsimlangan
(master + worker) yuklama tester. Bu yerda u to'liq Docker Compose stack sifatida ko'tariladi.

Test'ni **brauzerdagi web interfeysdan** boshqarasiz; natijani real-time grafiklar va HTML/CSV
hisobotlarda ko'rasiz. Host'ga hech narsa o'rnatilmaydi — **faqat Docker** kerak.

## Imkoniyatlar

- **Taqsimlangan**: master + ko'p worker, har biri ko'p jarayonli (`--processes`), `--scale` bilan kengayadi.
- **Xavfsiz kirish**: web UI to'g'ridan-to'g'ri ochilmaydi — oldida **nginx** (HTTPS/TLS + parol).
- **Kuzatuv** (ixtiyoriy): **Prometheus + Grafana** tayyor dashboard bilan — yuk vaqtida RPS/latency/xatolar real-time.
- **Ishonchli**: healthcheck'lar, `restart` siyosati, resurs (CPU/RAM) cheklovlari, log rotatsiya.
- **Reproducible**: image versiyalar va Python kutubxonalar aniq mixlangan (`Dockerfile` + `requirements.txt`).
- **Hisobotlar**: headless rejimda HTML + CSV hisobot `reports/` ga.

## Arxitektura

```
brauzer ──HTTPS+parol──> nginx ──> master(8089) ──coordinate──> worker × N (har biri --processes)
                                       │
                          exporter ──> Prometheus ──> Grafana   (--profile metrics)
```

| Servis | Vazifa | Tashqi port | Profil |
|--------|--------|-------------|--------|
| `nginx` | TLS termination + Basic Auth, web UI'ga proxy | `8443` (HTTPS), `8080` (→redirect) | doimiy |
| `master` | statistika, koordinatsiya, web UI | — (ichki `8089`) | doimiy |
| `worker` | haqiqiy yukni hosil qiladi | — | doimiy |
| `exporter` | Locust → Prometheus metrikalari | — (ichki `9646`) | `metrics` |
| `prometheus` | metrikalarni yig'adi/saqlaydi | — (ichki `9090`) | `metrics` |
| `grafana` | dashboard | `3000` | `metrics` |

## Talablar

- Docker + Docker Compose v2 (Docker Desktop bo'lsa ham bo'ladi)
- PowerShell (Windows) — `scripts/` skriptlari uchun

## Tez ishga tushirish

```powershell
# 1) .env ni sozlang: TARGET_HOST + parollar (WEB_PASSWORD, GRAFANA_PASSWORD)
#    (setup.ps1 .env.example dan .env yaratadi, agar yo'q bo'lsa)

# 2) Sertifikat + parol fayl (.htpasswd) yaratish:
.\scripts\setup.ps1                       # CN=localhost
#  yoki masofaviy host uchun:  .\scripts\setup.ps1 -CommonName 10.255.8.20

# 3) Ko'tarish:
docker compose up -d                      # master + worker + nginx
#  kuzatuv bilan:
docker compose --profile metrics up -d    # + Prometheus + Grafana
```

Birinchi `up` da custom image quriladi (bir martalik, ~1 daqiqa).

## Kirish

- **Locust web UI:** `https://localhost:8443`
  Login — `.env` dagi `WEB_USER` / `WEB_PASSWORD`.
  > Self-signed sertifikat — brauzer ogohlantirishini qabul qiling (yoki o'z CA'ngizni qo'ying).
- **Grafana:** `http://localhost:3000` — login `GRAFANA_USER` / `GRAFANA_PASSWORD`.
  "Locust" dashboard avtomatik yuklangan.

UI'da: foydalanuvchilar soni + ramp-up kiriting → **Start** → **Charts** bo'limida kuzating.

## O'z loyihangizni testlash

Uch qadam: **nishonni belgilang → ssenariyni moslang → ishga tushiring.**

### 1. Nishonni belgilash

`.env` dagi `TARGET_HOST` ni o'z loyihangizga qarating. Locust konteyner ichida ishlagani uchun
manzilni to'g'ri berish muhim:

| Loyihangiz qayerda ishlaydi | `TARGET_HOST` |
|------------------------------|---------------|
| Shu kompyuterda (host), masalan `:3000` portda | `http://host.docker.internal:3000` |
| Masofaviy / staging serverda | `https://staging.example.com` |
| Boshqa Docker konteynerda | portni host'ga chiqaring → `http://host.docker.internal:<port>` |

> `host.docker.internal` = konteyner ichidan **host kompyuteringizdagi** xizmatga murojaat manzili.

### 2. Ssenariyni o'z API'ngizga moslash

`locustfiles/locustfile.py` dagi `@task` larni o'z yo'llaringizga almashtiring:

```python
@task(5)                 # vazn: katta son = tez-tez chaqiriladi
def homepage(self):
    self.client.get("/")

@task(2)
def products(self):
    self.client.get("/products")

@task(1)
def detail(self):
    # name= -> har xil ID'lar bitta statistika qatorida yig'iladi
    self.client.get("/products/42", name="/products/[id]")
```

- `wait_time` — foydalanuvchilar so'rovlar orasidagi kutish (real xatti-harakatga o'xshatish).
- `on_start` — login/token kerak bo'lsa (faylda namuna izohlangan).
- `Faker` — realistik tasodifiy ma'lumot: `fake.word()`, `fake.email()`, `fake.name()` (image ichida bor).

### 3. Ishga tushirish

```powershell
docker compose restart master worker     # yangi manzil/ssenariyni o'qish uchun
```
So'ng `https://localhost:8443` da **Start** bosing, yoki avtomatik hisobot oling:
```powershell
.\scripts\run-test.ps1 -Users 500 -RunTime 5m
```

## Worker (yuk manbasi) sonini oshirish

Bitta worker konteyner = `WORKER_PROCESSES` ta jarayon. Yana ko'proq yuk uchun konteynerlarni
ko'paytiring (host yadrolaringizga moslang):
```powershell
docker compose up -d --scale worker=4
```

## Avtomatik (headless) test + hisobot

UI'siz bir martalik test; tugagach HTML + CSV `reports/` ga yoziladi:
```powershell
.\scripts\run-test.ps1 -Users 1000 -SpawnRate 100 -RunTime 10m
# bosqichli (sig'im) test uchun:
.\scripts\run-test.ps1 -LocustFile step_load.py
```
Natija: `reports/report-<sana>.html` va `reports/report-<sana>_*.csv`.

## Sig'imni (capacity) aniqlash

`locustfiles/step_load.py` yukni bosqichlab oshiradi (50→100→200→400→800). Qaysi bosqichda
**xatolar paydo bo'lsa** yoki **p95 javob vaqti keskin sakrasa** — loyiha "shifti" o'sha yerda.
```powershell
# .env da: LOCUST_FILE=step_load.py  →  docker compose up -d  (UI'da avtomatik o'sadi)
# yoki:    .\scripts\run-test.ps1 -LocustFile step_load.py
```
Bosqichlarni `locustfiles/step_load.py` dagi `stages` jadvalida o'zgartiring.

## Resurslarni sozlash (`.env`)

| O'zgaruvchi | Vazifa | Default |
|-------------|--------|---------|
| `WORKER_PROCESSES` | bitta worker'dagi jarayonlar | `4` |
| `WORKER_CPUS` / `WORKER_MEM_LIMIT` | worker resurs cheklovi | `2.0` / `1g` |
| `MASTER_CPUS` / `MASTER_MEM_LIMIT` | master resurs cheklovi | `1.0` / `512m` |
| `HTTPS_PORT` / `HTTP_PORT` | nginx portlari | `8443` / `8080` |
| `LOCUST_LOGLEVEL` | log darajasi | `INFO` |
| `PROM_RETENTION` | Prometheus saqlash muddati | `15d` |

## Natijalarni o'qish

| Ko'rsatkich | Ma'nosi |
|-------------|---------|
| **RPS** | sekundiga so'rovlar (o'tkazuvchanlik) |
| **95%ile (p95)** | so'rovlarning 95% shu vaqtdan tez — sekinlikni ko'rsatadi |
| **Fails %** | muvaffaqiyatsiz so'rovlar — > 0 bo'lsa, bu yuk og'irlik qilyapti |

Sig'im "shifti": RPS o'smay qoladi, p95 keskin oshadi, xatolar boshlanadi.

## Foydali buyruqlar

| Buyruq | Vazifa |
|--------|--------|
| `docker compose up -d` | asosiy stack |
| `docker compose --profile metrics up -d` | kuzatuv bilan |
| `docker compose up -d --scale worker=4` | 4 worker |
| `docker compose ps` | holat (healthcheck bilan) |
| `docker compose logs -f master` | master loglari |
| `docker compose restart master worker` | ssenariy o'zgargach |
| `docker compose down` | to'xtatish + o'chirish |
| `docker compose --profile metrics down -v` | kuzatuv ma'lumoti bilan butunlay o'chirish |

## Fayllar tuzilmasi

```
locust/
├── docker-compose.yml          # butun stack
├── Dockerfile / requirements.txt  # custom image (locust + Faker, pinned)
├── .env / .env.example         # sozlamalar va sirlar
├── locustfiles/                # test ssenariylari (locustfile.py, step_load.py)
├── nginx/default.conf.template # TLS + Basic Auth + proxy
├── certs/                      # TLS sertifikat + .htpasswd (setup.ps1 yaratadi, gitignore)
├── monitoring/                 # prometheus.yml + grafana provisioning + dashboard
├── scripts/                    # setup.ps1, run-test.ps1
└── reports/                    # HTML/CSV hisobotlar
```

## Xavfsizlik

- Faqat **o'zingizga tegishli yoki ruxsat berilgan** tizimlarni sinang — yuklama testi
  begona xizmatlarga yo'naltirilsa DoS hujumiga teng.
- `.env`, `certs/` — versiyaga **kiritilmaydi** (`.gitignore`). Production parollarni kuchli qiling.
- Web UI faqat nginx (TLS + parol) orqali. Master/worker/exporter host'ga ochilmaydi.
