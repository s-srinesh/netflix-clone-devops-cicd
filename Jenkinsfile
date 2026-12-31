pipeline {
    agent any
    environment {
        // ── Credentials IDs ─────────────────────────────────────────────────
        VM_SSH_CRED_ID   = "Netflix-ssh"             // Jenkins SSH key credential ID (srinesh)
        ENV_FILE_CRED_ID = "netflix-env"             // Jenkins Secret File credential ID (.env)
        CF_TOKEN_CRED_ID = "cloudflare-tunnel-token" // Jenkins Secret Text credential ID (Cloudflare Tunnel token)

        // ── Target Ubuntu Server (Single-Server Deployment) ─────────────────
        VM_USER     = "srinesh"
        VM_HOST     = "192.168.1.130"
        VM_SSH_PORT = "22"
        VM_APP_DIR  = "/home/srinesh/netflix-clone"

        // ── Git Configuration ───────────────────────────────────────────────
        GIT_BRANCH = "srinesh-demo-seploy-server"
        GIT_URL    = "https://github.com/s-srinesh/netflix-clone-devops-cicd.git"

        // ── Smoke Test: Container Names ─────────────────────────────────────
        DB_CONTAINER          = "netflix-postgres"
        BACKEND_CONTAINER     = "netflix-backend"
        FRONTEND_CONTAINER    = "netflix-frontend"
        NGINX_CONTAINER       = "netflix-nginx"
        CLOUDFLARED_CONTAINER = "netflix-cloudflared"
    }

    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '10'))
        disableConcurrentBuilds()   // Prevent overlapping deployments
    }

    triggers {
        pollSCM('* * * * *')        // Automatically check GitHub every minute and deploy on push
    }

    stages {
        // ── 1. Verify SSH to Target Server ──────────────────────────────────
        stage('🔌 Verify Server SSH Connection') {
            steps {
                echo "🔌 Testing SSH connection to ${VM_USER}@${VM_HOST}:${VM_SSH_PORT}..."
                withCredentials([sshUserPrivateKey(
                    credentialsId: "${VM_SSH_CRED_ID}",
                    keyFileVariable: 'SSH_KEY'
                )]) {
                    sh '''
                        set -e
                        SSH_CFG=$(mktemp)
                        trap 'rm -f "$SSH_CFG"' EXIT
                        cat > "$SSH_CFG" << EOF
Host server
    HostName ${VM_HOST}
    Port ${VM_SSH_PORT}
    User ${VM_USER}
    IdentityFile ${SSH_KEY}
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
    ConnectTimeout 20
EOF
                        ssh -F "$SSH_CFG" server 'echo "🔑 Server SSH OK — $(hostname) ($(hostname -I | awk "{print \$1}"))"'
                    '''
                }
                echo '✅ SSH connection verified.'
            }
        }

        // ── 1.5. Ensure Docker & Docker Compose on Server ───────────────────
        stage('🛠️ Ensure Docker on Server') {
            steps {
                echo '🛠️ Checking and installing Docker & Docker Compose on server...'
                withCredentials([sshUserPrivateKey(
                    credentialsId: "${VM_SSH_CRED_ID}",
                    keyFileVariable: 'SSH_KEY'
                )]) {
                    sh '''
                        set -e
                        SSH_CFG=$(mktemp)
                        trap 'rm -f "$SSH_CFG"' EXIT
                        cat > "$SSH_CFG" << EOF
Host server
    HostName ${VM_HOST}
    Port ${VM_SSH_PORT}
    User ${VM_USER}
    IdentityFile ${SSH_KEY}
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
    ConnectTimeout 20
EOF

                        ssh -F "$SSH_CFG" server 'bash -s' << 'REMOTE_SCRIPT'
set -e
if ! command -v docker >/dev/null 2>&1; then
    echo '🐳 Docker not found. Installing via get.docker.com...'
    sudo rm -f /etc/apt/sources.list.d/docker.list || true
    curl -fsSL https://get.docker.com -o get-docker.sh
    sudo sh get-docker.sh
    rm -f get-docker.sh
    sudo systemctl enable --now docker
fi
if ! docker compose version >/dev/null 2>&1; then
    sudo apt-get update -y
    sudo apt-get install -y docker-compose-plugin
fi
TARGET_USER=$(whoami)
if ! id -nG "$TARGET_USER" | grep -qw docker; then
    sudo usermod -aG docker "$TARGET_USER"
fi
sudo docker --version
sudo docker compose version
REMOTE_SCRIPT
                    '''
                }
                echo '✅ Docker & Docker Compose are ready on server.'
            }
        }

        // ── 2. Checkout Source Code ─────────────────────────────────────────
        stage('📥 Checkout Code') {
            steps {
                echo '📥 Fetching source code...'
                git branch: "${GIT_BRANCH}",
                    url: "${GIT_URL}"
                echo "✅ Checked out branch '${GIT_BRANCH}' from ${GIT_URL}"
            }
        }

        // ── 3. Sync Code, Configs & .env to Server ──────────────────────────
        stage('📁 Copy Code & Configs to Server') {
            steps {
                echo "📁 Syncing repository and .env to ${VM_HOST}:${VM_APP_DIR}..."
                withCredentials([
                    sshUserPrivateKey(credentialsId: "${VM_SSH_CRED_ID}", keyFileVariable: 'SSH_KEY'),
                    file(credentialsId: "${ENV_FILE_CRED_ID}", variable: 'SECRET_ENV_FILE'),
                    string(credentialsId: "${CF_TOKEN_CRED_ID}", variable: 'CF_TUNNEL_TOKEN')
                ]) {
                    sh '''
                        set -e
                        SSH_CFG=$(mktemp)
                        trap 'rm -f "$SSH_CFG"' EXIT
                        cat > "$SSH_CFG" << EOF
Host server
    HostName ${VM_HOST}
    Port ${VM_SSH_PORT}
    User ${VM_USER}
    IdentityFile ${SSH_KEY}
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
    ConnectTimeout 20
EOF

                        ssh -F "$SSH_CFG" server "mkdir -p ${VM_APP_DIR}"
                        tar --exclude=.git --exclude=node_modules --exclude=.env -czf - . | \
                            ssh -F "$SSH_CFG" server "tar -xzf - -C ${VM_APP_DIR}"
                        scp -F "$SSH_CFG" "$SECRET_ENV_FILE" "server:${VM_APP_DIR}/.env"

                        # Sanitize token on Jenkins side (handles pasted `docker run ... --token eyJ...` or whitespace)
                        RAW_CF=$(printf '%s' "$CF_TUNNEL_TOKEN" | tr -d '\r\n' | sed -E 's/.*--token[=[:space:]]+//')
                        CF_TUNNEL_TOKEN_CLEAN=$(printf '%s' "$RAW_CF" | awk '{print $1}' | tr -d '[:space:]')
                        echo "🔑 Cloudflare token length: ${#CF_TUNNEL_TOKEN_CLEAN}"
                        case "$CF_TUNNEL_TOKEN_CLEAN" in
                            eyJ*) echo "✅ Cloudflare token prefix OK (eyJ...)" ;;
                            *)    echo "❌ ERROR: 'cloudflare-tunnel-token' credential is invalid (length=${#CF_TUNNEL_TOKEN_CLEAN}). Paste only the raw eyJ... token." >&2; exit 1 ;;
                        esac

                        ssh -F "$SSH_CFG" server "VM_APP_DIR='${VM_APP_DIR}' VM_HOST='${VM_HOST}' CF_TUNNEL_TOKEN_CLEAN='${CF_TUNNEL_TOKEN_CLEAN}' bash -s" << 'REMOTE_ENV'
set -e
ENV_FILE="${VM_APP_DIR}/.env"
sed -i 's/\r$//' "$ENV_FILE" "${VM_APP_DIR}/deploy/compose/docker-compose.yml" "${VM_APP_DIR}/deploy/nginx/nginx.conf" "${VM_APP_DIR}/deploy/nginx/frontend.conf"

upsert_env() {
    local KEY="$1"
    local VAL="$2"
    if grep -qE "^${KEY}=" "$ENV_FILE"; then
        sed -i "s|^${KEY}=.*|${KEY}=${VAL}|" "$ENV_FILE"
    else
        printf '\n%s=%s\n' "$KEY" "$VAL" >> "$ENV_FILE"
    fi
}

upsert_env "CLIENT_HOST"             "${VM_HOST}"
upsert_env "CLIENT_URL"              "http://${VM_HOST}"
upsert_env "CLOUDFLARE_TUNNEL_TOKEN" "${CF_TUNNEL_TOKEN_CLEAN}"

chmod 600 "$ENV_FILE"
REMOTE_ENV
                    '''
                }
                echo '✅ Code, configs, and .env synced to server.'
            }
        }

        // ── 4. Build & Deploy on Server ─────────────────────────────────────
        stage('🚀 Build & Deploy on Server') {
            steps {
                echo "🚀 Building and deploying containers on ${VM_HOST}..."
                withCredentials([sshUserPrivateKey(
                    credentialsId: "${VM_SSH_CRED_ID}",
                    keyFileVariable: 'SSH_KEY'
                )]) {
                    sh '''
                        set -e
                        SSH_CFG=$(mktemp)
                        trap 'rm -f "$SSH_CFG"' EXIT
                        cat > "$SSH_CFG" << EOF
Host server
    HostName ${VM_HOST}
    Port ${VM_SSH_PORT}
    User ${VM_USER}
    IdentityFile ${SSH_KEY}
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
    ConnectTimeout 20
EOF

                        ssh -F "$SSH_CFG" server \
                            "VM_APP_DIR='${VM_APP_DIR}' DB_CONTAINER='${DB_CONTAINER}' BACKEND_CONTAINER='${BACKEND_CONTAINER}' FRONTEND_CONTAINER='${FRONTEND_CONTAINER}' NGINX_CONTAINER='${NGINX_CONTAINER}' CLOUDFLARED_CONTAINER='${CLOUDFLARED_CONTAINER}' bash -s" << 'REMOTE_DEPLOY'
set -e
cd "${VM_APP_DIR}/deploy/compose"
docker compose -f docker-compose.yml --env-file "${VM_APP_DIR}/.env" down --timeout 30 || true
if ! docker compose -f docker-compose.yml --env-file "${VM_APP_DIR}/.env" up -d --build --force-recreate --remove-orphans; then
    docker logs --tail 100 "${DB_CONTAINER}" 2>&1 || true
    docker logs --tail 100 "${BACKEND_CONTAINER}" 2>&1 || true
    docker logs --tail 100 "${FRONTEND_CONTAINER}" 2>&1 || true
    docker logs --tail 100 "${NGINX_CONTAINER}" 2>&1 || true
    docker logs --tail 100 "${CLOUDFLARED_CONTAINER}" 2>&1 || true
    exit 1
fi
docker image prune -af --filter "until=12h" || true
REMOTE_DEPLOY

                        echo '⏳ Waiting 15 seconds for services to initialize...'
                        sleep 15
                    '''
                }
                echo '✅ Deployment completed on server.'
            }
        }

        // ── 5. Post-Deploy Smoke Test ───────────────────────────────────────
        stage('🩺 Post-Deploy Smoke Test') {
            steps {
                echo "🩺 Running smoke tests on ${VM_HOST}..."
                withCredentials([sshUserPrivateKey(
                    credentialsId: "${VM_SSH_CRED_ID}",
                    keyFileVariable: 'SSH_KEY'
                )]) {
                    sh '''
                        set -e
                        SSH_CFG=$(mktemp)
                        trap 'rm -f "$SSH_CFG"' EXIT
                        cat > "$SSH_CFG" << EOF
Host server
    HostName ${VM_HOST}
    Port ${VM_SSH_PORT}
    User ${VM_USER}
    IdentityFile ${SSH_KEY}
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
    ConnectTimeout 20
EOF

                        check_remote_container() {
                            local CNAME="$1"
                            local LABEL="$2"
                            ssh -F "$SSH_CFG" server bash -s "$CNAME" "$LABEL" << 'EOF'
NAME="$1"
LABEL="$2"
STATUS=$(docker inspect --format='{{.State.Status}}' "$NAME" 2>/dev/null || echo 'missing')
HEALTH=$(docker inspect --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$NAME" 2>/dev/null || echo 'none')
echo "$LABEL ($NAME): Status=$STATUS | Health=$HEALTH"
if [ "$STATUS" != 'running' ] || [ "$HEALTH" = 'unhealthy' ]; then
    docker logs --tail 50 "$NAME" 2>&1 || true
    exit 1
fi
EOF
                        }

                        check_remote_container "$DB_CONTAINER"          "PostgreSQL"
                        check_remote_container "$BACKEND_CONTAINER"     "Backend"
                        check_remote_container "$FRONTEND_CONTAINER"    "Frontend"
                        check_remote_container "$NGINX_CONTAINER"       "Nginx Proxy"
                        check_remote_container "$CLOUDFLARED_CONTAINER" "Cloudflare Tunnel"

                        echo "🌐 Verifying end-to-end health (Nginx -> Backend)..."
                        ssh -F "$SSH_CFG" server 'bash -s' << 'EOF'
curl -fsS -o /dev/null http://127.0.0.1/
for i in $(seq 1 10); do
    if curl -fsS http://127.0.0.1/api/health; then
        echo ""
        exit 0
    fi
    echo "Waiting for backend health ($i/10)..."
    sleep 3
done
echo "❌ End-to-end /api/health check failed after 30s." >&2
exit 1
EOF
                    '''
                }
                echo '✅ Smoke test passed.'
            }
        }
    }

    post {
        always {
            echo '🧹 Cleaning up Jenkins workspace...'
            cleanWs()
        }
        success {
            echo """
            ╔══════════════════════════════════════╗
            ║  ✅ Server Deployment SUCCESSFUL! 🎉 ║
            ║  Build: #${BUILD_NUMBER}             ║
            ║  Branch: ${GIT_BRANCH}               ║
            ║  URL: http://${VM_HOST}              ║
            ╚══════════════════════════════════════╝
            """
        }
        failure {
            echo """
            ╔══════════════════════════════════════╗
            ║  ❌ Server Deployment FAILED! 🔥     ║
            ║  Build: #${BUILD_NUMBER}             ║
            ║  Check logs above for details.       ║
            ╚══════════════════════════════════════╝
            """
        }
    }
}
