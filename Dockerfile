FROM golang:1.23-alpine AS build

ARG LIBGIT2_VERSION=1.5.2

RUN apk add --no-cache \
        build-base \
        cmake \
        curl \
        pkgconf \
        python3

# git2go v34 requires libgit2 1.5. Network operations go through the git CLI,
# so libgit2 is built static without HTTPS/SSH support.
RUN curl -fsSL https://github.com/libgit2/libgit2/archive/refs/tags/v${LIBGIT2_VERSION}.tar.gz | tar -xz -C /tmp \
 && cmake -S /tmp/libgit2-${LIBGIT2_VERSION} -B /tmp/libgit2-build \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/usr/local \
        -DBUILD_SHARED_LIBS=OFF \
        -DBUILD_TESTS=OFF \
        -DBUILD_CLI=OFF \
        -DUSE_HTTPS=OFF \
        -DUSE_SSH=OFF \
        -DUSE_BUNDLED_ZLIB=ON \
        -DREGEX_BACKEND=builtin \
 && cmake --build /tmp/libgit2-build -j"$(nproc)" \
 && cmake --install /tmp/libgit2-build \
 && rm -rf /tmp/libgit2-*

WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=1 go build -tags static,system_libgit2 -ldflags '-s -w -extldflags "-static"' -o /gitsplit .

# ==================================================

FROM alpine:3.20

RUN apk add --no-cache \
        git \
        openssh-client \
        ca-certificates \
 && git config --system --add safe.directory '*'

COPY --from=build /gitsplit /bin/gitsplit

WORKDIR /srv
CMD ["gitsplit"]
