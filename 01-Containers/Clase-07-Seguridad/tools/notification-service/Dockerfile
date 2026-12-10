FROM alpine:3.22
LABEL service="notification-service"
RUN apk add --no-cache postfix
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
