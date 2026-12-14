pipeline {
    agent any
    environment {
        // ── Credentials IDs ─────────────────────────────────────────────────
        VM_SSH_CRED_ID   = "srinesh-server-ssh" // Jenkins SSH key credential ID (srinesh-demo)
        ENV_FILE_CRED_ID = "netflix-env"        // Jenkins Secret File credential ID (.env)

        // ── Target Ubuntu Server (Single-Server Deployment) ─────────────────
        VM_USER     = "srinesh-demo"
        VM_HOST     = "192.168.1.128"
        VM_SSH_PORT = "22"
        VM_APP_DIR  = "/home/srinesh-demo/netflix-clone"

        // ── Git Configuration ───────────────────────────────────────────────
        GIT_BRANCH = "srinesh-demo-seploy-server"
        GIT_URL    = "https://github.com/s-srinesh/netflix-clone-devops-cicd.git"

        // ── Smoke Test: Container Names ─────────────────────────────────────
        DB_CONTAINER       = "netflix-postgres"
        BACKEND_CONTAINER  = "netflix-backend"
        FRONTEND_CONTAINER = "netflix-frontend"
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
                    bat '''
                        @echo off
                        set "LOCAL_KEY=%TEMP%\\ci_ssh_%RANDOM%.key"
                        copy /y "%SSH_KEY%" "%LOCAL_KEY%" >nul
                        for /f "delims=" %%u in ('whoami') do set "CUR_USER=%%u"
                        icacls "%LOCAL_KEY%" /inheritance:r >nul
                        icacls "%LOCAL_KEY%" /grant:r "%CUR_USER%:F" >nul
                        ssh -i "%LOCAL_KEY%" -p %VM_SSH_PORT% -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL -o ConnectTimeout=20 %VM_USER%@%VM_HOST% "echo Server SSH OK && hostname && hostname -I"
                        set "RC=%ERRORLEVEL%"
                        del /f /q "%LOCAL_KEY%" >nul 2>&1
                        exit /b %RC%
                    '''
                }
                echo '✅ SSH connection verified.'
            }
        }

        // ── 1.5. Ensure Docker & Docker Compose on Server ───────────────────
        stage('🛠️ Ensure Docker on Server') {
            steps {
                echo '🛠️ Checking and installing Docker & Docker Compose on server...'
                script {
                    writeFile file: '.ci_ensure_docker.sh', text: '''#!/usr/bin/env bash
set -e
if ! command -v docker >/dev/null 2>&1; then
    echo "Installing Docker via get.docker.com..."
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
'''
                }
                withCredentials([sshUserPrivateKey(
                    credentialsId: "${VM_SSH_CRED_ID}",
                    keyFileVariable: 'SSH_KEY'
                )]) {
                    bat '''
                        @echo off
                        set "LOCAL_KEY=%TEMP%\\ci_ssh_%RANDOM%.key"
                        copy /y "%SSH_KEY%" "%LOCAL_KEY%" >nul
                        for /f "delims=" %%u in ('whoami') do set "CUR_USER=%%u"
                        icacls "%LOCAL_KEY%" /inheritance:r >nul
                        icacls "%LOCAL_KEY%" /grant:r "%CUR_USER%:F" >nul
                        ssh -i "%LOCAL_KEY%" -p %VM_SSH_PORT% -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL -o ConnectTimeout=20 %VM_USER%@%VM_HOST% "tr -d '\\r' | bash -s" < .ci_ensure_docker.sh
                        set "RC=%ERRORLEVEL%"
                        del /f /q "%LOCAL_KEY%" >nul 2>&1
                        exit /b %RC%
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
                script {
                    writeFile file: '.ci_prepare_env.sh', text: """#!/usr/bin/env bash
set -e
ENV_FILE="${VM_APP_DIR}/.env"
sed -i 's/\\r\$//' "\$ENV_FILE" "${VM_APP_DIR}/deploy/compose/docker-compose.yml" "${VM_APP_DIR}/deploy/nginx/nginx.conf"

upsert_env() {
    local KEY="\$1"
    local VAL="\$2"
    if grep -qE "^\${KEY}=" "\$ENV_FILE"; then
        sed -i "s|^\${KEY}=.*|\${KEY}=\${VAL}|" "\$ENV_FILE"
    else
        printf '\\n%s=%s\\n' "\$KEY" "\$VAL" >> "\$ENV_FILE"
    fi
}

upsert_env "CLIENT_HOST" "${VM_HOST}"
upsert_env "CLIENT_URL"  "http://${VM_HOST}"

chmod 600 "\$ENV_FILE"
"""
                }
                withCredentials([
                    sshUserPrivateKey(credentialsId: "${VM_SSH_CRED_ID}", keyFileVariable: 'SSH_KEY'),
                    file(credentialsId: "${ENV_FILE_CRED_ID}", variable: 'SECRET_ENV_FILE')
                ]) {
                    bat '''
                        @echo off
                        set "LOCAL_KEY=%TEMP%\\ci_ssh_%RANDOM%.key"
                        copy /y "%SSH_KEY%" "%LOCAL_KEY%" >nul
                        for /f "delims=" %%u in ('whoami') do set "CUR_USER=%%u"
                        icacls "%LOCAL_KEY%" /inheritance:r >nul
                        icacls "%LOCAL_KEY%" /grant:r "%CUR_USER%:F" >nul
                        ssh -i "%LOCAL_KEY%" -p %VM_SSH_PORT% -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL -o ConnectTimeout=20 %VM_USER%@%VM_HOST% "mkdir -p %VM_APP_DIR%"
                        if errorlevel 1 (del /f /q "%LOCAL_KEY%" >nul 2>&1 & exit /b 1)
                        tar --exclude=.git --exclude=node_modules --exclude=.env --exclude=.ci_ensure_docker.sh --exclude=.ci_prepare_env.sh -czf - . | ssh -i "%LOCAL_KEY%" -p %VM_SSH_PORT% -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL %VM_USER%@%VM_HOST% "tar -xzf - -C %VM_APP_DIR%"
                        if errorlevel 1 (del /f /q "%LOCAL_KEY%" >nul 2>&1 & exit /b 1)
                        scp -i "%LOCAL_KEY%" -P %VM_SSH_PORT% -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL "%SECRET_ENV_FILE%" %VM_USER%@%VM_HOST%:%VM_APP_DIR%/.env
                        if errorlevel 1 (del /f /q "%LOCAL_KEY%" >nul 2>&1 & exit /b 1)
                        ssh -i "%LOCAL_KEY%" -p %VM_SSH_PORT% -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL %VM_USER%@%VM_HOST% "tr -d '\\r' | bash -s" < .ci_prepare_env.sh
                        set "RC=%ERRORLEVEL%"
                        del /f /q "%LOCAL_KEY%" >nul 2>&1
                        exit /b %RC%
                    '''
                }
                echo '✅ Code, configs, and .env synced to server.'
            }
        }

        // ── 4. Build & Deploy on Server ─────────────────────────────────────
        stage('🚀 Build & Deploy on Server') {
            steps {
                echo "🚀 Building and deploying containers on ${VM_HOST}..."
                script {
                    writeFile file: '.ci_deploy.sh', text: """#!/usr/bin/env bash
set -e
cd "${VM_APP_DIR}/deploy/compose"
docker compose -f docker-compose.yml --env-file "${VM_APP_DIR}/.env" down --timeout 30 || true
if ! docker compose -f docker-compose.yml --env-file "${VM_APP_DIR}/.env" up -d --build --force-recreate --remove-orphans; then
    docker logs --tail 100 "${DB_CONTAINER}" 2>&1 || true
    docker logs --tail 100 "${BACKEND_CONTAINER}" 2>&1 || true
    docker logs --tail 100 "${FRONTEND_CONTAINER}" 2>&1 || true
    exit 1
fi
docker image prune -af --filter "until=12h" || true
"""
                }
                withCredentials([sshUserPrivateKey(
                    credentialsId: "${VM_SSH_CRED_ID}",
                    keyFileVariable: 'SSH_KEY'
                )]) {
                    bat '''
                        @echo off
                        set "LOCAL_KEY=%TEMP%\\ci_ssh_%RANDOM%.key"
                        copy /y "%SSH_KEY%" "%LOCAL_KEY%" >nul
                        for /f "delims=" %%u in ('whoami') do set "CUR_USER=%%u"
                        icacls "%LOCAL_KEY%" /inheritance:r >nul
                        icacls "%LOCAL_KEY%" /grant:r "%CUR_USER%:F" >nul
                        ssh -i "%LOCAL_KEY%" -p %VM_SSH_PORT% -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL -o ConnectTimeout=20 %VM_USER%@%VM_HOST% "tr -d '\\r' | bash -s" < .ci_deploy.sh
                        set "RC=%ERRORLEVEL%"
                        del /f /q "%LOCAL_KEY%" >nul 2>&1
                        exit /b %RC%
                    '''
                }
                echo '⏳ Waiting 15 seconds for services to initialize...'
                sleep 15
                echo '✅ Deployment completed on server.'
            }
        }

        // ── 5. Post-Deploy Smoke Test ───────────────────────────────────────
        stage('🩺 Post-Deploy Smoke Test') {
            steps {
                echo "🩺 Running smoke tests on ${VM_HOST}..."
                script {
                    writeFile file: '.ci_smoke_test.sh', text: """#!/usr/bin/env bash
set -e
check_container() {
    local NAME="\$1"
    local LABEL="\$2"
    local STATUS=\$(docker inspect --format='{{.State.Status}}' "\$NAME" 2>/dev/null || echo 'missing')
    local HEALTH=\$(docker inspect --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "\$NAME" 2>/dev/null || echo 'none')
    echo "\$LABEL (\$NAME): Status=\$STATUS | Health=\$HEALTH"
    if [ "\$STATUS" != 'running' ] || [ "\$HEALTH" = 'unhealthy' ]; then
        docker logs --tail 50 "\$NAME" 2>/dev/null || true
        exit 1
    fi
}

check_container "${DB_CONTAINER}"       "PostgreSQL"
check_container "${BACKEND_CONTAINER}"  "Backend"
check_container "${FRONTEND_CONTAINER}" "Frontend"

echo "Verifying end-to-end health (Nginx -> Backend)..."
curl -fsS -o /dev/null http://127.0.0.1/
for i in \$(seq 1 10); do
    if curl -fsS http://127.0.0.1/api/health; then
        echo ""
        exit 0
    fi
    echo "Waiting for backend health (\$i/10)..."
    sleep 3
done
echo "End-to-end /api/health check failed after 30s." >&2
exit 1
"""
                }
                withCredentials([sshUserPrivateKey(
                    credentialsId: "${VM_SSH_CRED_ID}",
                    keyFileVariable: 'SSH_KEY'
                )]) {
                    bat '''
                        @echo off
                        set "LOCAL_KEY=%TEMP%\\ci_ssh_%RANDOM%.key"
                        copy /y "%SSH_KEY%" "%LOCAL_KEY%" >nul
                        for /f "delims=" %%u in ('whoami') do set "CUR_USER=%%u"
                        icacls "%LOCAL_KEY%" /inheritance:r >nul
                        icacls "%LOCAL_KEY%" /grant:r "%CUR_USER%:F" >nul
                        ssh -i "%LOCAL_KEY%" -p %VM_SSH_PORT% -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL -o ConnectTimeout=20 %VM_USER%@%VM_HOST% "tr -d '\\r' | bash -s" < .ci_smoke_test.sh
                        set "RC=%ERRORLEVEL%"
                        del /f /q "%LOCAL_KEY%" >nul 2>&1
                        exit /b %RC%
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
