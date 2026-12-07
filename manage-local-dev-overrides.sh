#!/usr/bin/env bash
# ==============================================================================
# manage-local-dev-overrides.sh
# Multi-service local environment configurator for Skeps microservices.
#
# Configures .env, .vscode/launch.json, and code initialization overrides
# across all dev environments (Amerifirst, FNBO, HP-AUS, HomePro, ClarityPay, etc.)
# tests connectivity, and allows easy reversion before committing/pushing.
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEV_CONFIGS_DIR="$SCRIPT_DIR/dev_configs"

# Default parameter values
SERVICE_NAME="manual_review_dashboard"
ENV_PROFILE="amerifirst"
LOCAL_SERVICES=""
CUSTOM_PORT=""
CUSTOM_DB_HOST=""
CUSTOM_DB_PORT=""
CUSTOM_DB_USER=""
CUSTOM_DB_PASS=""
CUSTOM_DB_NAME=""
CUSTOM_REDIS_HOST=""
CUSTOM_REDIS_PORT=""
CUSTOM_REDIS_PASS=""
CUSTOM_LENDER=""
CUSTOM_AWS_REGION=""
CUSTOM_AWS_KEY=""
CUSTOM_AWS_SECRET=""
CUSTOM_S3_BUCKET=""
CUSTOM_S3_FOLDER=""
ACTION="setup"
MODE="remote"
STAGE="dev"

usage() {
  cat <<EOF
Usage: $0 [action] [options]

Actions:
  setup          (default) Apply configurations to .env, launch.json, and code hooks
  revert         Revert code overrides back to git HEAD
  status         Display current local configurations, git diff status, and test DB connectivity
  test-db        Quick test of MySQL reachability via nc/telnet
  test-aws       Validate configured AWS S3 credentials with STS identity check
  test-services  Probe reachability to remote dev microservice ports over VPN
  print-hosts    Output /etc/hosts entries for the selected environment
  list-envs      List all available dev environment profiles

Options:
  --service <name>        Target microservice directory (default: manual_review_dashboard)
  --env <profile>         Environment profile base name (e.g. fnbo, homepro, upgrade)
                          Can be base lender name or direct profile (fnbo-test, fnbo-uat)
  -s, --stage <stage>     Target environment stage: dev, test, uat (default: dev)
  --mode <remote|local>   Operational mode: remote (hybrid VPN bridge) or local (Docker) (default: remote)
  --local-services <list> Comma-separated list of services running locally (e.g. reader,pos_merchant_config)
                          These will be mapped to localhost instead of the remote dev server.
  --port <port>           Service HTTP port (default: auto-detected from service type)
  --db-host <ip/host>     MySQL host / VPN IP (default from profile)
  --db-port <port>        MySQL port (default: 3306)
  --db-user <user>        MySQL user (default: chainwolf)
  --db-pass <pass>        MySQL password (default: mysqlchainwolf.911)
  --db-name <name>        MySQL database name (default: <service_name>)
  --redis-host <ip/host>  Redis host (default from profile)
  --redis-port <port>     Redis port (default: 6379)
  --redis-pass <pass>     Redis password (default from profile)
  --lender <lender>       Lender identifier (default from profile)
  --aws-region <region>   AWS region (default from profile)
  --aws-key <key>         AWS Access Key ID
  --aws-secret <secret>   AWS Secret Access Key
  --s3-bucket <bucket>    AWS S3 bucket name (default from profile)
  --s3-folder <folder>    AWS S3 folder prefix (default from profile)
  -h, --help              Show this help message

Examples:
  # 1. Setup manual_review_dashboard with FNBO Dev config (10.10.12.10):
  $0 setup --service manual_review_dashboard --env fnbo

  # 2. Setup manual_review_dashboard with FNBO TEST config (10.10.4.21):
  $0 setup --service manual_review_dashboard --env fnbo --stage test

  # 3. Setup manual_review_dashboard with FNBO UAT config (10.217.15.225):
  $0 setup --service manual_review_dashboard --env fnbo --stage uat

  # 4. Offline full-local Docker mode (starts docker-compose.infra.yml automatically):
  $0 setup --service manual_review_dashboard --mode local --env fnbo

  # 5. Local co-development mesh (MRD runs locally while reader runs locally on :3031):
  $0 setup --service manual_review_dashboard --env fnbo --local-services reader

  # 6. Revert code overrides back to clean branch state:
  $0 revert --service manual_review_dashboard
EOF
  exit 0
}

