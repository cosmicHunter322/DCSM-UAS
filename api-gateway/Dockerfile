FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY storage.proto .
RUN mkdir -p proto && \
    python -m grpc_tools.protoc -I. --python_out=./proto --grpc_python_out=./proto storage.proto

COPY app.py app_mtls.py security.py storage_manager.py ./
COPY templates ./templates

RUN groupadd -g 10001 appgroup && \
    useradd -u 10001 -g appgroup -m -s /sbin/nologin appuser && \
    mkdir -p /tmp/gateway-data && \
    chown -R 10001:10001 /app /tmp/gateway-data

USER 10001

ENV PYTHONUNBUFFERED=1
ENV GATEWAY_DATA_DIR=/tmp/gateway-data

EXPOSE 5000

CMD ["python", "-u", "app_mtls.py"]
