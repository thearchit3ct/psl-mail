#!/bin/bash
# test-mail.sh - Tests du serveur mail
set -e

DOMAIN="${1:-pslconferences.com}"
MAIL_HOST="${2:-mail.pslconferences.com}"

echo "================================================"
echo "  PSL Mail Server - Tests"
echo "================================================"
echo ""
echo "  Domaine : $DOMAIN"
echo "  Serveur : $MAIL_HOST"
echo ""

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass() { echo -e "${GREEN}✓${NC} $1"; }
fail() { echo -e "${RED}✗${NC} $1"; }
warn() { echo -e "${YELLOW}⚠${NC} $1"; }

echo "=== Tests DNS ==="
echo ""

# Test A Record
echo -n "A Record (mail.$DOMAIN): "
A_RECORD=$(dig +short "$MAIL_HOST" A)
if [ -n "$A_RECORD" ]; then
    pass "$A_RECORD"
else
    fail "Non trouvé"
fi

# Test MX Record
echo -n "MX Record ($DOMAIN): "
MX_RECORD=$(dig +short "$DOMAIN" MX)
if [ -n "$MX_RECORD" ]; then
    pass "$MX_RECORD"
else
    fail "Non trouvé"
fi

# Test SPF
echo -n "SPF Record ($DOMAIN): "
SPF_RECORD=$(dig +short "$DOMAIN" TXT | grep -i spf || true)
if [ -n "$SPF_RECORD" ]; then
    pass "$(echo $SPF_RECORD | cut -c1-50)..."
else
    warn "Non trouvé (recommandé)"
fi

# Test DKIM
echo -n "DKIM Record (default._domainkey.$DOMAIN): "
DKIM_RECORD=$(dig +short "default._domainkey.$DOMAIN" TXT || true)
if [ -n "$DKIM_RECORD" ]; then
    pass "Configuré"
else
    warn "Non trouvé (sera généré par Stalwart)"
fi

# Test DMARC
echo -n "DMARC Record (_dmarc.$DOMAIN): "
DMARC_RECORD=$(dig +short "_dmarc.$DOMAIN" TXT || true)
if [ -n "$DMARC_RECORD" ]; then
    pass "$(echo $DMARC_RECORD | cut -c1-50)..."
else
    warn "Non trouvé (recommandé)"
fi

echo ""
echo "=== Tests Ports ==="
echo ""

# Test ports
test_port() {
    local port=$1
    local name=$2
    echo -n "$name (port $port): "
    if nc -z -w5 "$MAIL_HOST" "$port" 2>/dev/null; then
        pass "Ouvert"
    else
        fail "Fermé ou inaccessible"
    fi
}

test_port 25 "SMTP"
test_port 465 "SMTPS"
test_port 587 "Submission"
test_port 143 "IMAP"
test_port 993 "IMAPS"
test_port 110 "POP3"
test_port 995 "POP3S"
test_port 443 "HTTPS"

echo ""
echo "=== Tests TLS ==="
echo ""

# Test certificat
echo -n "Certificat TLS ($MAIL_HOST:443): "
CERT_INFO=$(echo | openssl s_client -connect "$MAIL_HOST:443" -servername "$MAIL_HOST" 2>/dev/null | openssl x509 -noout -dates 2>/dev/null || true)
if [ -n "$CERT_INFO" ]; then
    EXPIRY=$(echo "$CERT_INFO" | grep "notAfter" | cut -d= -f2)
    pass "Valide jusqu'au $EXPIRY"
else
    fail "Non trouvé ou invalide"
fi

# Test STARTTLS SMTP
echo -n "STARTTLS SMTP ($MAIL_HOST:587): "
STARTTLS=$(echo "QUIT" | openssl s_client -starttls smtp -connect "$MAIL_HOST:587" 2>/dev/null | grep -i "certificate" || true)
if [ -n "$STARTTLS" ]; then
    pass "Supporté"
else
    warn "Non disponible"
fi

echo ""
echo "=== Test SMTP ==="
echo ""

# Test EHLO
echo -n "SMTP EHLO: "
EHLO_RESPONSE=$(echo -e "EHLO test\nQUIT" | nc -w5 "$MAIL_HOST" 25 2>/dev/null | head -5 || true)
if echo "$EHLO_RESPONSE" | grep -q "250"; then
    pass "OK"
    echo "  Réponse: $(echo "$EHLO_RESPONSE" | head -1)"
else
    fail "Pas de réponse"
fi

echo ""
echo "=== Résumé ==="
echo ""
echo "Pour des tests plus poussés :"
echo "  - https://mxtoolbox.com/SuperTool.aspx?action=mx:$DOMAIN"
echo "  - https://www.mail-tester.com"
echo "  - https://dmarcian.com/dmarc-inspector/?domain=$DOMAIN"
echo ""
echo "================================================"
