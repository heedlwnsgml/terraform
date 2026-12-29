FROM public.ecr.aws/docker/library/python:3.12-alpine
ARG RELEASE=local
ENV RELEASE=$RELEASE PYTHONDONTWRITEBYTECODE=1
WORKDIR /app
COPY server.py .
USER 10001:10001
EXPOSE 8080
CMD ["python", "-u", "server.py"]
