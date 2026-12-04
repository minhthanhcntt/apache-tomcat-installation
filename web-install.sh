#!/bin/bash
set -e

# Variables
TOMCAT_VERSION="10.1.34"
TOMCAT_MAJOR=$(echo $TOMCAT_VERSION | cut -d. -f1)
INSTALL_DIR="/opt/tomcat"
TOMCAT_USER="tomcat"

echo "--- 1. Installing OpenJDK 17 and utilities ---"
dnf install -y java-17-openjdk-devel wget tar

echo "--- 2. Creating dedicated tomcat user ---"
if ! id "$TOMCAT_USER" &>/dev/null; then
    useradd -r -m -U -d "$INSTALL_DIR" -s /bin/false "$TOMCAT_USER"
fi

echo "--- 3. Downloading and extracting Apache Tomcat $TOMCAT_VERSION ---"
cd /tmp
wget -q "https://apache.org{TOMCAT_MAJOR}/v${TOMCAT_VERSION}/bin/apache-tomcat-${TOMCAT_VERSION}.tar.gz"
tar -xzf "apache-tomcat-${TOMCAT_VERSION}.tar.gz" -C "$INSTALL_DIR" --strip-components=1
rm -f "apache-tomcat-${TOMCAT_VERSION}.tar.gz"

echo "--- 4. Setting permissions ---"
chown -R "$TOMCAT_USER":"$TOMCAT_USER" "$INSTALL_DIR"
chmod +x "$INSTALL_DIR"/bin/*.sh

echo "--- 5. Creating systemd service ---"
JAVA_PATH=$(dirname $(dirname $(readlink -f $(which java))))

cat <<EOF > /etc/systemd/system/tomcat.service
[Unit]
Description=Apache Tomcat Web Application Container
After=network.target

[Service]
Type=forking

User=$TOMCAT_USER
Group=$TOMCAT_USER

Environment="JAVA_HOME=$JAVA_PATH"
Environment="CATALINA_PID=$INSTALL_DIR/temp/tomcat.pid"
Environment="CATALINA_HOME=$INSTALL_DIR"
Environment="CATALINA_BASE=$INSTALL_DIR"
Environment="CATALINA_OPTS=-Xms512M -Xmx1024M -server -XX:+UseParallelGC"
Environment="JAVA_OPTS=-Djava.awt.headless=true -Djava.security.egd=file:/dev/./urandom"

ExecStart=$INSTALL_DIR/bin/startup.sh
ExecStop=$INSTALL_DIR/bin/shutdown.sh

RestartSec=10
Restart=always

[Install]
WantedBy=multi-user.target
EOF

echo "--- 6. Starting and enabling Tomcat service ---"
systemctl daemon-reload
systemctl enable --now tomcat

echo "--- 7. Configuring firewall for port 8080 ---"
if systemctl is-active --quiet firewalld; then
    firewall-cmd --permanent --add-port=8080/tcp
    firewall-cmd --reload
fi

echo "--- Installation Complete ---"
systemctl status tomcat --no-pager

