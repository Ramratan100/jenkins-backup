#!/bin/bash

# Jenkins Backup Cron Setup Script

echo "Setting up Jenkins backup automation..."

# Create backup script directory
mkdir -p /opt/jenkins-scripts
mkdir -p /var/log/jenkins-backup

# Copy backup script
cp jenkins-backup.sh /opt/jenkins-scripts/
chmod +x /opt/jenkins-scripts/jenkins-backup.sh

# Setup Git SSH keys for automated push
if [ ! -f /var/lib/jenkins/.ssh/id_rsa ]; then
    echo "Generating SSH key for Jenkins user..."
    sudo -u jenkins ssh-keygen -t rsa -b 4096 -f /var/lib/jenkins/.ssh/id_rsa -N ""
    echo "Add this public key to your Git server:"
    cat /var/lib/jenkins/.ssh/id_rsa.pub
fi

# Add Git host to known_hosts
sudo -u jenkins ssh-keyscan your-git-server >> /var/lib/jenkins/.ssh/known_hosts

# Create cron job for Jenkins user
echo "Creating cron jobs..."

# Backup every 6 hours
(crontab -u jenkins -l 2>/dev/null; echo "0 */6 * * * /opt/jenkins-scripts/jenkins-backup.sh >> /var/log/jenkins-backup/backup.log 2>&1") | crontab -u jenkins -

# Daily full backup at 2 AM
(crontab -u jenkins -l 2>/dev/null; echo "0 2 * * * /opt/jenkins-scripts/jenkins-backup.sh >> /var/log/jenkins-backup/daily-backup.log 2>&1") | crontab -u jenkins -

# Weekly cleanup of old logs
(crontab -u jenkins -l 2>/dev/null; echo "0 3 * * 0 find /var/log/jenkins-backup -type f -mtime +30 -delete") | crontab -u jenkins -

echo "Cron jobs setup complete!"
echo "Current crontab for jenkins user:"
crontab -u jenkins -l

# Create logrotate configuration
cat > /etc/logrotate.d/jenkins-backup <<EOF
/var/log/jenkins-backup/*.log {
    daily
    rotate 30
    compress
    delaycompress
    notifempty
    create 0644 jenkins jenkins
    sharedscripts
}
EOF

echo "Logrotate configuration created!"

# Test backup script
echo "Running test backup..."
sudo -u jenkins /opt/jenkins-scripts/jenkins-backup.sh

echo "Setup complete! Check /var/log/jenkins-backup/backup.log for results"