list_available_envs() {
  echo "Available environment profiles in $DEV_CONFIGS_DIR:"
  echo "=================================================================="
  echo "--- DEV PROFILES (Subnet: 10.10.12.0/24) ---"
  for f in "$DEV_CONFIGS_DIR"/*.env; do
    if [ -f "$f" ] && [[ "$f" != *-test.env && "$f" != *-uat.env ]]; then
      base_name="$(basename "$f" .env)"
      ip="$(grep '^DEV_HOST_IP=' "$f" | cut -d'"' -f2)"
      lender="$(grep '^LENDER=' "$f" | cut -d'"' -f2)"
      printf "  %-18s -> IP: %-14s | Lender: %s\n" "$base_name" "$ip" "$lender"
    fi
  done
  echo ""
  echo "--- TEST PROFILES (Subnet: 10.10.4.0/24) ---"
  for f in "$DEV_CONFIGS_DIR"/*-test.env; do
    if [ -f "$f" ]; then
      base_name="$(basename "$f" .env)"
      ip="$(grep '^DEV_HOST_IP=' "$f" | cut -d'"' -f2)"
      lender="$(grep '^LENDER=' "$f" | cut -d'"' -f2)"
      printf "  %-18s -> IP: %-14s | Lender: %s\n" "$base_name" "$ip" "$lender"
    fi
  done
  echo ""
  echo "--- UAT PROFILES (Azure / VNet) ---"
  for f in "$DEV_CONFIGS_DIR"/*-uat.env; do
    if [ -f "$f" ]; then
      base_name="$(basename "$f" .env)"
      ip="$(grep '^DEV_HOST_IP=' "$f" | cut -d'"' -f2)"
      lender="$(grep '^LENDER=' "$f" | cut -d'"' -f2)"
      printf "  %-18s -> IP: %-14s | Lender: %s\n" "$base_name" "$ip" "$lender"
    fi
  done
  echo "=================================================================="
}

# Parse action if provided as first positional argument
if [[ "$#" -gt 0 && ! "$1" =~ ^-- ]]; then
  ACTION="$1"
  shift
fi

# Parse options
while [[ "$#" -gt 0 ]]; do
  case "$1" in
    --service)        SERVICE_NAME="$2"; shift 2 ;;
    --env)            ENV_PROFILE="$2"; shift 2 ;;
    --local-services) LOCAL_SERVICES="$2"; shift 2 ;;
    --port)           CUSTOM_PORT="$2"; shift 2 ;;
    --db-host)        CUSTOM_DB_HOST="$2"; shift 2 ;;
    --db-port)        CUSTOM_DB_PORT="$2"; shift 2 ;;
    --db-user)        CUSTOM_DB_USER="$2"; shift 2 ;;
    --db-pass)        CUSTOM_DB_PASS="$2"; shift 2 ;;
    --db-name)        CUSTOM_DB_NAME="$2"; shift 2 ;;
    --redis-host)     CUSTOM_REDIS_HOST="$2"; shift 2 ;;
    --redis-port)     CUSTOM_REDIS_PORT="$2"; shift 2 ;;
    --redis-pass)     CUSTOM_REDIS_PASS="$2"; shift 2 ;;
    --lender)         CUSTOM_LENDER="$2"; shift 2 ;;
    --aws-region)     CUSTOM_AWS_REGION="$2"; shift 2 ;;
    --aws-key)        CUSTOM_AWS_KEY="$2"; shift 2 ;;
    --aws-secret)     CUSTOM_AWS_SECRET="$2"; shift 2 ;;
    --s3-bucket)      CUSTOM_S3_BUCKET="$2"; shift 2 ;;
    --s3-folder)      CUSTOM_S3_FOLDER="$2"; shift 2 ;;
    --mode)           MODE="$2"; shift 2 ;;
    -s|--stage)       STAGE="$2"; shift 2 ;;
    -h|--help)        usage ;;
    *) echo "❌ Unknown argument: $1"; usage ;;
  esac
done

if [ "$ACTION" == "list-envs" ]; then
  list_available_envs
  exit 0
fi

# Load Environment Profile (resolving stage if specified)
if [ "$STAGE" != "dev" ] && [ -f "$DEV_CONFIGS_DIR/${ENV_PROFILE}-${STAGE}.env" ]; then
  PROFILE_FILE="$DEV_CONFIGS_DIR/${ENV_PROFILE}-${STAGE}.env"
  ENV_PROFILE="${ENV_PROFILE}-${STAGE}"
elif [ -f "$DEV_CONFIGS_DIR/${ENV_PROFILE}.env" ]; then
  PROFILE_FILE="$DEV_CONFIGS_DIR/${ENV_PROFILE}.env"
elif [ -f "$DEV_CONFIGS_DIR/${ENV_PROFILE}-dev.env" ]; then
  PROFILE_FILE="$DEV_CONFIGS_DIR/${ENV_PROFILE}-dev.env"
else
  echo "❌ Error: Environment profile '${ENV_PROFILE}' (stage: ${STAGE}) not found in $DEV_CONFIGS_DIR"
  echo ""
  list_available_envs
  exit 1
fi

# Source profile defaults
# shellcheck disable=SC1090
source "$PROFILE_FILE"

# In --mode local: override all host IPs to localhost Docker stack
if [ "$MODE" == "local" ]; then
  DB_MYSQL_HOST="127.0.0.1"
  DB_MYSQL_PORT="3306"
  DB_MYSQL_USER="root"
  DB_MYSQL_PASS="password"
  DB_REDIS_HOST="127.0.0.1"
  DB_REDIS_PORT="6379"
  DB_REDIS_PASS=""
  DB_MONGO_HOST="127.0.0.1"
  DB_MONGO_PORT="27017"
  DB_MONGO_USER=""
  DB_MONGO_PASS=""
  DEV_HOST_IP="127.0.0.1"
fi

# Apply CLI overrides if specified
DB_HOST="${CUSTOM_DB_HOST:-$DB_MYSQL_HOST}"
DB_PORT="${CUSTOM_DB_PORT:-$DB_MYSQL_PORT}"
DB_USER="${CUSTOM_DB_USER:-$DB_MYSQL_USER}"
DB_PASS="${CUSTOM_DB_PASS:-$DB_MYSQL_PASS}"
REDIS_HOST="${CUSTOM_REDIS_HOST:-$DB_REDIS_HOST}"
REDIS_PORT="${CUSTOM_REDIS_PORT:-$DB_REDIS_PORT}"
REDIS_PASS="${CUSTOM_REDIS_PASS:-$DB_REDIS_PASS}"
LENDER="${CUSTOM_LENDER:-$LENDER}"
AWS_REGION="${CUSTOM_AWS_REGION:-$AWS_REGION}"
AWS_KEY="${CUSTOM_AWS_KEY:-$AWS_ACCESS_KEY_ID}"
AWS_SECRET="${CUSTOM_AWS_SECRET:-$AWS_SECRET_ACCESS_KEY}"
S3_BUCKET="${CUSTOM_S3_BUCKET:-$AWS_S3_BUCKET_NAME}"
S3_FOLDER="${CUSTOM_S3_FOLDER:-$AWS_S3_DOCUMENT_FOLDER}"

# Auto-detect default HTTP port from service name if not explicitly passed
get_default_service_port() {
  case "$1" in
    service_auth_lender)     echo "3011" ;;
    manual_review_dashboard) echo "3021" ;;
    reader)                  echo "3031" ;;
    pos_merchant_config)     echo "10025" ;;
    contractor_dashboard)    echo "10021" ;;
    co_verification)         echo "10012" ;;
    pos_agreement)           echo "10013" ;;
    pos_report)              echo "10014" ;;
    service_notification)    echo "3041" ;;
    decline_backend)         echo "10100" ;;
    service_auth_dashboard)  echo "3006" ;;
    co_dashboard_gateway)    echo "3006" ;;
    queue-governor)          echo "5100" ;;
    utility_metrics)         echo "10032" ;;
    merchant-onboarding)     echo "3009" ;;
    pos_customer)            echo "10011" ;;
    pos_transaction)         echo "10010" ;;
    pos_financing)           echo "10015" ;;
    pos_pg)                  echo "10016" ;;
    pos_card)                echo "10017" ;;
    pos_agenda)              echo "8082" ;;
    pos_fraud)               echo "8089" ;;
    pos_oauth)               echo "8086" ;;
    pos_datalake_v2)         echo "10300" ;;
    datalake_batch)          echo "10400" ;;
    *)                       echo "3000" ;;
  esac
}

if [ -n "$CUSTOM_PORT" ]; then
  PORT="$CUSTOM_PORT"
else
  PORT="$(get_default_service_port "$SERVICE_NAME")"
fi

# Auto-detect default DB Name
if [ -n "$CUSTOM_DB_NAME" ]; then
  DB_NAME="$CUSTOM_DB_NAME"
else
  if [ "$SERVICE_NAME" == "decline_backend" ]; then
    DB_NAME="pos_decline"
  else
    DB_NAME="$SERVICE_NAME"
  fi
fi

TARGET_DIR="$WORKSPACE_ROOT/$SERVICE_NAME"
if [ ! -d "$TARGET_DIR" ]; then
  echo "❌ Error: Service directory not found at $TARGET_DIR"
  exit 1
fi

# Detect service entrypoint program
detect_entry_program() {
  if [ -f "$TARGET_DIR/src/app.js" ]; then
    echo "src/app.js"
  elif [ -f "$TARGET_DIR/app.js" ]; then
    echo "app.js"
  elif [ -f "$TARGET_DIR/index.js" ]; then
    echo "index.js"
  elif [ -f "$TARGET_DIR/src/index.js" ]; then
    echo "src/index.js"
  else
    echo "src/app.js"
  fi
}
ENTRY_PROGRAM="$(detect_entry_program)"

# Helper function to resolve inter-service URLs (checks if service is in LOCAL_SERVICES)
resolve_service_url() {
  local svc_key="$1"
  local svc_port="$2"
  if [[ ",$LOCAL_SERVICES," =~ ,${svc_key}, ]]; then
    echo "http://localhost:${svc_port}"
  else
    echo "http://${DEV_HOST_IP}:${svc_port}"
  fi
}

# ------------------------------------------------------------------------------
# Action: test-db
# ------------------------------------------------------------------------------
check_db_connectivity() {
  echo "Testing connectivity to MySQL at $DB_HOST:$DB_PORT..."
  if nc -z -G 2 "$DB_HOST" "$DB_PORT" 2>/dev/null; then
    echo "✅ Success: $DB_HOST:$DB_PORT is reachable!"
    return 0
  else
    echo "⚠️ Warning: Cannot connect to $DB_HOST:$DB_PORT."
    echo "   Ensure you are connected to the corporate VPN (Subnet: 10.10.12.0/24)."
    return 1
  fi
}

# ------------------------------------------------------------------------------
# Action: test-services
# ------------------------------------------------------------------------------
check_services_connectivity() {
  echo "=================================================================="
  echo " Probing Remote Microservices on Dev Server ($DEV_HOST_IP)"
  echo "=================================================================="
  declare -a TEST_PORTS=(
    "pos_merchant_config:10025"
    "pos_customer:10011"
    "pos_transaction:10010"
    "reader:3031"
    "manual_review_dashboard:3021"
    "service_auth_lender:3011"
    "pos_agreement:10013"
    "pos_report:10014"
  )

  for entry in "${TEST_PORTS[@]}"; do
    svc="${entry%%:*}"
    port="${entry##*:}"
    if nc -z -G 2 "$DEV_HOST_IP" "$port" 2>/dev/null; then
      printf "  ✅ %-25s on port %-5s is REACHABLE\n" "$svc" "$port"
    else
      printf "  ⚠️  %-25s on port %-5s is NOT reachable or closed\n" "$svc" "$port"
    fi
  done
  echo "=================================================================="
}

# ------------------------------------------------------------------------------
# Action: print-hosts
# ------------------------------------------------------------------------------
print_hosts_mapping() {
  echo "=================================================================="
  echo " Suggested /etc/hosts Mapping for Profile: $ENV_PROFILE"
  echo "=================================================================="
  echo "# Add this to /etc/hosts for friendly domain resolution:"
  echo "$DEV_HOST_IP    $DEV_HOSTNAME"
  echo "=================================================================="
}

# ------------------------------------------------------------------------------
# Action: test-aws
# ------------------------------------------------------------------------------
test_aws_credentials() {
  echo "Validating AWS S3 credentials for bucket '$S3_BUCKET' in region '$AWS_REGION'..."
  (
    cd "$TARGET_DIR"
    node -e "
      import('@skeps/module_integration_file_uploader').then(async ({ FileUploader }) => {
        const config = {
          creds: {
            region: '$AWS_REGION',
            accessKeyId: '$AWS_KEY',
            secretAccessKey: '$AWS_SECRET',
            bucket: '$S3_BUCKET',
          }
        };
        const instance = new FileUploader(config, { timeout: 10000 });
        try {
          const res = await instance.validateIdentity();
          if (res.error) {
            console.error('❌ AWS Validation Failed:', res.error);
            process.exit(1);
          }
          console.log('✅ AWS STS Identity validated successfully (Bucket: $S3_BUCKET)');
        } catch (err) {
          console.error('❌ AWS Connection Error:', err.message);
          process.exit(1);
        }
      }).catch(err => {
        console.warn('ℹ️ Module @skeps/module_integration_file_uploader not directly present in $SERVICE_NAME (Validation skipped).');
      });
    "
  )
}

# ------------------------------------------------------------------------------
# Action: revert
# ------------------------------------------------------------------------------
do_revert() {
  echo "Reverting code overrides in $SERVICE_NAME..."
  cd "$TARGET_DIR"
  local reverted=0
  for target_file in package.json src/config/api.js src/app.js src/config/redis.js; do
    bak_file="${target_file}.skeps-dev.bak"
    if [ -f "$bak_file" ]; then
      cp "$bak_file" "$target_file"
      rm "$bak_file"
      echo "✅ Restored $target_file from backup."
      reverted=$((reverted + 1))
    fi
  done
  if [ "$reverted" -eq 0 ]; then
    echo "ℹ️  No .skeps-dev.bak backups found — nothing to revert."
    echo "   If you need to recover, use: git checkout HEAD -- package.json src/config/api.js src/app.js src/config/redis.js"
  fi
}

# ------------------------------------------------------------------------------
# Action: status
# ------------------------------------------------------------------------------
do_status() {
  echo "=================================================================="
  echo " Local Dev Status: $SERVICE_NAME"
  echo "=================================================================="
  echo "  Profile          : $ENV_PROFILE"
  echo "  Service Dir      : $TARGET_DIR"
  echo "  Entry Program    : $ENTRY_PROGRAM"
  echo "  HTTP Port        : $PORT"
  echo "  Lender Identifier: $LENDER"
  echo "  Dev Host / IP    : $DEV_HOSTNAME ($DEV_HOST_IP)"
  echo "  DB Host / Port   : $DB_HOST:$DB_PORT ($DB_NAME)"
  echo "  Redis Host / Port: $REDIS_HOST:$REDIS_PORT"
  echo "  AWS Region       : $AWS_REGION"
  echo "  AWS S3 Bucket    : $S3_BUCKET"
  echo "  AWS S3 Folder    : $S3_FOLDER"
  if [ -n "$LOCAL_SERVICES" ]; then
    echo "  Local Mesh Svcs  : $LOCAL_SERVICES (routed to localhost)"
  fi
  echo ""
  if [ ! -d "$TARGET_DIR/node_modules" ]; then
    echo "⚠️  CRITICAL WARNING: 'node_modules' is missing in $TARGET_DIR!"
    echo "   Run 'cd $SERVICE_NAME && npm install' before starting."
    echo ""
  fi
  check_db_connectivity || true
  echo ""
  echo "Git status for code overrides in $SERVICE_NAME:"
  cd "$TARGET_DIR"
  git status --porcelain package.json src/config/api.js src/app.js src/config/redis.js 2>/dev/null || echo "Not tracked by git"
  echo "=================================================================="
}

# ------------------------------------------------------------------------------
# Action: setup
# ------------------------------------------------------------------------------
do_setup() {
  echo "=================================================================="
  echo " Setting up Local Dev Overrides for: $SERVICE_NAME"
  echo " Environment Profile: $ENV_PROFILE (Lender: $LENDER, Server: $DEV_HOST_IP)"
  echo "=================================================================="

  # Pre-flight Check for node_modules
  if [ ! -d "$TARGET_DIR/node_modules" ]; then
    echo "⚠️  CRITICAL WARNING: 'node_modules' directory is MISSING in $TARGET_DIR!"
    echo "   Before launching the debugger or running tests, execute:"
    echo "   👉 cd $SERVICE_NAME && npm install"
    echo ""
  fi

  # 1. Resolve Inter-Service URLs
  READER_URL_VAL="$(resolve_service_url "reader" "3031")"
  MRD_URL_VAL="$(resolve_service_url "manual_review_dashboard" "3021")"
  MERCON_URL_VAL="$(resolve_service_url "pos_merchant_config" "10025")"
  CUSTOMER_URL_VAL="$(resolve_service_url "pos_customer" "10011")"
  TRANSACTION_URL_VAL="$(resolve_service_url "pos_transaction" "10010")"
  CV_URL_VAL="$(resolve_service_url "co_verification" "10012")"
  AGREEMENT_URL_VAL="$(resolve_service_url "pos_agreement" "10013")"
  REPORT_URL_VAL="$(resolve_service_url "pos_report" "10014")"
  AUTH_LENDER_URL_VAL="$(resolve_service_url "service_auth_lender" "3011")"
  AUTH_DASH_URL_VAL="$(resolve_service_url "service_auth_dashboard" "3006")"
  OAUTH_URL_VAL="$(resolve_service_url "pos_oauth" "8086")"
  FINANCING_URL_VAL="$(resolve_service_url "pos_financing" "10015")"
  PG_URL_VAL="$(resolve_service_url "pos_pg" "10016")"
  CARD_URL_VAL="$(resolve_service_url "pos_card" "10017")"
  AGENDA_URL_VAL="$(resolve_service_url "pos_agenda" "8082")"
  FRAUD_URL_VAL="$(resolve_service_url "pos_fraud" "8089")"
  NOTIFICATION_URL_VAL="$(resolve_service_url "service_notification" "3041")"
  DECLINE_URL_VAL="$(resolve_service_url "decline_backend" "10100")"
  DATAPR_REPL_URL_VAL="$(resolve_service_url "pos_data_provider_repl" "10200")"
  DATALAKE_URL_VAL="$(resolve_service_url "pos_datalake" "8081")"
  DATALAKE_V2_URL_VAL="$(resolve_service_url "pos_datalake_v2" "10300")"
  DATALAKE_BATCH_URL_VAL="$(resolve_service_url "datalake_batch" "10400")"
  UTILITY_METRICS_URL_VAL="$(resolve_service_url "utility_metrics" "10032")"
  MERCHANT_ONBOARDING_URL_VAL="$(resolve_service_url "merchant_onboarding" "3009")"
  LMS_URL_VAL="$(resolve_service_url "pos_lms" "10091")"
  MERSIM_URL_VAL="$(resolve_service_url "pos_merchantsimulation" "8091")"
  HEALTH_MONITOR_URL_VAL="$(resolve_service_url "health_monitor" "12002")"

  # 2. Update .env
  ENV_FILE="$TARGET_DIR/.env"
  echo "Updating $ENV_FILE..."
  cat <<EOF > "$ENV_FILE"
# ==============================================================================
# Local Environment Configuration for $SERVICE_NAME
# Profile: $ENV_PROFILE | Target Server: $DEV_HOST_IP ($DEV_HOSTNAME)
# ==============================================================================

# Runtime & Process Settings
ENV=local
NODE_ENV=local
SERVICE_NAME=$SERVICE_NAME
PORT=$PORT
VERSION=v0.0.1
LENDER=$LENDER
PRINT_EXCEPTIONS=true
DEBUG=true
NODE_TLS_REJECT_UNAUTHORIZED=0
SENTRY_DSN=

# Base URLs
BASE_URL=http://localhost:$PORT
BASE_UI_URL=http://localhost:$PORT
DOMAIN=$DEV_HOSTNAME

# Database Configuration (Dual Contract: DB_MYSQL_* and legacy DB_*)
DB_MYSQL_HOST=$DB_HOST
DB_MYSQL_PORT=$DB_PORT
DB_MYSQL_USER=$DB_USER
DB_MYSQL_PASS=$DB_PASS
DB_NAME=$DB_NAME

DB_HOST=$DB_HOST
DB_PORT=$DB_PORT
DB_USER=$DB_USER
DB_PASSWORD=$DB_PASS
DB_DIALECT=mysql
IS_MYSQL_SSL_ENABLE=0

# Decline Backend Database Aliases
DB_MYSQL_NAME=$DB_NAME
DB_MYSQL_DATABASE_DECLINE=pos_decline

# Redis Configuration
DB_REDIS_HOST=$REDIS_HOST
DB_REDIS_PORT=$REDIS_PORT
DB_REDIS_PASS=$REDIS_PASS
REDIS_HOST=$REDIS_HOST

# Mongo Configuration
DB_MONGO_HOST=$DB_MONGO_HOST
DB_MONGO_PORT=$DB_MONGO_PORT
DB_MONGO_USER=$DB_MONGO_USER
DB_MONGO_PASS=$DB_MONGO_PASS
DB_MONGO_TLS=false
DB_MONGO_NAME=$DB_NAME

# AWS & S3 Configuration
AWS_REGION=$AWS_REGION
AWS_ACCESS_KEY_ID=$AWS_KEY
AWS_SECRET_ACCESS_KEY=$AWS_SECRET
AWS_S3_BUCKET_NAME=$S3_BUCKET
AWS_S3_DOCUMENT_FOLDER=$S3_FOLDER
EXL_S3_BUCKET=$EXL_S3_BUCKET

# Third-Party External APIs
CORELOGIC_BASE_URL=https://property.corelogicapi.com
CORELOGIC_OAUTH_BASE_URL=https://api-prod.corelogic.com

# Inter-Service Microservice URLs (Resolved to Dev Host $DEV_HOST_IP or localhost mesh)
READER_URL=$READER_URL_VAL
POS_READER_URL=$READER_URL_VAL
MR_DASHBOARD_URL=$MRD_URL_VAL
POS_MERCHANTCONFIG_URL=$MERCON_URL_VAL
POS_CUSTOMER_URL=$CUSTOMER_URL_VAL
POS_TRANSACTION_URL=$TRANSACTION_URL_VAL
POS_CV_URL=$CV_URL_VAL
POS_AGREEMENT_URL=$AGREEMENT_URL_VAL
POS_REPORT_URL=$REPORT_URL_VAL
POS_AUTH_LENDER_URL=$AUTH_LENDER_URL_VAL
POS_AUTH_DASHBOARD_URL=$AUTH_DASH_URL_VAL
POS_OAUTH_URL=$OAUTH_URL_VAL
POS_FINANCING_URL=$FINANCING_URL_VAL
POS_PG_URL=$PG_URL_VAL
POS_CARD_URL=$CARD_URL_VAL
POS_AGENDA_URL=$AGENDA_URL_VAL
POS_FRAUD_URL=$FRAUD_URL_VAL
POS_NOTIFICATION_URL=$NOTIFICATION_URL_VAL
NOTIFY_SERVICE_URL=$NOTIFICATION_URL_VAL
DECLINE_BACKEND_URL=$DECLINE_URL_VAL
POS_DECLINE_URL=$DECLINE_URL_VAL
DECLINE_DASHBOARD_URL=$DECLINE_URL_VAL
POS_DATAPR_REPL_URL=$DATAPR_REPL_URL_VAL
POS_DATALAKE_URL=$DATALAKE_URL_VAL
POS_DATALAKE_V2_URL=$DATALAKE_V2_URL_VAL
POS_DATALAKE_BATCH_URL=$DATALAKE_BATCH_URL_VAL
POS_UTILITY_METRICS_URL=$UTILITY_METRICS_URL_VAL
MERCHANT_ONBOARDING_URL=$MERCHANT_ONBOARDING_URL_VAL
POS_LMS_URL=$LMS_URL_VAL
POS_MERSIM_URL=$MERSIM_URL_VAL
POS_MERCHANTSIMULATION_URL=$MERSIM_URL_VAL
HEALTH_MONITOR_URL=$HEALTH_MONITOR_URL_VAL
GOTENBERG_URL=http://localhost:3000
EOF
  echo "✅ Saved $ENV_FILE"

  # 3. Update launch.json in service directory
  SERVICE_LAUNCH_DIR="$TARGET_DIR/.vscode"
  mkdir -p "$SERVICE_LAUNCH_DIR"
  SERVICE_LAUNCH_FILE="$SERVICE_LAUNCH_DIR/launch.json"
  echo "Updating $SERVICE_LAUNCH_FILE..."

  node -e "
    const fs = require('fs');
    const path = '$SERVICE_LAUNCH_FILE';
    let config = {
      version: '0.2.0',
      configurations: [
        {
          type: 'node',
          request: 'launch',
          name: 'Launch $SERVICE_NAME',
          skipFiles: ['<node_internals>/**'],
          restart: true,
          runtimeArgs: ['--watch', '--env-file=.env'],
          console: 'integratedTerminal',
          program: '$ENTRY_PROGRAM',
          envFile: '\${workspaceFolder}/.env',
          env: {
            ENV: 'local',
            NODE_ENV: 'local',
            PORT: '$PORT',
            SERVICE_NAME: '$SERVICE_NAME',
            VERSION: 'v0.0.1',
            LENDER: '$LENDER',
            PRINT_EXCEPTIONS: 'true',
            DEBUG: 'true',
            NODE_TLS_REJECT_UNAUTHORIZED: '0',
            DB_MYSQL_USER: '$DB_USER',
            DB_MYSQL_PASS: '$DB_PASS',
            DB_MYSQL_PORT: '$DB_PORT',
            DB_MYSQL_HOST: '$DB_HOST',
            DB_NAME: '$DB_NAME',
            DB_USER: '$DB_USER',
            DB_PASSWORD: '$DB_PASS',
            DB_PORT: '$DB_PORT',
            DB_HOST: '$DB_HOST',
            BASE_URL: 'http://localhost:$PORT',
            BASE_UI_URL: 'http://localhost:$PORT',
            AWS_REGION: '$AWS_REGION',
            AWS_ACCESS_KEY_ID: '$AWS_KEY',
            AWS_SECRET_ACCESS_KEY: '$AWS_SECRET',
            AWS_S3_BUCKET_NAME: '$S3_BUCKET',
            AWS_S3_DOCUMENT_FOLDER: '$S3_FOLDER'
          }
        }
      ]
    };
    fs.writeFileSync(path, JSON.stringify(config, null, 4));
  "
  echo "✅ Saved $SERVICE_LAUNCH_FILE"

  # 4. Update root launch.json
  ROOT_LAUNCH_DIR="$WORKSPACE_ROOT/.vscode"
  mkdir -p "$ROOT_LAUNCH_DIR"
  ROOT_LAUNCH_FILE="$ROOT_LAUNCH_DIR/launch.json"
  echo "Updating root $ROOT_LAUNCH_FILE..."

  node -e "
    const fs = require('fs');
    const path = '$ROOT_LAUNCH_FILE';
    let rootConfig = { version: '0.2.0', configurations: [] };
    if (fs.existsSync(path)) {
      try { rootConfig = JSON.parse(fs.readFileSync(path, 'utf8')); } catch (e) {}
    }
    const configName = 'Debug ' + '$SERVICE_NAME';
    rootConfig.configurations = rootConfig.configurations.filter(c => c.name !== configName);
    rootConfig.configurations.unshift({
      type: 'node',
      request: 'launch',
      name: configName,
      cwd: '\${workspaceFolder}/$SERVICE_NAME',
      program: '\${workspaceFolder}/$SERVICE_NAME/$ENTRY_PROGRAM',
      restart: true,
      runtimeArgs: ['--watch', '--env-file=.env'],
      envFile: '\${workspaceFolder}/$SERVICE_NAME/.env',
      skipFiles: ['<node_internals>/**'],
      console: 'integratedTerminal',
      env: {
        ENV: 'local',
        NODE_ENV: 'local',
        PORT: '$PORT',
        SERVICE_NAME: '$SERVICE_NAME',
        VERSION: 'v0.0.1',
        LENDER: '$LENDER',
        PRINT_EXCEPTIONS: 'true',
        DEBUG: 'true',
        NODE_TLS_REJECT_UNAUTHORIZED: '0',
        DB_MYSQL_USER: '$DB_USER',
        DB_MYSQL_PASS: '$DB_PASS',
        DB_MYSQL_PORT: '$DB_PORT',
        DB_MYSQL_HOST: '$DB_HOST',
        DB_NAME: '$DB_NAME',
        DB_USER: '$DB_USER',
        DB_PASSWORD: '$DB_PASS',
        DB_PORT: '$DB_PORT',
        DB_HOST: '$DB_HOST',
        BASE_URL: 'http://localhost:$PORT',
        BASE_UI_URL: 'http://localhost:$PORT',
        AWS_REGION: '$AWS_REGION',
        AWS_ACCESS_KEY_ID: '$AWS_KEY',
        AWS_SECRET_ACCESS_KEY: '$AWS_SECRET',
        AWS_S3_BUCKET_NAME: '$S3_BUCKET',
        AWS_S3_DOCUMENT_FOLDER: '$S3_FOLDER'
      }
    });
    fs.writeFileSync(path, JSON.stringify(rootConfig, null, 4));
  "
  echo "✅ Saved $ROOT_LAUNCH_FILE"

  # 5. Service-specific code hooks & package.json overrides
  # Back up targets before patching
  for patch_target in package.json src/config/api.js src/app.js src/config/redis.js; do
    if [ -f "$TARGET_DIR/$patch_target" ] && [ ! -f "$TARGET_DIR/${patch_target}.skeps-dev.bak" ]; then
      cp "$TARGET_DIR/$patch_target" "$TARGET_DIR/${patch_target}.skeps-dev.bak"
    fi
  done

  # Ensure package.json has a start script matching the service entrypoint
  if [ -f "$TARGET_DIR/package.json" ]; then
    node -e "
      const fs = require('fs');
      try {
        const pkg = JSON.parse(fs.readFileSync('$TARGET_DIR/package.json', 'utf8'));
        if (!pkg.scripts || !pkg.scripts.start) {
          pkg.scripts = pkg.scripts || {};
          pkg.scripts.start = 'node $ENTRY_PROGRAM';
          fs.writeFileSync('$TARGET_DIR/package.json', JSON.stringify(pkg, null, 2) + '\n');
          console.log('✅ Injected start script into package.json (backed up original)');
        }
      } catch(e) {}
    "
  fi

  if [ "$SERVICE_NAME" == "manual_review_dashboard" ]; then
    API_JS="$TARGET_DIR/src/config/api.js"
    APP_JS="$TARGET_DIR/src/app.js"

    # Patch api.js AWS structure if not already present
    if ! grep -q "ACCESS_KEY_ID: process.env.AWS_ACCESS_KEY_ID" "$API_JS" 2>/dev/null; then
      echo "Applying AWS config structure in $API_JS..."
      node -e "
        const fs = require('fs');
        let content = fs.readFileSync('$API_JS', 'utf8');
        const target = 'API[process.env.ENV].AWS = {\\n  KMS: {\\n    REGION: process.env.AWS_REGION,\\n  },\\n};';
        const replacement = 'API[process.env.ENV].AWS = {\\n  KMS: {\\n    REGION: process.env.AWS_REGION,\\n    ACCESS_KEY_ID: process.env.AWS_ACCESS_KEY_ID,\\n    ACCESS_KEY_SECRET: process.env.AWS_SECRET_ACCESS_KEY,\\n  },\\n  S3: {\\n    BUCKET: process.env.AWS_S3_BUCKET_NAME,\\n    FOLDER: process.env.AWS_S3_DOCUMENT_FOLDER,\\n  },\\n};';
        if (content.includes(target)) {
          content = content.replace(target, replacement);
          fs.writeFileSync('$API_JS', content);
          console.log('✅ Applied AWS structure in api.js');
        } else {
          console.log('ℹ️ api.js target pattern already customized or differs.');
        }
      "
    fi

    # Patch app.js FileUploader init if not already present
    if ! grep -q "FileUploader.init()" "$APP_JS" 2>/dev/null; then
      echo "Applying FileUploader local init hook in $APP_JS..."
      node -e "
        const fs = require('fs');
        let content = fs.readFileSync('$APP_JS', 'utf8');
        const target = 'await initRedis();\\n    }';
        const replacement = 'await initRedis();\\n    } else if (ApiConfig.AWS?.KMS?.ACCESS_KEY_ID && ApiConfig.AWS?.S3?.BUCKET) {\\n      const { FileUploader } = await import(\"./integrations/fileUploader.js\");\\n      await FileUploader.init();\\n    }';
        if (content.includes(target)) {
          content = content.replace(target, replacement);
          fs.writeFileSync('$APP_JS', content);
          console.log('✅ Applied FileUploader local init in app.js');
        }
      "
    fi

    if [ -f "$WORKSPACE_ROOT/local_scripts/format-file.sh" ]; then
      "$WORKSPACE_ROOT/local_scripts/format-file.sh" "$API_JS" >/dev/null 2>&1 || true
      "$WORKSPACE_ROOT/local_scripts/format-file.sh" "$APP_JS" >/dev/null 2>&1 || true
    fi
  elif [ "$SERVICE_NAME" == "service_auth_lender" ]; then
    REDIS_JS="$TARGET_DIR/src/config/redis.js"
    if [ -f "$REDIS_JS" ] && ! grep -q "password: process.env.DB_REDIS_PASS" "$REDIS_JS" 2>/dev/null; then
      echo "Ensuring Redis password auth support for local environment in $REDIS_JS..."
      node -e "
        const fs = require('fs');
        let content = fs.readFileSync('$REDIS_JS', 'utf8');
        const target = 'port: process.env.DB_REDIS_PORT || 6379,\\n  },';
        const replacement = 'port: process.env.DB_REDIS_PORT || 6379,\\n    password: process.env.DB_REDIS_PASS || undefined,\\n  },';
        if (content.includes(target)) {
          content = content.replace(target, replacement);
          fs.writeFileSync('$REDIS_JS', content);
          console.log('✅ Enabled optional Redis auth in service_auth_lender local config');
        }
      "
      if [ -f "$WORKSPACE_ROOT/local_scripts/format-file.sh" ]; then
        "$WORKSPACE_ROOT/local_scripts/format-file.sh" "$REDIS_JS" >/dev/null 2>&1 || true
      fi
    fi
  elif [ "$SERVICE_NAME" == "reader" ]; then
    REDIS_JS="$TARGET_DIR/src/config/redis.js"
    if [ -f "$REDIS_JS" ] && grep -q "host: 'localhost'," "$REDIS_JS" 2>/dev/null; then
      echo "Ensuring dynamic DB_REDIS_HOST support in $REDIS_JS..."
      node -e "
        const fs = require('fs');
        let content = fs.readFileSync('$REDIS_JS', 'utf8');
        const target = 'host: \\'localhost\\',';
        const replacement = 'host: process.env.DB_REDIS_HOST || \\'localhost\\',';
        if (content.includes(target)) {
          content = content.replace(target, replacement);
          fs.writeFileSync('$REDIS_JS', content);
          console.log('✅ Enabled dynamic Redis host in reader local config');
        }
      "
      if [ -f "$WORKSPACE_ROOT/local_scripts/format-file.sh" ]; then
        "$WORKSPACE_ROOT/local_scripts/format-file.sh" "$REDIS_JS" >/dev/null 2>&1 || true
      fi
    fi
  fi

  # 6. Connectivity verification & local Docker gate
  echo ""
  if [ "$MODE" == "local" ]; then
    echo "Mode: local — checking Docker infra..."
    if ! docker compose -f "$WORKSPACE_ROOT/docker-compose.infra.yml" ps --services --filter "status=running" 2>/dev/null | grep -q "mysql"; then
      echo "⚠️  MySQL container not running. Starting Docker infra..."
      docker compose -f "$WORKSPACE_ROOT/docker-compose.infra.yml" up -d
      echo "Waiting for MySQL to accept connections (max 60s)..."
      for i in $(seq 1 30); do
        if nc -z -G 2 127.0.0.1 3306 2>/dev/null; then
          echo "✅ MySQL is ready."
          break
        fi
        sleep 2
        if [ "$i" -eq 30 ]; then
          echo "❌ MySQL did not become ready in 60s. Check: docker compose -f docker-compose.infra.yml logs mysql"
        fi
      done
    else
      echo "✅ Docker infra already running."
    fi
  fi
  check_db_connectivity || true
  echo ""
  echo "=================================================================="
  echo "🎉 Setup complete! You can now launch the service:"
  echo "   VS Code Debugger : 'Debug $SERVICE_NAME' (Press F5)"
  echo "   Terminal CLI     : cd $SERVICE_NAME && node --env-file=.env $ENTRY_PROGRAM"
  echo "   To revert code overrides before committing:"
  echo "   ./local_scripts/manage-local-dev-overrides.sh revert --service $SERVICE_NAME"
  echo "=================================================================="
}

case "$ACTION" in
  setup)          do_setup ;;
  revert)         do_revert ;;
  status)         do_status ;;
  test-db)        check_db_connectivity ;;
  test-aws)       test_aws_credentials ;;
  test-services)  check_services_connectivity ;;
  print-hosts)    print_hosts_mapping ;;
  list-envs)      list_available_envs ;;
  *)              usage ;;
esac
