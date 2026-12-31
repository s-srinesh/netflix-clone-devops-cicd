FROM nginx:alpine

# Dedicated Nginx reverse proxy image: routes / -> frontend:80 and /api/ -> backend:8000
COPY deploy/nginx/nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
