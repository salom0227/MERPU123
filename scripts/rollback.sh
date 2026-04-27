#!/bin/bash
# =====================================================
# MERPUZ — Manual Rollback Script
# Ishlatish: ./scripts/rollback.sh [IMAGE_TAG]
# =====================================================

set -e

IMAGE_NAME="${DOCKER_HUB_USERNAME:-youruser}/merpuz"
LAST_TAG_FILE="/opt/merpuz/.last_good_tag"

# Tag argument yoki fayldan o'qish
if [ -n "$1" ]; then
  ROLLBACK_TAG="$1"
elif [ -f "$LAST_TAG_FILE" ]; then
  ROLLBACK_TAG=$(cat "$LAST_TAG_FILE")
else
  echo "❌ Rollback tag topilmadi. Tag argument bering: ./rollback.sh sha-abc1234"
  exit 1
fi

echo "⏪ Rolling back to: ${IMAGE_NAME}:${ROLLBACK_TAG}"
cd /opt/merpuz

IMAGE_NAME=$IMAGE_NAME IMAGE_TAG=$ROLLBACK_TAG \
  docker compose up -d --no-deps --pull never app

echo "⏳ Health check kutilmoqda..."
sleep 8
STATUS=$(docker inspect --format='{{.State.Health.Status}}' merpuz_app 2>/dev/null || echo "unknown")

if [ "$STATUS" = "healthy" ]; then
  echo "✅ Rollback muvaffaqiyatli: ${ROLLBACK_TAG}"
else
  echo "⚠️  Container holati: $STATUS. Loglarni tekshiring:"
  docker logs merpuz_app --tail=50
  exit 1
fi
