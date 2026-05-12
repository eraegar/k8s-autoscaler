FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV PORT=8080

WORKDIR /app
COPY server.py /app/server.py

RUN useradd --system --uid 10001 appuser
USER 10001

EXPOSE 8080
CMD ["python", "/app/server.py"]
