FROM public.ecr.aws/docker/library/python:3.13-slim

# Lets a normal web server run on Lambda. It does nothing on Azure or your laptop.
COPY --from=public.ecr.aws/awsguru/aws-lambda-adapter:1.1.0 /lambda-adapter /opt/extensions/lambda-adapter
ENV PORT=8080 AWS_LWA_PORT=8080 AWS_LWA_READINESS_CHECK_PATH=/health PYTHONUNBUFFERED=1

WORKDIR /app
COPY server.py .
USER 10001
EXPOSE 8080
CMD ["python", "server.py"]
