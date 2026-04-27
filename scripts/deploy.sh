#!/bin/bash
# =====================================================
# MERPUZ — Manual Deploy Script
# Ishlatish: ./scripts/deploy.sh [IMAGE_TAG]
# =====================================================

set -e

IMAGE_NAME="${DOCKER_HUB_USERNAME:-youruser}/merpuz"
IMAGE_TAG="${1:-latest}"
CONTAINER_NAME="merpuz_app"
DEPLOY_DIR="/opt/merpuz"

echo "========================================"
echo " 🚀 MERPUZ Manual Deploy"
echo " Image: ${IMAGE_NAME}:${IMAGE_TAG}"
echo "========================================"

cd $DEPLOY_DIR

# Joriy tagni saqlash (rollback uchun)
CURRENT_TAG=$(docker inspect --format='{{index .Config.Labels "version"}}' $CONTAINER_NAME 2>/dev/null || echo "none")
echo "$CURRENT_TAG" > $DEPLOY_DIR/.last_good_tag
echo "💾 Joriy tag saqlandi: $CURRENT_TAG"

# Yangi image pull qilish
echo "📦 Image yuklanmoqda..."
docker pull ${IMAGE_NAME}:${IMAGE_TAG}

# Zero-downtime restart
echo "🔄 Konteyner yangilanmoqda (zero-downtime)..."
IMAGE_NAME=$IMAGE_NAME IMAGE_TAG=$IMAGE_TAG \
  docker compose up -d --no-deps --pull never app

# Health check
echo "⏳ Health check..."
sleep 10
for i in {1..12}; do
  STATUS=$(docker inspect --format='{{.State.Health.Status}}' $CONTAINER_NAME 2>/dev/null || echo "starting")
  echo "  [$i/12] Status: $STATUS"
  if [ "$STATUS" = "healthy" ]; then
    echo ""
    echo "✅ Deploy muvaffaqiyatli! Tag: ${IMAGE_TAG}"
    docker image prune -f --filter "label=app=merpuz" 2>/dev/null || true
    exit 0
  fi
  sleep 5
done

echo ""
echo "❌ Health check o'tmadi! Rollback boshlanmoqda..."
./scripts/rollback.sh
exit 1
