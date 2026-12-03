#!/bin/bash
set -e

# 1. Update system and install Apache HTTP Server and Java
dnf update -y
dnf install -y httpd java-17-openjdk-devel wget tar

# Enable and start Apache
systemctl enable httpd
systemctl start httpd

# 2. Install Apache Tomcat 10
TOMCAT_VERSION="10.1.34"
useradd -m -U -d /opt/tomcat -s /bin/false tomcat

wget https://apache.org{TOMCAT_VERSION}/bin/apache-tomcat-${TOMCAT_VERSION}.tar.gz -P /tmp
tar -xzf /tmp/apache-tomcat-${TOMCAT_VERSION}.tar.gz -C /opt/tomcat --strip-components=1
chown -R tomcat: /opt/tomcat
chmod +x /opt/tomcat/bin/*.sh

# 3. Create a systemd service for Tomcat
cat <<EOF > /etc/systemd/system/tomcat.service
[Unit]
Description=Apache Tomcat Web Application Container
After=network.target

[Service]
Type=forking
User=tomcat
Group=tomcat

Environment="JAVA_HOME=/usr/lib/jvm/jre"
Environment="CATALINA_PID=/opt/tomcat/temp/tomcat.pid"
Environment="CATALINA_HOME=/opt/tomcat"
Environment="CATALINA_BASE=/opt/tomcat"

ExecStart=/opt/tomcat/bin/startup.sh
ExecStop=/opt/tomcat/bin/shutdown.sh

[Install]
WantedBy=multi-user.target
EOF

# Reload systemd, enable and start Tomcat
systemctl daemon-reload
systemctl enable tomcat
systemctl start tomcat

# 4. Configure Firewalld (if active)
if systemctl is-active --quiet firewalld; then
    firewall-cmd --permanent --add-service=http
    firewall-cmd --permanent --add-port=8080/tcp
    firewall-cmd --reload
fi
