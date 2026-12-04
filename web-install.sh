#!/bin/bash
set -e

TOMCAT_VERSION="10.1.62"
TOMCAT_DIR="/opt/tomcat"

# 1. Install Java (OpenJDK 17) and utilities
dnf update -y
dnf install -y java-17-openjdk-devel wget tar

# 2. Create a non-login tomcat user and group
groupadd -r tomcat || true
useradd -r -s /bin/false -g tomcat -d $TOMCAT_DIR tomcat || true

# 3. Download and extract Apache Tomcat
mkdir -p $TOMCAT_DIR
wget -q "https://downloads.apache.org/tomcat/tomcat-9/v9.0.124/bin/apache-tomcat-9.0.124-deployer.tar.gz" -O /tmp/apache-tomcat-9.0.124-deployer.tar.gz
tar -xzf /tmp/apache-tomcat-9.0.124-deployer.tar.gz -C $TOMCAT_DIR --strip-components=1
rm -f /tmp/apache-tomcat-9.0.124-deployer.tar.gz

# 4. Set directory permissions
chown -R tomcat:tomcat $TOMCAT_DIR
chmod +x $TOMCAT_DIR/bin/*.sh

# 5. Create systemd unit file
JAVA_PATH=$(dirname $(dirname $(readlink -f $(which java))))

cat <<EOF > /etc/systemd/system/tomcat.service
[Unit]
Description=Apache Tomcat Web Application Container
After=network.target

[Service]
Type=forking

User=tomcat
Group=tomcat

Environment="JAVA_HOME=${JAVA_PATH}"
Environment="CATALINA_PID=${TOMCAT_DIR}/temp/tomcat.pid"
Environment="CATALINA_HOME=${TOMCAT_DIR}"
Environment="CATALINA_BASE=${TOMCAT_DIR}"
Environment="CATALINA_OPTS=-Xms512M -Xmx1024M -server -XX:+UseParallelGC"

ExecStart=${TOMCAT_DIR}/bin/startup.sh
ExecStop=${TOMCAT_DIR}/bin/shutdown.sh

RestartSec=10
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# 6. Enable and start Tomcat
systemctl daemon-reload
systemctl enable --now tomcat

# 7. Configure RHEL firewalld to allow port 8080
if systemctl is-active --quiet firewalld; then
    firewall-cmd --permanent --add-port=8080/tcp
    firewall-cmd --reload
fi
