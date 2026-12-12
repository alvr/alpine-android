ARG JDK_VERSION

FROM ghcr.io/bell-sw/liberica-runtime-container:jdk-${JDK_VERSION}-glibc
LABEL maintainer="Álvaro Salcedo García <alvaro@alvr.dev>"

ARG CMDLINE_VERSION
ARG SDK_TOOLS_VERSION
ARG CMDLINE_VERSION_ARM64=21.0
ARG SDK_TOOLS_VERSION_ARM64=15641748
ARG TARGETARCH

ENV ANDROID_SDK_ROOT="/opt/sdk"
ENV ANDROID_HOME=${ANDROID_SDK_ROOT}
ENV PATH=$PATH:${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT}/platform-tools:${ANDROID_SDK_ROOT}/extras/google/instantapps
ENV GIT_LFS_VERSION=3.8.1

# Base packages
RUN apk add --no-cache \
    bash \
    coreutils \
    curl \
    libgcc \
    git \
    openssh-client \
    tar \
    unzip \
    wget

# Install Git LFS
RUN set -eux; \
    wget -qO- \
      "https://github.com/git-lfs/git-lfs/releases/download/v${GIT_LFS_VERSION}/git-lfs-linux-amd64-v${GIT_LFS_VERSION}.tar.gz" \
    | tar -xz -C /tmp; \
    install -m755 \
      "/tmp/git-lfs-${GIT_LFS_VERSION}/git-lfs" \
      /usr/local/bin/git-lfs; \
    rm -rf "/tmp/git-lfs-${GIT_LFS_VERSION}"

# Install Android command line tools and platform-tools
# cmdline-tools 22.0+ ship a prebuilt `android` binary (sdkmanager forwards to it) that Google
# only publishes for linux/x86_64, so linux/arm64 falls back to the last script-only release.
RUN --mount=type=cache,target=/root/.android \
    set -eux; \
    if [ "${TARGETARCH:-amd64}" = "arm64" ]; then \
      CMDLINE_VERSION="${CMDLINE_VERSION_ARM64}"; \
      SDK_TOOLS_VERSION="${SDK_TOOLS_VERSION_ARM64}"; \
    fi; \
    mkdir -p "${ANDROID_SDK_ROOT}/cmdline-tools"; \
    wget -qO /tmp/cmdline-tools.zip \
      "https://dl.google.com/android/repository/commandlinetools-linux-${SDK_TOOLS_VERSION}_latest.zip"; \
    unzip -q /tmp/cmdline-tools.zip -d "${ANDROID_SDK_ROOT}/cmdline-tools"; \
    mv \
      "${ANDROID_SDK_ROOT}/cmdline-tools/cmdline-tools" \
      "${ANDROID_SDK_ROOT}/cmdline-tools/${CMDLINE_VERSION}"; \
    ln -s "${CMDLINE_VERSION}" "${ANDROID_SDK_ROOT}/cmdline-tools/latest"; \
    rm /tmp/cmdline-tools.zip; \
    mkdir -p /root/.android; \
    touch /root/.android/repositories.cfg; \
    yes | sdkmanager --sdk_root="${ANDROID_SDK_ROOT}" --licenses; \
    sdkmanager --sdk_root="${ANDROID_SDK_ROOT}" \
      "platform-tools" \
      "extras;google;instantapps"

COPY ./extras /bin

WORKDIR /home/android

CMD ["/bin/bash"]
