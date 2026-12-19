# arauto em container, para a rede Docker isolada `ia_local`.
#
# O binário `claude` NÃO vem da internet: o publicar.sh copia o do servidor (o
# nativo da extensão do VS Code) para o contexto do build. Assim o container roda
# exatamente a versão já testada ali.
FROM python:3.12-slim-bookworm

RUN apt-get update \
 && apt-get install -y --no-install-recommends ffmpeg ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# Usuário sem privilégio; /data guarda só o progresso.json (médias de tempo).
RUN useradd --uid 10001 --user-group --home-dir /home/arauto --shell /usr/sbin/nologin arauto \
 && mkdir -p /app /data /home/arauto \
 && chown arauto:arauto /data /home/arauto

COPY --chmod=755 claude /usr/local/bin/claude
COPY --chmod=644 arauto.py /app/arauto.py

ENV PYTHONUNBUFFERED=1 \
    HOME=/home/arauto \
    ARAUTO_ADDR=0.0.0.0:8765 \
    ARAUTO_MEDIAS=/data/progresso.json \
    DISABLE_AUTOUPDATER=1 \
    CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1

USER arauto
WORKDIR /home/arauto
# Sem EXPOSE de propósito: a porta só existe dentro da rede ia_local.
CMD ["python3", "/app/arauto.py"]
