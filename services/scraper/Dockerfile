FROM python:3.12-slim

ARG SCRAPER_ENABLE_BROWSER=true

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    SCRAPER_ENABLE_BROWSER=${SCRAPER_ENABLE_BROWSER}

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt \
    && if [ "$SCRAPER_ENABLE_BROWSER" = "true" ]; then \
         apt-get update \
         && apt-get install -y --no-install-recommends libatomic1 \
         && rm -rf /var/lib/apt/lists/* \
         && scrapling install \
         && python -m patchright install chromium; \
       fi

COPY app.py .

EXPOSE 8001

CMD ["uvicorn", "app:app", "--host", "0.0.0.0", "--port", "8001"]
