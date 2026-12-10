#!/usr/bin/env bash
set -euo pipefail
git diff --exit-code --stat -- public/main.css
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Debian Trixie slim, linux/amd64 manifest; matches the railway/trixie build runner.
base=docker.io/library/debian@sha256:ab3b3c8c5159eebfca4376430132d53c4d425f869c765ecbe47177a030da575d
install -Dm755 "$1" "$work/root/app/fulla_fyi"
install -Dm644 /etc/ssl/certs/ca-certificates.crt "$work/root/etc/ssl/certs/ca-certificates.crt"
# The telemetry exporter links native TLS even when remote export is disabled.
for lib in libssl.so.3 libcrypto.so.3; do
	install -Dm644 "/usr/lib/x86_64-linux-gnu/$lib" "$work/root/usr/lib/x86_64-linux-gnu/$lib"
done
find "$work/root" -type d -exec chmod 755 {} +
tar --owner=0 --group=0 -C "$work/root" -cf "$work/layer.tar" app etc usr
crane mutate "$base" --append "$work/layer.tar" --entrypoint /app/fulla_fyi \
	--workdir /app --user 65534:65534 \
	--label "org.opencontainers.image.revision=$(git rev-parse HEAD)" --tag "$2"
