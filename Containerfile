FROM docker.io/continuumio/anaconda3:latest

RUN apt-get update && \
    apt-get install -y --no-install-recommends curl git ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Qt 6 / PySide6 GUI + multimedia testing (headless), plus ffmpeg for yt-dlp
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        ffmpeg \
        libgl1 libegl1 libfontconfig1 libdbus-1-3 \
        libxkbcommon0 libxkbcommon-x11-0 \
        libxcb-cursor0 libxcb-icccm4 libxcb-image0 libxcb-keysyms1 \
        libxcb-randr0 libxcb-render-util0 libxcb-shape0 libxcb-xinerama0 libxcb-xkb1 \
        libasound2 libpulse0 \
        xvfb xauth fonts-dejavu-core && \
    rm -rf /var/lib/apt/lists/*
ENV QT_QPA_PLATFORM=offscreen

# Flutter + Android toolchain (JDK for Gradle; unzip/xz/zip/file are Flutter prerequisites)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        default-jdk-headless unzip xz-utils zip file && \
    rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash dev && \
    mkdir -p /opt/android-sdk /opt/flutter && \
    chown dev:dev /opt/android-sdk /opt/flutter
USER dev
WORKDIR /workspace

RUN curl -fsSL https://claude.ai/install.sh | bash
ENV PATH="/home/dev/.local/bin:/opt/conda/bin:${PATH}"

# Android SDK (bump versions to match what the Flutter release below expects)
ARG ANDROID_CMDLINE_TOOLS=16111833
ARG ANDROID_PLATFORM=36
ARG ANDROID_BUILD_TOOLS=36.1.0
ARG ANDROID_NDK=28.2.13676358
ENV ANDROID_HOME=/opt/android-sdk
ENV PATH="${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${PATH}"
RUN curl -fsSL -o /tmp/cmdline-tools.zip \
        "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMDLINE_TOOLS}_latest.zip" && \
    unzip -q /tmp/cmdline-tools.zip -d /tmp/cmdline-tools && \
    mkdir -p "$ANDROID_HOME/cmdline-tools" && \
    mv /tmp/cmdline-tools/cmdline-tools "$ANDROID_HOME/cmdline-tools/latest" && \
    rm -rf /tmp/cmdline-tools /tmp/cmdline-tools.zip && \
    yes | sdkmanager --licenses >/dev/null && \
    sdkmanager --install platform-tools \
        "platforms;android-${ANDROID_PLATFORM}" \
        "build-tools;${ANDROID_BUILD_TOOLS}" \
        "ndk;${ANDROID_NDK}"

# Flutter SDK. Gradle and pub caches live under ~/.mobile-cache, which
# run_container mounts as a shared volume so downloads survive --rm.
ARG FLUTTER_VERSION=3.47.9
ENV GRADLE_USER_HOME=/home/dev/.mobile-cache/gradle \
    PUB_CACHE=/home/dev/.mobile-cache/pub
ENV PATH="/opt/flutter/bin:${PUB_CACHE}/bin:${PATH}"
RUN curl -fsSL \
        "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
        | tar -xJ -C /opt && \
    flutter config --no-analytics --android-sdk "$ANDROID_HOME" && \
    dart --disable-analytics && \
    flutter precache --android

# Warm-up: build a throwaway app so Gradle, AGP and Flutter's Android
# artifacts are already in the image (and seed the cache volume).
RUN cd /tmp && flutter create --platforms=android warmup && \
    cd warmup && flutter build apk --debug && \
    cd /tmp && rm -rf warmup && \
    (flutter doctor || true)

CMD ["bash"]
