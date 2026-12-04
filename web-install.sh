#!/bin/bash
set -e

# --- Configuration Variables ---
TOMCAT_MAJOR=10
TOMCAT_VERSION="10.1.62"
TOMCAT_USER="tomcat"
INSTALL_DIR="/opt/tomcat"
JAVA_PKG="java-17-openjdk-devel"

echo "1. Installing OpenJDK and required utilities..."
dnf install -y ${JAVA_PKG} wget tar

echo "2. Creating dedicated '${TOMCAT_USER}' user..."
if ! id "${TOMCAT_USER}" &>/dev/null; then
    useradd -r -m -U -d ${INSTALL_DIR} -s /bin/false ${TOMCAT_USER}
fi

echo "3. Downloading and extracting Apache Tomcat ${TOMCAT_VERSION}..."
cd /tmp
wget -q "https://dlcdn.apache.org/tomcat/tomcat-10/v10.1.62/apache-tomcat-10.1.62.tar.gz"
tar -xzf "https://dlcdn.apache.org/tomcat/tomcat-10/v10.1.62/apache-tomcat-10.1.62.tar.gz" -C ${INSTALL_DIR} --strip-components=1
rm -f "apache-tomcat-10.1.62.tar.gz"

echo "4. Setting directory permissions..."
chown -R ${TOMCAT_USER}:${TOMCAT_USER} ${INSTALL_DIR}
chmod +x ${INSTALL_DIR}/bin/*.sh

echo "5. Creating systemd service file..."
JAVA_HOME_PATH=$(dirname $(dirname $(readlink -f $(which java))))

cat <<EOF > /etc/systemd/system/tomcat.service
[Unit]
Description=Apache Tomcat Web Application Container
After=network.target

[Service]
Type=forking

User=${TOMCAT_USER}
Group=${TOMCAT_USER}

Environment="JAVA_HOME=${JAVA_HOME_PATH}"
Environment="CATALINA_PID=${INSTALL_DIR}/temp/tomcat.pid"
Environment="CATALINA_HOME=${INSTALL_DIR}"
Environment="CATALINA_BASE=${INSTALL_DIR}"
Environment="CATALINA_OPTS=-Xms512M -Xmx1024M -server -XX:+UseParallelGC"
Environment="JAVA_OPTS=-Djava.awt.headless=true -Djava.security.egd=file:/dev/./urandom"

ExecStart=${INSTALL_DIR}/bin/startup.sh
ExecStop=${INSTALL_DIR}/bin/shutdown.sh

RestartSec=10
Restart=always

[Install]
WantedBy=multi-user.target
EOF

echo "6. Starting and enabling Tomcat service..."
systemctl daemon-reload
systemctl enable --now tomcat

echo "7. Configuring firewall (Port 8080)..."
if systemctl is-active --quiet firewalld; then
    firewall-cmd --zone=public --add-port=8080/tcp --permanent
    firewall-cmd --reload
fi

echo "----------------------------------------------------"
echo "Tomcat ${TOMCAT_VERSION} installation complete!"
echo "Access it at: http://$(hostname -I | awk '{print $1}'):8080"
echo "----------------------------------------------------"
