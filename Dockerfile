# Stage 1: Download and extract Typst
FROM alpine:latest AS downloader
RUN apk add --no-cache curl xz
RUN curl -L https://github.com/typst/typst/releases/latest/download/typst-x86_64-unknown-linux-musl.tar.xz -o typst.tar.xz && \
    tar -xvf typst.tar.xz && \
    mv typst-x86_64-unknown-linux-musl/typst /usr/local/bin/typst

# Stage 2: Inject into n8n
FROM n8nio/n8n:latest
USER root
COPY --from=downloader /usr/local/bin/typst /usr/local/bin/typst
RUN chmod +x /usr/local/bin/typst
USER node
