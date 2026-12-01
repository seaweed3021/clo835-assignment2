FROM python:3.13-slim
WORKDIR /app
COPY apps/python/app.py .
EXPOSE 8080
CMD ["python", "-u", "app.py"]
