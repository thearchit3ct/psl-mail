#!/bin/bash
# backup.sh - Sauvegarde des données Stalwart
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="${PROJECT_DIR}/backups"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="stalwart-backup-${DATE}.tar.gz"

echo "================================================"
echo "  PSL Mail Server - Sauvegarde"
echo "================================================"
echo ""

# Créer le répertoire de backup
mkdir -p "$BACKUP_DIR"

# Arrêter temporairement pour backup cohérent (optionnel)
read -p "Arrêter Stalwart pendant la sauvegarde ? (recommandé) (y/N) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "[1/3] Arrêt de Stalwart..."
    cd "$PROJECT_DIR"
    docker compose stop
    RESTART=true
else
    RESTART=false
fi

# Créer le backup
echo "[2/3] Création de la sauvegarde..."
cd "$PROJECT_DIR"
tar -czvf "${BACKUP_DIR}/${BACKUP_FILE}" \
    --exclude='*.log' \
    data/ \
    .env \
    docker-compose.yml

echo "  ✓ Sauvegarde créée : ${BACKUP_DIR}/${BACKUP_FILE}"

# Redémarrer si nécessaire
if [ "$RESTART" = true ]; then
    echo "[3/3] Redémarrage de Stalwart..."
    docker compose start
fi

# Afficher la taille
SIZE=$(du -h "${BACKUP_DIR}/${BACKUP_FILE}" | cut -f1)
echo ""
echo "================================================"
echo "  Sauvegarde terminée"
echo "  Fichier : ${BACKUP_FILE}"
echo "  Taille  : ${SIZE}"
echo "================================================"

# Nettoyage des anciennes sauvegardes (garder les 5 dernières)
echo ""
echo "Nettoyage des anciennes sauvegardes (garde les 5 dernières)..."
cd "$BACKUP_DIR"
ls -t stalwart-backup-*.tar.gz 2>/dev/null | tail -n +6 | xargs -r rm -v
