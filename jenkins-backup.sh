#!/bin/bash

# Jenkins Backup Script (updated)
# Maintainer: Ramratan100

set -euo pipefail

# === Configuration ===
JENKINS_HOME="/var/lib/jenkins"
BACKUP_DIR="/opt/jenkins-backup"
GIT_REPO="https://github.com/Ramratan100/jenkins-backup.git"
JENKINS_URL="http://127.0.0.1:8080/"        # ✅ Updated to IPv4 localhost
JENKINS_USER="Ram"
JENKINS_PASS="123"  # Using initial password (not secure, but per request)
DATE=$(date +%Y%m%d_%H%M%S)

# === Start Backup ===
echo "=== Jenkins Backup Started at $(date) ==="

# Create backup directory
mkdir -p "$BACKUP_DIR"
cd "$BACKUP_DIR"

# Git setup
if [ ! -d ".git" ]; then
    echo "Cloning backup repository..."
    git clone "$GIT_REPO" .
else
    echo "Pulling latest from Git..."
    git pull origin main
fi

# Set git user info (if not already set)
git config user.name "Ramratan100"
git config user.email "rratan100@gmail.com"

# === Backup Jenkins Configuration ===
echo "Backing up Jenkins configuration..."
mkdir -p jenkins-home-backup/secrets
mkdir -p jenkins-home-backup/users
mkdir -p jenkins-home-backup/jobs
mkdir -p dsl-jobs

# Copy critical files
cp -f "$JENKINS_HOME/config.xml" jenkins-home-backup/ 2>/dev/null || true
cp -f "$JENKINS_HOME/credentials.xml" jenkins-home-backup/ 2>/dev/null || true

# Copy secrets
cp -f "$JENKINS_HOME/secrets/master.key" jenkins-home-backup/secrets/ 2>/dev/null || true
cp -f "$JENKINS_HOME/secrets/hudson.util.Secret" jenkins-home-backup/secrets/ 2>/dev/null || true

# Copy users and jobs
rsync -av --delete "$JENKINS_HOME/users/" jenkins-home-backup/users/
rsync -av --delete \
    --exclude 'builds/*/archive' \
    --exclude 'builds/*/log' \
    --exclude 'workspace' \
    "$JENKINS_HOME/jobs/" jenkins-home-backup/jobs/

# Nodes config
cp -r "$JENKINS_HOME/nodes" jenkins-home-backup/ 2>/dev/null || true

# === Export Installed Plugins List ===
echo "Exporting plugins list..."

if [ -f /opt/jenkins-cli.jar ]; then
    java -jar /opt/jenkins-cli.jar -s "$JENKINS_URL" \
        -auth "$JENKINS_USER:$JENKINS_PASS" \
        list-plugins | awk '{print $1":"$NF}' > plugins.txt
else
    echo "WARNING: jenkins-cli.jar not found at /opt. Skipping plugin export."
fi

# === Backup DSL Jobs ===
echo "Backing up DSL job scripts..."
find "$JENKINS_HOME/jobs" -name "*.groovy" -exec cp {} dsl-jobs/ \;

# === Encrypted Credentials Backup ===
if [[ -z "${ENCRYPT_PASSWORD:-}" ]]; then
    echo "ERROR: ENCRYPT_PASSWORD environment variable not set. Skipping encryption."
else
    echo "Encrypting credentials backup..."
    tar czf credentials-backup-"$DATE".tar.gz jenkins-home-backup/credentials.xml jenkins-home-backup/secrets/
    openssl enc -aes-256-cbc -salt \
        -in credentials-backup-"$DATE".tar.gz \
        -out credentials-backup-encrypted-"$DATE".tar.gz.enc \
        -k "$ENCRYPT_PASSWORD"
    rm -f credentials-backup-"$DATE".tar.gz

    # Retain last 5 encrypted backups
    echo "Cleaning old encrypted backups..."
    ls -t credentials-backup-encrypted*.enc | tail -n +6 | xargs rm -f 2>/dev/null || true
fi

# === Commit and Push to Git ===
echo "Committing changes to Git..."
git add .
git commit -m "Jenkins backup - $(date '+%Y-%m-%d %H:%M:%S')" || echo "No changes to commit"
git push origin main

echo "=== Jenkins Backup Completed at $(date) ==="

# === Optional: Email Notification Placeholder ===
# Replace with actual mail command or integration
echo "Sending email notification... (not implemented)"

