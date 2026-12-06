# 12 - Dockerfiles Explained

Four multi-stage Dockerfiles. The three backends are identical apart from name and port. The frontend differs in both stages.

## Backend Dockerfile (`banking-customer-api/Dockerfile`)

| Instruction | What it does | Why it is required |
|---|---|---|
| `# syntax=docker/dockerfile:1.7` | Selects the BuildKit Dockerfile frontend | Enables `RUN --mount=type=cache` and `COPY --chmod` |
| `ARG MAVEN_IMAGE=maven:3.9.9-eclipse-temurin-21-alpine` / `ARG RUNTIME_IMAGE=eclipse-temurin:21.0.7_6-jre-alpine` | Versioned, overridable base images | Reproducible builds; patched bases without editing the file (`--build-arg`); pin by digest in production |
| `FROM ${MAVEN_IMAGE} AS build` | Build stage with JDK + Maven | Build tools never reach the runtime image |
| `WORKDIR /workspace` | Working directory | Predictable paths |
| `COPY pom.xml .` | Only the dependency manifest first | **Layer caching**: next layer re-runs only when pom.xml changes |
| `RUN --mount=type=cache,target=/root/.m2 mvn ... dependency:go-offline` | Downloads dependencies into a BuildKit cache | **Dependency optimisation**: cache survives between builds, is not stored in the image |
| `COPY src ./src` | Sources | Changes often, so it comes after the dependency layer |
| `RUN ... mvn -DskipTests package && java -Djarmode=tools -jar ... extract --layers --launcher` | Builds the jar and splits it into Spring Boot layers | Tests already ran in the workflow; layered output maximises reuse of unchanged layers |
| `FROM ${RUNTIME_IMAGE} AS runtime` | Minimal JRE on Alpine | **Minimal runtime image**: no compiler, no Maven, small attack surface |
| `ARG APP_VERSION / GIT_COMMIT / BUILD_DATE` | Build metadata passed by the workflow | Feeds the labels |
| `LABEL org.opencontainers.image.*` | OCI standard labels (title, version, revision, created, vendor) | **Traceability**: `docker inspect` or ECR shows the exact commit |
| `RUN addgroup -S -g 10001 banking && adduser -S -D -H -u 10001 ...` | Dedicated system user, fixed UID, no home, no shell | **Non-root runtime**; fixed UID matches `runAsUser: 10001` in Helm |
| `WORKDIR /app` | App directory | |
| 4 x `COPY --from=build .../extracted/<layer>/ ./` | dependencies, then spring-boot-loader, snapshot-dependencies, application | Least-changing layers first: a code change re-pushes only the small application layer. Files stay **root-owned and read-only** for UID 10001 (**secure file permissions**) |
| `ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75.0 -XX:+ExitOnOutOfMemoryError -Djava.io.tmpdir=/tmp"`, `SERVER_PORT=8081` | Container-aware heap sizing; crash fast on OOM; temp dir on the emptyDir | Heap follows the Kubernetes memory limit; a broken JVM is restarted rather than limping |
| `USER 10001:10001` | Drops root for everything that follows, including runtime | Required by Pod Security `restricted` (`runAsNonRoot`) |
| `EXPOSE 8081` | Documents the **application port** | Informational; Kubernetes uses `containerPort` |
| `ENTRYPOINT ["java", "org.springframework.boot.loader.launch.JarLauncher"]` | Exec form, java is PID 1 | **Proper start-up command**: receives SIGTERM directly for graceful shutdown |

No `HEALTHCHECK`: Kubernetes ignores it and uses probes instead. docker-compose defines its own health checks. **No credentials** anywhere: nothing secret is copied (see `.dockerignore`) and no secret build args are used.

## Frontend Dockerfile (`banking-frontend/Dockerfile`)

| Instruction | Why |
|---|---|
| `ARG NODE_IMAGE=node:22.16.0-alpine3.21`, `ARG RUNTIME_IMAGE=nginxinc/nginx-unprivileged:1.28.0-alpine` | Versioned bases; unprivileged NGINX runs as UID 101 and listens on 8080 |
| `COPY package.json package-lock.json` then `RUN --mount=type=cache,target=/root/.npm npm ci` | Lockfile-exact, cached dependency install |
| `COPY index.html vite.config.js public src` then `RUN npm run build` | Produces static `dist/`; Node.js is not in the final image |
| `LABEL ...` | OCI traceability |
| `ENV CUSTOMER_API_UPSTREAM=... NGINX_ENTRYPOINT_LOCAL_RESOLVERS=1 NGINX_ENVSUBST_FILTER=...` | Defaults for docker-compose. The entrypoint fills `NGINX_LOCAL_RESOLVERS` from `/etc/resolv.conf` and renders only whitelisted variables into the template |
| `USER root` ... `USER 101` | Root only for build-time file operations; runtime is non-root |
| `COPY nginx/default.conf.template /etc/nginx/templates/` | Rendered at container start, so the same image works in compose and Kubernetes |
| `COPY --from=build /app/dist /usr/share/nginx/html` | Static assets, root-owned, read-only for UID 101 |
| `RUN ... envsubst ... nginx -t -c /tmp/nginx-validate.conf` | **Fails the image build** if the NGINX config is invalid, instead of failing at deployment time |
| `EXPOSE 8080`; inherited ENTRYPOINT/CMD | Base entrypoint renders templates, then runs `nginx -g 'daemon off;'` as PID 1 |

## `.dockerignore`

Excludes `.git`, build output (`target`, `node_modules`, `dist`), reports, Helm charts, scripts, `.github/` workflows, docs and any `.env`/`*.pem`/`*.key`. This gives a smaller context and faster builds, and secrets can never be copied by accident.

## Validate

```bash
docker build -t customer-api:test banking-customer-api
docker image inspect customer-api:test --format '{{.Config.User}} {{json .Config.Labels}}'
docker run --rm --read-only --tmpfs /tmp --cap-drop ALL -p 8081:8081 customer-api:test
trivy image --severity CRITICAL --ignore-unfixed --exit-code 1 customer-api:test
# optional linters: hadolint Dockerfile; dockle customer-api:test
```

## Failures

Build errors are scenario 9. Vulnerabilities are scenario 8. Runtime crashes (e.g. writing outside `/tmp`) are scenario 15.

## Production best practices

Pin base images by **digest**, rebuild weekly for OS patches, sign images (cosign / AWS Signer) and verify signatures at admission, generate an SBOM (`trivy image --format cyclonedx`), consider distroless/Chainguard runtimes, and mirror base images into ECR (pull-through cache).
