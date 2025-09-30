#!/bin/bash
set -e

export IP=$(hostname -I | cut -d ' ' -f 1 | xargs)


curl --location --request POST "http://${IP}:8001/services" \
--form 'port="80"' \
--form 'name="frontend"' \
--form 'host="frontend"'

curl --location --request POST "http://${IP}:8001/services/frontend/routes" \
--form 'paths[]="/"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="socket"' \
--form 'host="socket_management"'

curl --location --request POST "http://${IP}:8001/services/socket/routes" \
--form 'paths[]="/api/v2/socket"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services/socket/routes" \
--form 'paths[]="/ws"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="user_authentication"' \
--form 'host="user_authentication"'

curl --location --request POST "http://${IP}:8001/services/user_authentication/routes" \
--form 'paths[]="/api/v2/auth"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="user_management"' \
--form 'host="user_management"'

curl --location --request POST "http://${IP}:8001/services/user_management/routes" \
--form 'paths[]="/api/v2/user"' \
--form 'strip_path="false"'


curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="notification_management"' \
--form 'host="notification_management"'

curl --location --request POST "http://${IP}:8001/services/notification_management/routes" \
--form 'paths[]="/api/v2/notification"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="alert_management"' \
--form "host=alert_management"

curl --location --request POST "http://${IP}:8001/services/alert_management/routes" \
--form 'paths[]="/api/v2/alert"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="3000"' \
--form 'name="static_server"' \
--form 'host="static_server"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8750"' \
--form 'name="host"' \
--form "host=${IP}"

curl --location --request POST "http://${IP}:8001/services/host/routes" \
--form 'paths[]="/api/v2/host"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services/static_server/routes" \
--form 'paths[]="/static_server"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services/static_server/plugins" \
--data "name=cors"  \
--data "config.origins=*" \
--data "config.methods=GET" \
--data "config.methods=POST" \
--data "config.headers=*" \
--data "config.max_age=3600" \
--data "config.preflight_continue=false"

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="service_management"' \
--form 'host="service_management"'

curl --location --request POST "http://${IP}:8001/services/service_management/routes" \
--form 'paths[]="/api/v2/service"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="device_management"' \
--form 'host="device_management"'

curl --location --request POST "http://${IP}:8001/services/device_management/routes" \
--form 'paths[]="/api/v2/device"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="schedule_management"' \
--form 'host="schedule_management"'

curl --location --request POST "http://${IP}:8001/services/schedule_management/routes" \
--form 'paths[]="/api/v2/schedule"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="widget_management"' \
--form 'host="widget_management"'

curl --location --request POST "http://${IP}:8001/services/widget_management/routes" \
--form 'paths[]="/api/v2/widget"' \
--form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="map_management"' \
--form 'host="map_management"'

curl --location --request POST "http://${IP}:8001/services/map_management/routes" \
--form 'paths[]="/api/v2/map"' \
--form 'strip_path="false"'


curl --location --request POST "http://${IP}:8001/services" \
--form 'port="8000"' \
--form 'name="logs_management"' \
--form 'host="logs_management"'

curl --location --request POST "http://${IP}:8001/services/logs_management/routes" \
--form 'paths[]="/api/v2/logs"' \
--form 'strip_path="false"'


# curl --location --request POST 'http://127.0.0.1:8001/services' \
# --form 'port="8000"' \
# --form 'name="playback"' \
# --form 'host="playback"'

# curl --location --request POST 'http://127.0.0.1:8001/services/playback/routes' \
# --form 'paths[]="/api/v2/playback"' \
# --form 'strip_path="false"'

# curl --location --request POST 'http://127.0.0.1:8001/services' \
# --form 'port="80"' \
# --form 'name="player"' \
# --form 'host="player"'

# curl --location --request POST 'http://127.0.0.1:8001/services/player/routes' \
# --form 'paths[]="/api/v2/player"' \
# --form 'strip_path="false"'

curl --location --request POST "http://${IP}:8001/services" \
--form 'port="9090"' \
--form 'name="prometheus"' \
--form 'host="prometheus"'

curl --location --request POST "http://${IP}:8001/services/prometheus/routes" \
--form 'paths[]="/api/v1"' \
--form 'strip_path="false"'

DASHBOARD_CSP="default-src 'self' 'unsafe-inline' 'unsafe-eval' data: blob:; script-src 'self' 'unsafe-inline' 'unsafe-eval' https: http:; style-src 'self' 'unsafe-inline' https: http:; img-src 'self' data: blob: https: http:; font-src 'self' data: https: http:; connect-src 'self' https: http: ws: wss:; media-src 'self' data: blob: https: http:; object-src 'self'; child-src 'self' blob:; frame-src 'self' https: http:; worker-src 'self' blob:; frame-ancestors 'self'; form-action 'self'; base-uri 'self'"

curl -s -X POST http://${IP}:8001/plugins \
  -H "Content-Type: application/x-www-form-urlencoded" \
  --data-urlencode "name=response-transformer" \
  --data-urlencode "config.add.headers[]=Content-Security-Policy: ${DASHBOARD_CSP}" \
  --data-urlencode "config.add.headers[]=Strict-Transport-Security: max-age=31536000; includeSubDomains" \
  --data-urlencode "config.add.headers[]=X-Frame-Options: SAMEORIGIN" \
  --data-urlencode "config.add.headers[]=X-Content-Type-Options: nosniff" \
  --data-urlencode "config.add.headers[]=Referrer-Policy: strict-origin-when-cross-origin" \
  --data-urlencode "config.add.headers[]=Permissions-Policy: geolocation=(), microphone=(), camera=(*)"