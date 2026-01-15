# PSL Mail Server

> Serveur de messagerie PSL Conferences basé sur [Stalwart Mail Server](https://github.com/stalwartlabs/stalwart)

## Statut

✅ **Déployé et opérationnel** sur `213.199.34.93`

✅ **DNS configuré** pour `mail.pslconferences.com`

✅ **TLS configuré** avec certificats Let's Encrypt (valide jusqu'au 15 avril 2026)

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    mail.pslconferences.com                   │
├─────────────────────────────────────────────────────────────┤
│  Traefik (Reverse Proxy + TLS Let's Encrypt)                │
├─────────────────────────────────────────────────────────────┤
│  Stalwart Mail Server (Docker)                              │
│  ├── SMTP (25)                                              │
│  ├── SMTPS (465) - TLS implicite                            │
│  ├── Submission (587) - STARTTLS                            │
│  ├── IMAP (143) - STARTTLS                                  │
│  ├── IMAPS (993) - TLS implicite                            │
│  ├── POP3 (110) - STARTTLS                                  │
│  ├── POP3S (995) - TLS implicite                            │
│  ├── HTTPS (443 via Traefik) - WebAdmin, JMAP, CalDAV       │
│  └── ManageSieve (4190)                                     │
├─────────────────────────────────────────────────────────────┤
│  Storage: RocksDB (local)                                   │
│  TLS: Let's Encrypt (via Traefik ACME)                      │
└─────────────────────────────────────────────────────────────┘
```

## Prérequis

- Docker 24+
- Docker Compose 2.x
- Ports ouverts : 25, 80, 110, 143, 443, 465, 587, 993, 995, 4190
- DNS configuré (voir section DNS)

## Installation

### 1. Cloner le repo

```bash
git clone https://github.com/thearchit3ct/psl-mail-server.git
cd psl-mail-server
```

### 2. Configurer l'environnement

```bash
cp .env.example .env
nano .env  # Ajuster les valeurs
```

### 3. Lancer le serveur

```bash
docker compose up -d
```

### 4. Accéder à l'interface d'administration

- URL : https://mail.pslconferences.com
- Webmail : https://webmail.pslconferences.com

## Configuration DNS

### ✅ DNS Configuré

Les enregistrements DNS suivants sont en place :

```dns
; A Record
mail.pslconferences.com.    IN  A       213.199.34.93

; MX Record
pslconferences.com.         IN  MX  10  mail.pslconferences.com.

; SPF Record
pslconferences.com.         IN  TXT     "v=spf1 mx a:mail.pslconferences.com ~all"

; DKIM Record
default._domainkey.pslconferences.com.  IN  TXT  "v=DKIM1; k=rsa; p=..."

; DMARC Record
_dmarc.pslconferences.com.  IN  TXT     "v=DMARC1; p=quarantine; rua=mailto:dmarc@pslconferences.com"

; Reverse DNS (PTR)
213.199.34.93  IN  PTR  mail.pslconferences.com.
```

## Comptes email

### Compte principal

| Adresse | Usage |
|---------|-------|
| admin@pslconferences.com | Administration et compte principal |

### Alias configurés (13 alias)

Tous les alias suivants redirigent vers `admin@pslconferences.com` :

| Alias | Usage |
|-------|-------|
| contact@pslconferences.com | Contact général |
| devis@pslconferences.com | Demandes de devis |
| noreply@pslconferences.com | Emails transactionnels |
| info@pslconferences.com | Informations générales |
| support@pslconferences.com | Support technique |
| reservation@pslconferences.com | Réservations |
| facturation@pslconferences.com | Facturation |
| commercial@pslconferences.com | Service commercial |
| direction@pslconferences.com | Direction |
| rh@pslconferences.com | Ressources humaines |
| crm@pslconferences.com | CRM / Gestion relation client |
| postmaster@pslconferences.com | Postmaster (RFC 5321) |
| abuse@pslconferences.com | Signalement d'abus (RFC 2142) |

## Fonctionnalités

### Protocoles supportés

- **JMAP** : API moderne pour email/calendrier/contacts
- **IMAP4rev2** : Accès email standard (ports 143/993)
- **POP3** : Téléchargement email (ports 110/995)
- **SMTP** : Envoi/réception email (ports 25/465/587)
- **CalDAV** : Calendriers
- **CardDAV** : Contacts
- **WebDAV** : Stockage fichiers
- **ManageSieve** : Filtres email (port 4190)

### Sécurité

- TLS automatique (Let's Encrypt) sur tous les ports sécurisés
- DKIM signing avec clé RSA-2048
- SPF, DMARC, ARC
- Anti-spam avec IA
- 2FA-TOTP disponible
- Chiffrement S/MIME et OpenPGP

## Configuration TLS

Les certificats TLS sont extraits de Traefik et configurés dans Stalwart :

```
/opt/stalwart/etc/
├── fullchain.pem    # Certificat + chaîne intermédiaire
├── privkey.pem      # Clé privée
├── dkim.key         # Clé DKIM
└── config.toml      # Configuration principale
```

### Ports avec TLS implicite

- **993** : IMAPS
- **465** : SMTPS
- **995** : POP3S

### Ports avec STARTTLS

- **143** : IMAP
- **587** : Submission
- **110** : POP3

## Commandes utiles

```bash
# Voir les logs
docker compose logs -f stalwart

# Redémarrer
docker compose restart

# Arrêter
docker compose down

# Mise à jour
docker compose pull && docker compose up -d

# Backup
tar -czvf backup-mail-$(date +%Y%m%d).tar.gz ./data

# Accéder au shell
docker compose exec stalwart /bin/sh

# CLI Stalwart (dans le conteneur)
docker compose exec stalwart stalwart-cli -u https://127.0.0.1:443 -c admin:PASSWORD <commande>
```

## Monitoring

### Vérifier le statut

```bash
# Santé du conteneur
docker compose ps

# Ports ouverts
netstat -tlnp | grep -E '(25|143|465|587|993)'

# Test SMTP
telnet mail.pslconferences.com 25

# Test IMAP TLS
openssl s_client -connect mail.pslconferences.com:993

# Test SMTP TLS
openssl s_client -connect mail.pslconferences.com:465
```

### Logs

```bash
# Tous les logs
docker compose logs -f

# Logs SMTP uniquement
docker compose logs -f | grep -i smtp

# Logs d'erreur
docker compose logs -f | grep -i error
```

## Configuration client mail

### Paramètres de connexion

| Paramètre | Valeur |
|-----------|--------|
| Serveur entrant (IMAP) | mail.pslconferences.com |
| Port IMAP | 993 (SSL/TLS) |
| Serveur sortant (SMTP) | mail.pslconferences.com |
| Port SMTP | 465 (SSL/TLS) ou 587 (STARTTLS) |
| Authentification | Mot de passe normal |
| Nom d'utilisateur | adresse email complète |

## Troubleshooting

### Certificat TLS non généré

```bash
# Vérifier les logs ACME
docker compose logs | grep -i acme

# Vérifier que le port 80 est accessible
curl -I http://mail.pslconferences.com/.well-known/acme-challenge/test

# Vérifier le certificat
openssl s_client -connect mail.pslconferences.com:993 -showcerts
```

### Emails non reçus

1. Vérifier les enregistrements MX
2. Vérifier SPF/DKIM/DMARC
3. Vérifier les logs spam
4. Tester avec mail-tester.com

### Authentification échouée

```bash
# Vérifier les IPs bloquées
docker compose exec stalwart stalwart-cli -u https://127.0.0.1:443 -c admin:PASSWORD server list-config server.blocked-ip

# Débloquer une IP
docker compose exec stalwart stalwart-cli -u https://127.0.0.1:443 -c admin:PASSWORD server delete-config server.blocked-ip.IP_ADDRESS
```

## Licence

Configuration propriétaire PSL Conferences.
Stalwart Mail Server sous licence AGPL-3.0.
