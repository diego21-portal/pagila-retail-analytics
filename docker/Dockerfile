FROM postgres:18.7@sha256:64c8b0d31e4ab6ea665e8426ea406a94bf52de3c05b3a4a8bf713704eefa9328

COPY . /project
RUN chmod -R a+rX /project \
    && chmod a+x /project/scripts/init-db.sh /project/docker/initdb/00_bootstrap.sh \
    && ln -s /project/docker/initdb/00_bootstrap.sh /docker-entrypoint-initdb.d/00_bootstrap.sh
