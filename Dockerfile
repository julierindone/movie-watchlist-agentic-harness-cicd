# Merged image: movie-watchlist project (Node 24, vitest, Claude Code) + Module 4 infrastructure
# (Python, pytest, MCP servers, CI-run policy tests). The class original is kept in class-repo-Dockerfile.
FROM node:24-slim

WORKDIR /workspace

# Bind servers (e.g. the MCP inspector) to all interfaces by default, so
# Docker's port mapping can reach them without having to set HOST manually.
ENV HOST=0.0.0.0

# Python behavior + local-model caches (from the Module 4 class image).
# HF_HOME / SENTENCE_TRANSFORMERS_HOME live under /workspace so downloads persist when it is bind-mounted.
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    HF_HOME=/workspace/.cache/huggingface \
    SENTENCE_TRANSFORMERS_HOME=/workspace/.cache/sentence-transformers

# OS packages. The first group is the project's; the rest is the Module 4 class set:
#   build-essential / python3-dev: compile Python packages with C extensions
#   sqlite3: inspect the storage MCP server's SQLite DB
#   jq / unzip / less / tree: JSON and file inspection
#   iproute2 / net-tools / lsof / dnsutils: port and network diagnostics
#   make / gettext-base: Makefiles, envsubst
RUN apt-get update && apt-get install -y \
    curl \
    git \
    bash \
    ca-certificates \
    nano \
    procps \
    python3 \
    python3-pip \
    python-is-python3 \
    build-essential \
    python3-dev \
    sqlite3 \
    jq \
    unzip \
    less \
    tree \
    iproute2 \
    net-tools \
    lsof \
    dnsutils \
    make \
    gettext-base \
    && rm -rf /var/lib/apt/lists/*

# Python packages. requirements.txt covers both sets: the MCP servers (fastmcp, "mcp<2", sqlite-vec,
# chromadb, sentence-transformers) and the Module 4 test/CI tooling (pytest, pytest-json-report, PyYAML).
COPY requirements.txt .
RUN pip3 install --break-system-packages -r requirements.txt

# Fail the build now, not at runtime, if a critical package is broken.
RUN python3 -c "\
import fastmcp, mcp, aiosqlite, sqlite_vec, chromadb, sentence_transformers, sklearn, pydantic, httpx, rank_bm25, yaml, pytest; \
print('Python imports OK')"

# Claude Code is the primary agent harness; OpenCode is the course's supported alternative.
RUN npm install -g @anthropic-ai/claude-code opencode-ai

# Set up Claude Code configuration directory and copy settings template
RUN mkdir -p /root/.claude/skills
COPY skills/ /root/.claude/skills/

# Copy agents into Claude Code agents directory
RUN mkdir -p /root/.claude/agents
COPY agents/ /root/.claude/agents/

# Copy output styles
RUN mkdir -p /root/.claude/output-styles
COPY .claude/output-styles/ /root/.claude/output-styles/

# Claude Code configuration: default settings + status line
COPY settings.json /root/.claude/settings.json
COPY statusline.sh /root/.claude/statusline.sh
RUN chmod +x /root/.claude/statusline.sh

# Copy entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Student shell quality-of-life improvements
RUN echo 'export PS1="ai-course:\\w# "' >> /root/.bashrc && \
    echo 'alias ll="ls -alF"' >> /root/.bashrc && \
    echo 'alias la="ls -A"' >> /root/.bashrc && \
    echo 'alias l="ls -CF"' >> /root/.bashrc && \
    echo 'alias py="python3"' >> /root/.bashrc && \
    echo 'alias ports="lsof -i -P -n"' >> /root/.bashrc && \
    echo 'alias mcp-servers="find /workspace/mcp -maxdepth 3 -type f | sort"' >> /root/.bashrc

# Configure git
RUN git config --global user.name "Julie Rindone" && \
    git config --global user.email "julie.rindone@gmail.com" && \
    git config --global core.autocrlf input && \
    git config --global --add safe.directory /workspace

# Cache dirs for local embedding models (see ENV above)
RUN mkdir -p /workspace/.cache/huggingface /workspace/.cache/sentence-transformers

# Project dependencies, installed into the image's /workspace/node_modules. Run with
# -v movie-watchlist-node_modules:/workspace/node_modules to keep these Linux packages
# separate from the Windows node_modules on the host.
COPY package.json package-lock.json ./
RUN npm ci

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["/bin/bash"]
