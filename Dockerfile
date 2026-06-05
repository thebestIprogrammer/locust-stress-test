# Locust + qo'shimcha kutubxonalar — reproducible (aniq versiyaga mixlangan) image.
# Base image `locust` foydalanuvchisi ostida ishlaydi va venv'ga rootsiz yozadi.
ARG LOCUST_VERSION=2.44.1
FROM locustio/locust:${LOCUST_VERSION}

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt

# Ssenariylar runtime'da /mnt/locust ga mount qilinadi (build ichiga kirmaydi).
