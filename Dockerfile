# Serves the prebuilt Flutter Web app. No secrets or keys are required.
FROM nginx:alpine

COPY deployment/nginx.conf /etc/nginx/conf.d/default.conf
COPY build/web /usr/share/nginx/html

EXPOSE 80
