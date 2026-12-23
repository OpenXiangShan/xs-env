ARG BASE_IMAGE=ubuntu:24.04
FROM ${BASE_IMAGE}

ARG SLIM=false

RUN cd /bin && ln -sf bash sh
RUN echo 'Acquire::Retries "3";' > /etc/apt/apt.conf.d/80-retries

WORKDIR /tmp
COPY setup-tools.sh /tmp/setup-tools.sh
COPY scripts/install/utils.sh /tmp/scripts/install/utils.sh

# do not use bash /tmp/setup-tools.sh --target all,
# to split the whole installation into multiple layers,
# so that the cache can be reused for each layer

COPY scripts/install/base.sh /tmp/scripts/install/base.sh
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    bash /tmp/setup-tools.sh --target base

COPY scripts/install/llvm.sh /tmp/scripts/install/llvm.sh
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    bash /tmp/setup-tools.sh --target llvm
ENV PATH="/usr/local/llvm/bin:${PATH}"

COPY scripts/install/jdk.sh /tmp/scripts/install/jdk.sh
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    bash /tmp/setup-tools.sh --target jdk
ENV PATH="/opt/graalvm-jdk-21/bin:${PATH}"
ENV JAVA_HOME="/opt/graalvm-jdk-21"

COPY scripts/install/mill.sh /tmp/scripts/install/mill.sh
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    bash /tmp/setup-tools.sh --target mill

COPY scripts/install/verilator.sh /tmp/scripts/install/verilator.sh
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    INSTALL_DOCKER_WRAPPER=true bash /tmp/setup-tools.sh --target verilator

COPY scripts/install/gsim.sh /tmp/scripts/install/gsim.sh
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    bash /tmp/setup-tools.sh --target gsim

COPY scripts/install/grhsim.sh /tmp/scripts/install/grhsim.sh
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    bash /tmp/setup-tools.sh --target grhsim

COPY scripts/install/optional.sh /tmp/scripts/install/optional.sh
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    if [ "$SLIM" != true ]; then bash /tmp/setup-tools.sh --target optional; fi

COPY scripts/cleanup/ /tmp/scripts/cleanup/

ENV LC_ALL="C.UTF-8"
ENV LANG="C.UTF-8"

CMD [ "/bin/bash" ]
