#!/usr/bin/env bash
# Probe GitHub API auth for publish-pr-review. Never prints secret values.
# Usage: bash scripts/probe-github-auth.sh
# Output (machine-readable last lines):
#   PROBE_RESULT=AUTH_OK|AUTH_FAIL
#   AUTH_METHOD=...
#   PROXY_ISSUE=yes|no
#   USE_MCP=yes|no
set -u

redact_len() {
  local v="${1:-}"
  if [ -z "$v" ]; then
    echo 0
  else
    echo "${#v}"
  fi
}

prefix_of() {
  local v="${1:-}"
  if [ -z "$v" ]; then
    echo ""
  else
    printf '%s' "$v" | cut -c1-4
  fi
}

load_from_rc() {
  local f
  # Prefer full bashrc load (non-interactive shells skip it); never echo token values.
  # shellcheck disable=SC1090
  source "${HOME}/.bashrc" >/dev/null 2>&1 || true
  for f in "${HOME}/.bashrc" "${HOME}/.bash_profile" "${HOME}/.zshrc" "${HOME}/.profile"; do
    [ -f "$f" ] || continue
    # shellcheck disable=SC1090
    eval "$(grep -E '^export (GITHUB_TOKEN|GH_TOKEN|GIT_PASSWORD)=' "$f" 2>/dev/null | tail -n 20)" || true
  done
  # bashrc defines GITHUB_TOKEN (GitHub PAT); gh prefers GH_TOKEN
  if [ -n "${GITHUB_TOKEN:-}" ] && [ -z "${GH_TOKEN:-}" ]; then
    export GH_TOKEN="$GITHUB_TOKEN"
  fi
  if [ -z "${GH_TOKEN:-}" ] && [ -n "${GIT_PASSWORD:-}" ]; then
    case "$GIT_PASSWORD" in
      ghp_*|github_pat_*) export GH_TOKEN="$GIT_PASSWORD" ;;
    esac
  fi
}

try_gh_user() {
  local out ec
  out="$(gh api user --jq .login 2>&1)" && ec=0 || ec=$?
  GH_TRY_OUT="$out"
  return "$ec"
}

detect_proxy_issue() {
  local msg="${1:-}"
  case "$msg" in
    *"proxy after CONNECT"*|*"Could not resolve host: api.github.com"*|*"error connecting to api.github.com"*|*"Tunnel connection failed"*)
      return 0
      ;;
  esac
  return 1
}

AUTH_METHOD="none"
PROXY_ISSUE="no"
PROBE_RESULT="AUTH_FAIL"
USE_MCP="yes"

echo "probe-github-auth: starting (secrets redacted)"
echo "env GH_TOKEN_LEN=$(redact_len "${GH_TOKEN:-}") GITHUB_TOKEN_LEN=$(redact_len "${GITHUB_TOKEN:-}") GIT_PASSWORD_LEN=$(redact_len "${GIT_PASSWORD:-}")"

# 1) Existing env
if [ -n "${GH_TOKEN:-}${GITHUB_TOKEN:-}" ]; then
  [ -n "${GITHUB_TOKEN:-}" ] && [ -z "${GH_TOKEN:-}" ] && export GH_TOKEN="$GITHUB_TOKEN"
  if try_gh_user; then
    AUTH_METHOD="env_token"
    PROBE_RESULT="AUTH_OK"
    USE_MCP="no"
    echo "gh_user_login=${GH_TRY_OUT}"
  else
    echo "env_token_failed_msg=$(printf '%s' "$GH_TRY_OUT" | tr '\n' ' ' | cut -c1-200)"
    if detect_proxy_issue "$GH_TRY_OUT"; then
      PROXY_ISSUE="yes"
    fi
  fi
fi

# 2) Load from rc / GIT_PASSWORD-as-PAT
if [ "$PROBE_RESULT" != "AUTH_OK" ]; then
  load_from_rc
  echo "after_rc GH_TOKEN_LEN=$(redact_len "${GH_TOKEN:-}") prefix=$(prefix_of "${GH_TOKEN:-}")"
  if [ -n "${GH_TOKEN:-}" ]; then
    if try_gh_user; then
      AUTH_METHOD="rc_or_git_password_token"
      PROBE_RESULT="AUTH_OK"
      USE_MCP="no"
      echo "gh_user_login=${GH_TRY_OUT}"
    else
      echo "rc_token_failed_msg=$(printf '%s' "$GH_TRY_OUT" | tr '\n' ' ' | cut -c1-200)"
      if detect_proxy_issue "$GH_TRY_OUT"; then
        PROXY_ISSUE="yes"
      fi
    fi
  fi
fi

# 3) gh hosts login without env token override
if [ "$PROBE_RESULT" != "AUTH_OK" ]; then
  unset GH_TOKEN GITHUB_TOKEN
  if try_gh_user; then
    AUTH_METHOD="gh_hosts_login"
    PROBE_RESULT="AUTH_OK"
    USE_MCP="no"
    echo "gh_user_login=${GH_TRY_OUT}"
  else
    echo "gh_hosts_failed_msg=$(printf '%s' "$GH_TRY_OUT" | tr '\n' ' ' | cut -c1-200)"
    if detect_proxy_issue "$GH_TRY_OUT"; then
      PROXY_ISSUE="yes"
    fi
  fi
fi

# SSH is irrelevant for REST — report presence only
if [ -d "${HOME}/.ssh" ]; then
  SSH_KEYS="$(ls "${HOME}/.ssh"/id_* 2>/dev/null | grep -v '\.pub$' | wc -l | tr -d ' ')"
else
  SSH_KEYS=0
fi
echo "ssh_private_key_files=${SSH_KEYS} (not usable for PR review REST API)"

if [ "$PROBE_RESULT" != "AUTH_OK" ]; then
  USE_MCP="yes"
fi
if [ "$PROXY_ISSUE" = "yes" ]; then
  USE_MCP="yes"
fi

echo "PROBE_RESULT=${PROBE_RESULT}"
echo "AUTH_METHOD=${AUTH_METHOD}"
echo "PROXY_ISSUE=${PROXY_ISSUE}"
echo "USE_MCP=${USE_MCP}"

if [ "$PROBE_RESULT" = "AUTH_OK" ]; then
  exit 0
fi
exit 1
