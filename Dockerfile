
#----------
# install base image (ghcr.io/hirotnk1118/kanekolab-latex-base)
#----------
FROM ghcr.io/hirotnk1118/kanekolab-latex-base:26.3.0

ENV DEBIAN_FRONTEND=noninteractive
ENV DEBCONF_NOWARNINGS=yes
ENV PATH="/usr/local/texlive/bin:$PATH"
ENV LC_ALL=C

# Use Bash to detect failures in pipelines.
SHELL ["/bin/bash", "-o", "pipefail", "-c"]


#----------
# install TeX Live 2026
#----------
ARG TEXLIVE_VERSION=2026
ARG TEXLIVE_MIRROR="https://mirror.ctan.org/systems/texlive/tlnet"

RUN set -euxo pipefail; \
    \
    # Download and extract the TeX Live installer
    mkdir -p /tmp/install-tl-unx; \
    curl -fsSL \
    --retry 3 \
    --retry-delay 5 \
    --connect-timeout 30 \
    -o /tmp/install-tl-unx.tar.gz \
    "${TEXLIVE_MIRROR}/install-tl-unx.tar.gz"; \
    tar -xzf /tmp/install-tl-unx.tar.gz \
    -C /tmp/install-tl-unx \
    --strip-components=1; \
    \
    # Create the installation profile
    printf '%s\n' \
    'selected_scheme scheme-basic' \
    'tlpdbopt_install_docfiles 0' \
    'tlpdbopt_install_srcfiles 0' \
    > /tmp/install-tl-unx/texlive.profile; \
    \
    # Install TeX Live
    /tmp/install-tl-unx/install-tl \
    --repository "${TEXLIVE_MIRROR}" \
    -profile /tmp/install-tl-unx/texlive.profile; \
    \
    # Remove temporary installation files
    rm -rf \
    /tmp/install-tl-unx \
    /tmp/install-tl-unx.tar.gz; \
    \
    # Create a symbolic link to the TeX Live binaries
    ln -sfn \
    "/usr/local/texlive/${TEXLIVE_VERSION}/bin/$(uname -m)-linux" \
    /usr/local/texlive/bin; \
    \
    # Remove any remaining documentation and source files
    rm -rf \
    "/usr/local/texlive/${TEXLIVE_VERSION}/texmf-dist/doc" \
    "/usr/local/texlive/${TEXLIVE_VERSION}/texmf-dist/source"


#----------
# install additional TeX Live packages
#----------
RUN set -euxo pipefail; \
    \
    # Configure the TeX Live package manager
    tlmgr option repository "${TEXLIVE_MIRROR}"; \
    tlmgr option docfiles 0; \
    tlmgr option srcfiles 0; \
    \
    # Install additional packages
    tlmgr install \
    collection-bibtexextra \
    collection-latexextra \
    collection-latexrecommended \
    collection-luatex \
    collection-langjapanese \
    collection-mathscience \
    collection-pictures \
    latexmk \
    latexdiff \
    stix2-otf \
    latexindent; \
    \
    # Remove any remaining documentation and source files
    rm -rf \
    "/usr/local/texlive/${TEXLIVE_VERSION}/texmf-dist/doc" \
    "/usr/local/texlive/${TEXLIVE_VERSION}/texmf-dist/source"; \
    \
    # Update the TeX filename database
    mktexlsr


#----------
# create user and working directory
#----------
RUN set -euxo pipefail; \
    useradd -m -s /bin/bash latex; \
    mkdir -p /workdir; \
    chown latex:latex /workdir

USER latex
WORKDIR /workdir


#----------
# generate LuaTeX font database
#----------
RUN TERM=dumb luaotfload-tool --update --force
