#!/bin/bash
set -e
dnf install -y httpd
systemctl enable --now httpd

cat > /var/www/html/index.html <<'HTML'
<!DOCTYPE html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <title>Lab AWS CLF-C02</title>
</head>
<body>
  <h1>Lab AWS - Serveur EC2 operationnel</h1>
  <p>Amazon Linux 2023 + Apache - Session Compute</p>
</body>
</html>
HTML
