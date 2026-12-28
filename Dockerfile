# syntax=docker/dockerfile:1

# Grocy on the LinuxServer.io Alpine/nginx base image. Based on
# linuxserver/docker-grocy, which LinuxServer.io deprecated on 2026-12-19.
# The base image is still maintained by LinuxServer.io.
FROM ghcr.io/linuxserver/baseimage-alpine-nginx:3.24@sha256:3e4a9123bea99c58641b7222df64b487bc8863dfdae60e432235a1af8186569d

ARG BUILD_DATE
ARG VERSION
# Grocy release tag, e.g. v4.8.1. The workflow always passes it.
ARG GROCY_RELEASE
LABEL build_version="istefy92/docker-grocy version:- ${VERSION} Build-date:- ${BUILD_DATE}"
LABEL org.opencontainers.image.source="https://github.com/istefy92/docker-grocy"
LABEL org.opencontainers.image.description="Grocy on the LinuxServer.io Alpine/nginx base image (continuation of the deprecated linuxserver/docker-grocy)"
LABEL org.opencontainers.image.licenses="GPL-3.0-only"

RUN \
  echo "**** install build packages ****" && \
  apk add --no-cache --virtual=build-dependencies \
    git \
    yarn && \
  echo "**** install runtime packages ****" && \
  apk add --no-cache \
    php85-gd \
    php85-intl \
    php85-ldap \
    php85-pdo \
    php85-pdo_sqlite \
    php85-tokenizer && \
  echo "**** configure php-fpm to pass env vars ****" && \
  sed -E -i 's/^;?clear_env ?=.*$/clear_env = no/g' /etc/php85/php-fpm.d/www.conf && \
  grep -qxF 'clear_env = no' /etc/php85/php-fpm.d/www.conf || echo 'clear_env = no' >> /etc/php85/php-fpm.d/www.conf && \
  echo "**** install grocy ****" && \
  test -n "${GROCY_RELEASE}" && \
  mkdir -p /app/www && \
  curl -fo \
    /tmp/grocy.tar.gz -L \
    "https://github.com/grocy/grocy/archive/${GROCY_RELEASE}.tar.gz" && \
  tar xf \
    /tmp/grocy.tar.gz -C \
    /app/www/ --strip-components=1 && \
  cp -R /app/www/data/plugins \
    /defaults/plugins && \
  echo "**** install composer packages ****" && \
  composer install -d /app/www --no-dev && \
  echo "**** install yarn packages ****" && \
  cd /app/www && \
  yarn --production && \
  yarn cache clean && \
  printf "Dinth/docker-grocy version: ${VERSION}\nBuild-date: ${BUILD_DATE}" > /build_version && \
  echo "**** cleanup ****" && \
  apk del --purge \
    build-dependencies && \
  rm -rf \
    /tmp/* \
    $HOME/.cache \
    $HOME/.composer

# copy local files
COPY root/ /

# ports and volumes
EXPOSE 80 443
VOLUME /config
