FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY storage.proto .
RUN python -m grpc_tools.protoc -I. --python_out=. --grpc_python_out=. storage.proto

COPY storage_server.py .

RUN groupadd -g 10001 appgroup && \
    useradd -u 10001 -g appgroup -m -s /sbin/nologin appuser && \
    mkdir -p /data && \
    chown -R 10001:10001 /app /data

USER 10001

ENV PYTHONUNBUFFERED=1

EXPOSE 50052

ENTRYPOINT ["python", "-u", "storage_server.py"]
