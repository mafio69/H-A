#!/usr/bin/env bash

# Skrypt wyszukujący sekrety w repozytorium Git (z nastawieniem na Google Ecosystem)

# Kolory do czytelnego wyświetlania wyników
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== Skanowanie repozytorium (GCP & Google Ecosystem) ===${NC}\n"

# Flagi dla git grep: -n (numer linii), -I (ignoruj binarne), -i (case-insensitive), -E (Extended Regex)
GIT_GREP_CMD="git grep -n -I -E -i"

FOUND=0

scan_pattern() {
    local label="$1"
    local pattern="$2"

    echo -e "${YELLOW}[*] Skanowanie: ${label}...${NC}"

    results=$($GIT_GREP_CMD "$pattern" 2>/dev/null)

    if [ -n "$results" ]; then
        echo -e "${RED}[!] Znaleziono potencjalne sekrety (${label}):${NC}"
        echo "$results"
        echo ""
        FOUND=$((FOUND + 1))
    fi
}

# --- GOOGLE ECOSYSTEM PATTERNS ---

# 1. Google API Keys (zaczynają się od AIza...)
scan_pattern "Google API Key / AI Studio Key (AIza...)" "AIzaSy[a-zA-Z0-9_\-]{33}"

# 2. Google OAuth Access & Refresh Tokens
scan_pattern "Google OAuth Access Token" "ya29\.[0-9a-zA-Z_\-]+"
scan_pattern "Google OAuth Refresh Token" "1//[0-9a-zA-Z_\-]+"

# 3. GCP Service Account Keys (Private Key w JSON)
scan_pattern "GCP Service Account Private Key (JSON)" "\"private_key\"[[:space:]]*:[[:space:]]*\"-----BEGIN PRIVATE KEY-----\\\\n"
scan_pattern "GCP Service Account Type Field" "\"type\"[[:space:]]*:[[:space:]]*\"service_account\""

# 4. Google Cloud Storage / Firebase URLs z tokenami
scan_pattern "Firebase / GCS URL z tokenem" "firebasestorage\.googleapis\.com\/v0\/b\/[^\/]+\/o\/.*\?token="

# 5. Firebase Web Configuration / Realtime Database Credentials
scan_pattern "Firebase Config (messagingSenderId / appId)" "(messagingSenderId|appId|measurementId)[[:space:]]*:[[:space:]]*['\"][0-9a-zA-Z:\-_]+['\"]"

# --- GENERIC & OTHER CRITICAL PATTERNS ---

# 6. Klucze prywatne SSH / PEM
scan_pattern "Klucze prywatne (SSH / PEM)" "-----BEGIN (RSA|DSA|EC|OPENSSH|PRIVATE) KEY-----"

# 7. Dane dostępowe w połączeniach (MySQL, PostgreSQL, Redis, AMQP)
scan_pattern "Dane dostępowe w URL (DB/Redis/AMQP)" "(mysql|postgres|postgresql|mongodb|redis|amqp|smtps?)://[^:]+:[^@]+@"

# 8. Ogólne przypisania haseł i tokenów w kodzie (.env, configs)
scan_pattern "Przypisania haseł i tokenów" "(password|passwd|pwd|secret_key|access_token|auth_token)[[:space:]]*[=:]+[[:space:]]*['\"][^'\"]{4,}['\"]"

# --- PODSUMOWANIE ---

echo "=========================================="
if [ $FOUND -eq 0 ]; then
    echo -e "${GREEN}[OK] Czysto! Nie wykryto kluczy Google ani innych sekretów.${NC}"
    exit 0
else
    echo -e "${RED}[OSTRZEŻENIE] Wykryto $FOUND kategorii potencjalnych sekretów! Zweryfikuj pliki przed zmianami.${NC}"
    exit 1
fi