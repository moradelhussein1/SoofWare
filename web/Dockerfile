
FROM nginx/nginx-unprivileged:stable

WORKDIR /srv/soofware

# Copy Nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy dashboard files
COPY index.html /srv/soofware/web/index.html
COPY report.html /srv/soofware/web/report.html

# Copy CSS, JavaScript and assets
COPY css/ /srv/soofware/web/css/
COPY js/ /srv/soofware/web/js/
COPY assets/ /srv/soofware/web/assets/

# Web server port
EXPOSE 8080

# Start Nginx
CMD ["nginx", "-g", "daemon off;"]
