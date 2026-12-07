#!/usr/bin/env bash
# ==============================================================================
# install-all-deps.sh
# Sequentially runs npm install across all Skeps microservice repos.
# Validates SSH git config before starting — required for private @skeps/* packages.
# ==============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

SERVICES=(
  pos_merchant_config
  service_auth_dashboard
  service_auth_lender
  manual_review_dashboard
  contractor_dashboard
  reader
  co_verification
  service_notification
  merchant-onboarding
  decline_backend
  pos_agreement
  pos_report
  utility_metrics
  queue-governor
)

# Validate SSH git rewrite is configured (required for github:skeps-org/* deps)
if ! git config --global url."git@github.com:".insteadOf 2>/dev/null | grep -q "https://github.com/"; then
  echo "⚠️  SSH git rewrite not configured. Running:"
  echo "    git config --global url.\"git@github.com:\".insteadOf \"https://github.com/\""
  git config --global url."git@github.com:".insteadOf "https://github.com/"
fi

# Validate SSH GitHub access
if ! ssh -T git@github.com 2>&1 | grep -q "successfully authenticated"; then
  echo "❌ GitHub SSH authentication failed. Run: ssh -T git@github.com"
  echo "   Ensure your SSH key is loaded: ssh-add ~/.ssh/id_ed25519"
  exit 1
fi

echo "=================================================================="
echo " Installing npm dependencies across all Skeps microservices"
echo "=================================================================="

FAILED=()
for svc in "${SERVICES[@]}"; do
  svc_dir="$WORKSPACE_ROOT/$svc"
  if [ ! -d "$svc_dir" ]; then
    echo "⚠️  Skipping $svc — directory not found."
    continue
  fi
  if [ -d "$svc_dir/node_modules" ]; then
    echo "✅ $svc — node_modules already present, skipping."
    continue
  fi
  echo ""
  echo "📦 Installing: $svc..."
  if (cd "$svc_dir" && npm install --no-audit --no-fund 2>&1); then
    echo "✅ $svc — done."
  else
    echo "❌ $svc — npm install failed."
    FAILED+=("$svc")
  fi
done

echo ""
echo "=================================================================="
if [ "${#FAILED[@]}" -eq 0 ]; then
  echo "✅ All dependencies installed successfully."
else
  echo "❌ Failed repos (${#FAILED[@]}):"
  for f in "${FAILED[@]}"; do echo "   - $f"; done
  echo "   Check SSH key access and network connectivity."
fi
echo "=================================================================="
