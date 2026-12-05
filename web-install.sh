#!/bin/bash
set -e

# Variables
TOMCAT_MAJOR=10
TOMCAT_VERSION=10.1.62
TOMCAT_USER=tomcat
INSTALL_DIR=/opt/tomcat

export TOMCAT_MAJOR=10
export TOMCAT_VERSION=10.1.62

# 1. Update system and install OpenJDK 17 & utilities
dnf update -y
dnf install -y java-17-openjdk-headless wget tar

# 2. Create dedicated Tomcat system user
if ! id -u "$TOMCAT_USER" >/dev/null 2>&1; then
    useradd -r -m -U -d "$INSTALL_DIR" -s /bin/false "$TOMCAT_USER"
fi

# 3. Download and extract Apache Tomcat
cd /tmp
wget "https://dlcdn.apache.org/tomcat/tomcat-${TOMCAT_MAJOR}/v${TOMCAT_VERSION}/bin/apache-tomcat-${TOMCAT_VERSION}.tar.gz"
tar -xzf "apache-tomcat-${TOMCAT_VERSION}.tar.gz" -C "$INSTALL_DIR" --strip-components=1
rm -f "apache-tomcat-${TOMCAT_VERSION}.tar.gz"

# 4. Set permissions
chown -R "${TOMCAT_USER}:${TOMCAT_USER}" "$INSTALL_DIR"
chmod +x "${INSTALL_DIR}/bin/"*.sh

# 5. Create systemd service file
cat <<EOF > /etc/systemd/system/tomcat.service
[Unit]
Description=Apache Tomcat Web Application Container
After=network.target

[Service]
Type=forking
User=${TOMCAT_USER}
Group=${TOMCAT_USER}

Environment="JAVA_HOME=/usr/lib/jvm/jre"
Environment="CATALINA_PID=${INSTALL_DIR}/temp/tomcat.pid"
Environment="CATALINA_HOME=${INSTALL_DIR}"
Environment="CATALINA_BASE=${INSTALL_DIR}"

ExecStart=${INSTALL_DIR}/bin/startup.sh
ExecStop=${INSTALL_DIR}/bin/shutdown.sh

RestartSec=10
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# 6. Enable and start Tomcat
systemctl daemon-reload
systemctl enable --now tomcat

# 7. Configure RHEL 9 local firewall (if active)
if systemctl is-active --quiet firewalld; then
    firewall-cmd --zone=public --add-port=8080/tcp --permanent
    firewall-cmd --reload
fi

