FROM nginx:1.27-alpine
COPY live/ /usr/share/nginx/html/
EXPOSE  80

