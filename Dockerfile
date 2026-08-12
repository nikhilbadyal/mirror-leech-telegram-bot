FROM anasty17/mltb:latest

# Set working directory early so subsequent instructions run in a consistent location
WORKDIR /usr/src/app

# Create symlink /app -> /usr/src/app so hardcoded /app paths in Python code (e.g. Pyrogram workdir and DOWNLOAD_DIR) resolve cleanly
RUN ln -s /usr/src/app /app

# Symlink default rclone config location /root/.config/rclone/rclone.conf to /usr/src/app/rclone.conf for automatic CLI resolution
RUN mkdir -p /root/.config/rclone && ln -s /usr/src/app/rclone.conf /root/.config/rclone/rclone.conf

# Install OS dependencies before copying project files so apt installation layers remain cached across source code edits.
# Use BuildKit cache mounts to preserve downloaded apt packages across rebuilds.
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update \
    && apt-get install -y --no-install-recommends sshpass openssh-client \
    && rm -rf /var/lib/apt/lists/*

# Create virtual environment for isolated Python dependency management
RUN python3 -m venv /usr/src/app/mltbenv

# Copy requirements file before copying full source code to leverage Docker layer caching for Python packages
COPY requirements.txt .

# Install Python dependencies inside virtual environment using BuildKit pip cache mount for fast rebuilds
RUN --mount=type=cache,target=/root/.cache/pip \
    /usr/src/app/mltbenv/bin/pip install -r requirements.txt

# Copy remaining source code with 755 permissions set directly during copy to avoid an extra RUN chmod layer
COPY --chmod=755 . .

# Entry point command to start the application script
CMD ["bash", "start.sh"]
