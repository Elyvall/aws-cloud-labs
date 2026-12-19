#!/bin/bash
# Replace WEB with BACKEND when provisioning S8-Backend
mkdir -p /opt/s8-www
printf 'AWS Lab S8 - WEB\n' > /opt/s8-www/index.html
nohup /usr/bin/python3 -m http.server 80 \
  --bind 0.0.0.0 --directory /opt/s8-www \
  > /var/log/s8-http.log 2>&1 </dev/null &
