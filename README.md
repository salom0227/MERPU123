# 🚀 MERPUZ — To'liq DevOps Qo'llanma

> React + Vite loyihasi uchun Docker, CI/CD, Zero-Downtime Deploy va Rollback

---

## 📁 Fayl Tuzilmasi

```
MERPUZ/
├── Dockerfile                        # Multi-stage Docker build
├── docker-compose.yml                # Production compose
├── docker-compose.override.yml       # Local dev override
├── .env.example                      # Environment o'zgaruvchilar namunasi
├── .gitignore
├── nginx/
│   └── nginx.conf                    # SPA routing + proxy + gzip
├── scripts/
│   ├── deploy.sh                     # Manual deploy skripti
│   └── rollback.sh                   # Rollback skripti
└── .github/
    └── workflows/
        └── deploy.yml                # GitHub Actions CI/CD
```

---

## ⚡ Tezkor Boshlash (5 daqiqada)

### 1. Reponi tayyorlash

```bash
# Loyiha papkasiga kiring
cd MERPUZ

# DevOps fayllarni joylashtiring (Dockerfile, nginx/, scripts/, .github/)
# .env.example dan nusxa oling
cp .env.example .env
# .env faylini o'zingizga mos tahrirlang
```

### 2. Local'da sinab ko'rish

```bash
# Build va ishga tushirish
docker compose up --build

# http://localhost:3000 da ochiladi (override.yml orqali)
```

### 3. GitHub Secrets sozlash

GitHub repo → Settings → Secrets and variables → Actions:

| Secret nomi | Qiymat |
|---|---|
| `DOCKER_HUB_USERNAME` | Docker Hub login |
| `DOCKER_HUB_TOKEN` | Docker Hub → Security → New Token |
| `SERVER_HOST` | Server IP yoki domain |
| `SERVER_USER` | SSH user (ubuntu, root, ...) |
| `SERVER_SSH_KEY` | `cat ~/.ssh/id_rsa` — to'liq private key |
| `SERVER_PORT` | SSH port (odatda `22`) |
| `TELEGRAM_BOT_TOKEN` | (ixtiyoriy) Telegram xabar uchun |
| `TELEGRAM_CHAT_ID` | (ixtiyoriy) Telegram chat ID |

### 4. Serverni tayyorlash (bir marta)

```bash
# Serverga SSH orqali kiring
ssh ubuntu@your-server-ip

# Docker o'rnatish
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker

# Deploy papkasini yaratish
sudo mkdir -p /opt/merpuz/nginx
sudo chown -R $USER:$USER /opt/merpuz

# nginx.conf va docker-compose.yml ni serverga yuklang
scp nginx/nginx.conf ubuntu@server:/opt/merpuz/nginx/
scp docker-compose.yml ubuntu@server:/opt/merpuz/
```

### 5. Deploy!

```bash
# main branchga push qiling — CI/CD avtomatik ishlaydi
git add .
git commit -m "feat: deploy sozlandi"
git push origin main
```

---

## 🐳 Docker Tafsilotlari

### Dockerfile (Multi-stage)

```
Stage 1 (builder) → Node 20 Alpine → npm ci → npm run build → dist/
Stage 2 (production) → Nginx Alpine → dist/ fayllar → 80-port
```

**Afzalliklari:**
- Final image juda kichik (~25 MB) — faqat nginx va dist/
- Build asboblari (node_modules) final imagega kirmaydi
- Alpine Linux — minimal attack surface

### Image o'lchamlari (taxminiy)

| Stage | O'lcham |
|---|---|
| Builder | ~400 MB |
| **Production (final)** | **~25 MB** |

---

## 🔄 CI/CD Pipeline

```
git push → GitHub Actions ishga tushadi
    │
    ├── JOB 1: Build & Test
    │     npm ci → npm run build → dist/ tekshirish
    │
    ├── JOB 2: Docker Build & Push
    │     Docker image build → Docker Hub ga push
    │     Tag: sha-abc1234 + latest
    │
    ├── JOB 3: Deploy (Zero-Downtime)
    │     SSH → docker pull → docker compose up → health check
    │     ❌ Muvaffaqiyatsiz → avtomatik rollback
    │
    └── JOB 4: Telegram xabar (ixtiyoriy)
```

### Trigger shartlari

