#!/bin/bash
# deploy.sh - Script de déploiement Stalwart Mail Server
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "================================================"
echo "  PSL Mail Server - Déploiement Stalwart"
echo "================================================"
echo ""

# Vérifications préalables
check_requirements() {
    echo "[1/6] Vérification des prérequis..."

    if ! command -v docker &> /dev/null; then
        echo "❌ Docker non installé"
        exit 1
    fi
    echo "  ✓ Docker installé"

    if ! command -v docker compose &> /dev/null; then
        echo "❌ Docker Compose non installé"
        exit 1
    fi
    echo "  ✓ Docker Compose installé"

    # Vérifier les ports
    for port in 25 80 110 143 443 465 587 993 995 4190; do
        if netstat -tlnp 2>/dev/null | grep -q ":${port}\s" || ss -tlnp 2>/dev/null | grep -q ":${port}\s"; then
            echo "⚠️  Port $port déjà utilisé"
            read -p "Continuer quand même ? (y/N) " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                exit 1
            fi
        fi
    done
    echo "  ✓ Ports disponibles"
}

# Créer le fichier .env
setup_env() {
    echo ""
    echo "[2/6] Configuration de l'environnement..."

    if [ ! -f "$PROJECT_DIR/.env" ]; then
        cp "$PROJECT_DIR/.env.example" "$PROJECT_DIR/.env"
        echo "  ⚠️  Fichier .env créé - MODIFIEZ LES VALEURS PAR DÉFAUT !"
        echo ""
        echo "  Éditez $PROJECT_DIR/.env avant de continuer"
        read -p "  Appuyez sur Entrée quand c'est fait..."
    else
        echo "  ✓ Fichier .env existant"
    fi
}

# Créer les répertoires
setup_directories() {
    echo ""
    echo "[3/6] Création des répertoires..."

    mkdir -p "$PROJECT_DIR/data"
    chmod 755 "$PROJECT_DIR/data"
    echo "  ✓ Répertoire data/ créé"
}

# Démarrer Stalwart
start_stalwart() {
    echo ""
    echo "[4/6] Démarrage de Stalwart..."

    cd "$PROJECT_DIR"
    docker compose pull
    docker compose up -d

    echo "  ⏳ Attente du démarrage (30s)..."
    sleep 30

    if docker compose ps | grep -q "Up"; then
        echo "  ✓ Stalwart démarré"
    else
        echo "  ❌ Erreur au démarrage"
        docker compose logs --tail=50
        exit 1
    fi
}

# Vérifier le statut
check_status() {
    echo ""
    echo "[5/6] Vérification du statut..."

    # Test HTTP
    if curl -s -o /dev/null -w "%{http_code}" http://localhost/ | grep -q "200\|301\|302"; then
        echo "  ✓ HTTP accessible"
    else
        echo "  ⚠️  HTTP non accessible (normal si HTTPS forcé)"
    fi

    # Test SMTP
    if nc -z localhost 25 2>/dev/null; then
        echo "  ✓ SMTP (25) accessible"
    else
        echo "  ⚠️  SMTP (25) non accessible"
    fi

    # Test IMAP
    if nc -z localhost 993 2>/dev/null; then
        echo "  ✓ IMAPS (993) accessible"
    else
        echo "  ⚠️  IMAPS (993) non accessible"
    fi
}

# Afficher les informations
show_info() {
    echo ""
    echo "[6/6] Informations de connexion"
    echo "================================================"
    echo ""
    echo "  Interface admin : https://mail.pslconferences.com"
    echo "  SMTP            : mail.pslconferences.com:587 (STARTTLS)"
    echo "  IMAP            : mail.pslconferences.com:993 (SSL/TLS)"
    echo "  POP3            : mail.pslconferences.com:995 (SSL/TLS)"
    echo ""
    echo "  ⚠️  Configurez les DNS selon le README.md"
    echo "  ⚠️  Créez un compte admin via l'interface web"
    echo ""
    echo "================================================"
    echo "  Déploiement terminé !"
    echo "================================================"
}

# Exécution
check_requirements
setup_env
setup_directories
start_stalwart
check_status
show_info
