# Python Alpine 기반 이미지
FROM public.ecr.aws/docker/library/python:3.12-alpine

# OS 패키지 보안 업데이트
RUN apk upgrade --no-cache

# Git Commit ID 전달
ARG RELEASE=local

# 환경변수 설정
ENV RELEASE=$RELEASE PYTHONDONTWRITEBYTECODE=1

# 작업 디렉터리 설정
WORKDIR /app

# 애플리케이션 복사
COPY server.py .

# 일반 사용자 권한으로 실행
USER 10001:10001

# 서비스 포트
EXPOSE 8080

# 애플리케이션 실행
CMD ["python", "-u", "server.py"]