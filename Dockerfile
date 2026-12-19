FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends fortune-mod fortunes-min cowsay netcat-openbsd && \
    rm -rf /var/lib/apt/lists/*

ENV PATH="/usr/games:${PATH}"

WORKDIR /app
COPY wisecow.sh .
RUN chmod +x wisecow.sh && \
    useradd -r -u 10001 wisecow && \
    chown -R wisecow /app

USER 10001
EXPOSE 4499
CMD ["./wisecow.sh"]