| Holat | Nima bo'ladi |
|---|---|
| `main` ga push | To'liq pipeline (build + deploy) |
| PR ochilganda | Faqat build + test |
| `develop` ga push | Faqat build (deploy yo'q) |

---

## 🛡️ Zero-Downtime Deploy

Har bir deployda:

1. **Yangi image pull qilinadi** — eski konteyner hali ishlayapti
2. **`start-first` order** — yangi konteyner ishga tushadi, eski to'xtatiladi
3. **Health check kutiladi** — `/health` endpoint `200 OK` qaytargunicha
4. **Muvaffaqiyatli** → eski image tozalanadi
5. **Muvaffaqiyatsiz** → oldingi tag bilan avtomatik rollback

```bash
# Health check endpoint
curl http://your-server/health
# → healthy
```

---

## ⏪ Rollback

### Avtomatik (CI/CD orqali)
Deploy muvaffaqiyatsiz bo'lsa, pipeline o'zi rollback qiladi.

### Manual rollback

```bash
# Serverga kiring
ssh ubuntu@your-server-ip
cd /opt/merpuz

# Oldingi versiyaga qaytish (avtomatik saqlangan tag)
./scripts/rollback.sh

# Yoki aniq tag bilan
./scripts/rollback.sh sha-abc1234
```

### Barcha mavjud imaglarni ko'rish

```bash
docker images | grep merpuz
```

---

## 🔧 Manual Deploy (CI/CD siz)

```bash
# Serverda
cd /opt/merpuz
./scripts/deploy.sh sha-abc1234

# Yoki latest bilan
./scripts/deploy.sh latest
```

---

## 📊 Monitoring va Loglar

```bash
# Konteyner holati
docker ps

# Loglar (real-time)
docker logs merpuz_app -f

# Oxirgi 100 qator log
docker logs merpuz_app --tail=100

# Resurs ishlatishi
docker stats merpuz_app

# Health holati
docker inspect --format='{{.State.Health.Status}}' merpuz_app
```

---

## 🌐 Nginx Sozlamalari

### SPA Routing
Barcha URL lar `/index.html` ga yo'naltiriladi — React Router ishlaydi.

### API Proxy (ixtiyoriy)
`/api/*` so'rovlar avtomatik `https://pprback.tm1.uz/api/` ga yo'naltiriladi.
Bu CORS muammolarini hal qiladi.

### Cache
`.js`, `.css`, rasm va fontlar 1 yil cache qilinadi (`immutable`).

### Gzip
Barcha matnli fayllar avtomatik siqiladi — tezlik +40-60%.

---

## 🔒 Xavfsizlik

- `X-Frame-Options: SAMEORIGIN` — Clickjacking himoya
- `X-Content-Type-Options: nosniff` — MIME sniffing himoya
- `X-XSS-Protection` — XSS himoya
- `.env` fayli git'ga kirmaydi (`.gitignore` orqali)
- SSH key GitHub Secrets'da saqlanadi — serverda saqlanmaydi
- Docker image minimal Alpine base

---

## 🛠️ Troubleshooting

### Build muvaffaqiyatsiz

```bash
# Local'da to'liq build
docker build -t merpuz:test . --progress=plain
```

### Konteyner ishga tushmayapti

```bash
docker logs merpuz_app --tail=50
docker inspect merpuz_app
```

### Nginx 404 xatosi

`nginx/nginx.conf` dagi `try_files $uri $uri/ /index.html;` qatori borligini tekshiring.

### SSH bilan ulanib bo'lmayapti (CI/CD)

```bash
# GitHub Secret'dagi SSH keyni tekshirish
# Serverdagi authorized_keys ga public key qo'shilganmi?
cat ~/.ssh/authorized_keys
```

### Docker Hub push xatosi

```bash
# Token yangilang: hub.docker.com → Account Settings → Security
# GitHub Secret'da DOCKER_HUB_TOKEN ni yangilang
```

---

## 📋 Qisqa Komandalar

```bash
# Local ishga tushirish
docker compose up --build

# Production imageni local test qilish
docker build -t merpuz:local .
docker run -p 8080:80 merpuz:local

# Konteynerni to'xtatish
docker compose down

# Hamma narsani tozalash
docker compose down --rmi all -v

# Server holati
ssh ubuntu@server "docker ps && docker stats --no-stream merpuz_app"
```

---

## 📞 Muhim Manzillar

| Xizmat | URL |
|---|---|
| Ilova (production) | `http://your-server-ip` |
| Health check | `http://your-server-ip/health` |
| Backend API | `https://pprback.tm1.uz/api` |
| Docker Hub | `hub.docker.com/r/youruser/merpuz` |
| GitHub Actions | `github.com/youruser/MERPUZ/actions` |

---

*MERPUZ DevOps qo'llanmasi — to'liq versiya*
