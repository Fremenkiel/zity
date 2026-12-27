FROM ubuntu:24.04

ARG ZIG_VERSION=0.17.1

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl xz-utils \
    && rm -rf /var/lib/apt/lists/*

RUN case "$(dpkg --print-architecture)" in \
        amd64) arch=x86_64 ;; \
        arm64) arch=aarch64 ;; \
        *) echo 'Unsupported architecture' >&2; exit 1 ;; \
    esac \
    && curl -fsSL "https://ziglang.org/download/${ZIG_VERSION}/zig-${arch}-linux-${ZIG_VERSION}.tar.xz" -o /var/tmp/zig.tar.xz \
    && mkdir /opt/zig \
    && tar -xJf /var/tmp/zig.tar.xz -C /opt/zig --strip-components=1 \
    && rm /var/tmp/zig.tar.xz

ENV PATH="/opt/zig:${PATH}"
COPY test-linux.sh /usr/local/bin/test-linux
ENTRYPOINT ["bash", "/usr/local/bin/test-linux"]
