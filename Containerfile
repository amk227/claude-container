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

RUN useradd -m -s /bin/bash dev
USER dev
WORKDIR /workspace

RUN curl -fsSL https://claude.ai/install.sh | bash
ENV PATH="/home/dev/.local/bin:/opt/conda/bin:${PATH}"

CMD ["bash"]
