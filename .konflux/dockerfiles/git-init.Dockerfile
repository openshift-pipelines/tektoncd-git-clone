ARG GO_BUILDER=registry.access.redhat.com/ubi10/go-toolset:latest@sha256:f849d31b244fa3c304a8bc4f0b2138bb4894f442006d2bcc319bd7982fc358b4
ARG UBI_RUNTIME=registry.access.redhat.com/ubi10/ubi-minimal:latest@sha256:029db6a61c7389158b92b24fd06664a8e3915bdf347bfcaf5603da12aad503e0

FROM $GO_BUILDER AS builder

WORKDIR /go/src/github.com/tektoncd-catalog/git-clone
COPY upstream .
COPY .konflux/patches patches/
RUN set -e; for f in patches/*.patch; do echo ${f}; [[ -f ${f} ]] || continue; git apply ${f}; done
COPY head HEAD
ENV GODEBUG="http2server=0"
ENV GOEXPERIMENT=strictfipsruntime
RUN cd image/git-init && go build -ldflags="-X 'knative.dev/pkg/changeset.rev=$(cat HEAD)'" -mod=vendor -tags strictfipsruntime -v -o /tmp/tektoncd-catalog-git-clone

FROM $UBI_RUNTIME
ARG VERSION=nightly

ENV BINARY=git-init \
    KO_APP=/ko-app \
    KO_DATA_PATH=/kodata

RUN microdnf install -y openssh-clients git git-lfs shadow-utils

COPY --from=builder /tmp/tektoncd-catalog-git-clone ${KO_APP}/${BINARY}
COPY head ${KO_DATA_PATH}/HEAD
RUN chgrp -R 0 ${KO_APP} && \
    chmod -R g+rwX ${KO_APP}

LABEL \
    com.redhat.component="openshift-pipelines-git-init-rhel10-container" \
    cpe="cpe:/a:redhat:openshift_pipelines:nightly::el10" \
    description="Red Hat OpenShift Pipelines tektoncd-git-clone git-init" \
    io.k8s.description="Red Hat OpenShift Pipelines tektoncd-git-clone git-init" \
    io.k8s.display-name="Red Hat OpenShift Pipelines tektoncd-git-clone git-init" \
    io.openshift.tags="tekton,openshift,tektoncd-git-clone,git-init" \
    maintainer="pipelines-extcomm@redhat.com" \
    name="openshift-pipelines/pipelines-git-init-rhel10" \
    summary="Red Hat OpenShift Pipelines tektoncd-git-clone git-init" \
    version="nightly"

RUN groupadd -r -g 65532 nonroot && useradd --no-log-init -r -u 65532 -g nonroot -d /home/git -m nonroot
USER 65532

ENTRYPOINT ["/ko-app/git-init"]
